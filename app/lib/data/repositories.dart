import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

import '../units.dart';
import 'database.dart';

class GymRepository {
  GymRepository(this.db);
  final AppDatabase db;

  Future<int> add(String name, WeightUnit unit) =>
      db.into(db.gyms).insert(GymsCompanion.insert(name: name, unit: unit));

  Future<List<Gym>> all() => db.select(db.gyms).get();

  Future<Gym?> byId(int id) =>
      (db.select(db.gyms)..where((g) => g.id.equals(id))).getSingleOrNull();

  Future<void> setUnit(int id, WeightUnit unit) => (db.update(
    db.gyms,
  )..where((g) => g.id.equals(id))).write(GymsCompanion(unit: Value(unit)));
}

class ExerciseRepository {
  ExerciseRepository(this.db);
  final AppDatabase db;

  Future<int> add(ExercisesCompanion e) => db.into(db.exercises).insert(e);

  /// `%` y `_` del usuario se buscan literalmente.
  Future<List<Exercise>> search(String query) =>
      (db.select(db.exercises)
            ..where(
              (e) => e.name.like(
                '%${query.replaceAllMapped(RegExp(r'[\\%_]'), (m) => '\\${m[0]}')}%',
                escapeChar: r'\',
              ),
            )
            ..orderBy([(e) => OrderingTerm.asc(e.name)]))
          .get();
}

/// Máximo de fotos permitidas por ejercicio propio.
const maxExercisePhotos = 5;

/// Fotos de ejercicios propios; mantiene `exercise.image` igual a la posición 0.
class ExercisePhotoRepository {
  ExercisePhotoRepository(this.db);
  final AppDatabase db;

  Future<List<ExercisePhoto>> of(int exerciseId) =>
      (db.select(db.exercisePhotos)
            ..where((p) => p.exerciseId.equals(exerciseId))
            ..orderBy([(p) => OrderingTerm.asc(p.position)]))
          .get();

  /// Agrega una foto al final; lanza [StateError] si ya hay [maxExercisePhotos].
  Future<int> add(int exerciseId, String path) => db.transaction(() async {
    final current = await of(exerciseId);
    if (current.length >= maxExercisePhotos) {
      throw StateError('Máximo $maxExercisePhotos fotos por ejercicio');
    }
    final id = await db
        .into(db.exercisePhotos)
        .insert(
          ExercisePhotosCompanion.insert(
            exerciseId: exerciseId,
            path: path,
            position: current.length,
          ),
        );
    await _syncCover(exerciseId);
    return id;
  });

  /// Reemplaza la lista completa de fotos de un ejercicio (máximo 5) y
  /// actualiza la portada (`exercise.image`).
  Future<void> saveAll(int exerciseId, List<String> paths) async {
    if (paths.length > maxExercisePhotos) {
      throw ArgumentError('Máximo $maxExercisePhotos fotos por ejercicio');
    }
    await db.transaction(() async {
      await (db.delete(
        db.exercisePhotos,
      )..where((p) => p.exerciseId.equals(exerciseId))).go();
      for (var i = 0; i < paths.length; i++) {
        await db
            .into(db.exercisePhotos)
            .insert(
              ExercisePhotosCompanion.insert(
                exerciseId: exerciseId,
                path: paths[i],
                position: i,
              ),
            );
      }
      await (db.update(
        db.exercises,
      )..where((e) => e.id.equals(exerciseId))).write(
        ExercisesCompanion(image: Value(paths.isEmpty ? null : paths.first)),
      );
    });
  }

  /// Mueve la foto en [from] a [to] y actualiza la portada si cambió el orden.
  Future<void> reorder(int exerciseId, int from, int to) =>
      db.transaction(() async {
        final list = await of(exerciseId);
        if (from < 0 || from >= list.length || to < 0 || to >= list.length) {
          throw RangeError('Índice de foto fuera de rango');
        }
        if (from == to) return;
        final moved = list.removeAt(from);
        list.insert(to, moved);
        for (var i = 0; i < list.length; i++) {
          await (db.update(db.exercisePhotos)
                ..where((p) => p.id.equals(list[i].id)))
              .write(ExercisePhotosCompanion(position: Value(i)));
        }
        await _syncCover(exerciseId);
      });

  /// Quita una foto por id, renumera las restantes y actualiza la portada.
  Future<void> remove(int photoId) => db.transaction(() async {
    final photo = await (db.select(
      db.exercisePhotos,
    )..where((p) => p.id.equals(photoId))).getSingleOrNull();
    if (photo == null) return;
    await (db.delete(
      db.exercisePhotos,
    )..where((p) => p.id.equals(photoId))).go();
    final rest = await of(photo.exerciseId);
    for (var i = 0; i < rest.length; i++) {
      await (db.update(db.exercisePhotos)
            ..where((p) => p.id.equals(rest[i].id)))
          .write(ExercisePhotosCompanion(position: Value(i)));
    }
    await _syncCover(photo.exerciseId);
  });

  Future<void> _syncCover(int exerciseId) async {
    final first =
        await (db.select(db.exercisePhotos)
              ..where((p) => p.exerciseId.equals(exerciseId))
              ..orderBy([(p) => OrderingTerm.asc(p.position)])
              ..limit(1))
            .getSingleOrNull();
    await (db.update(db.exercises)..where((e) => e.id.equals(exerciseId)))
        .write(ExercisesCompanion(image: Value(first?.path)));
  }
}

class WorkoutRepository {
  WorkoutRepository(this.db);
  final AppDatabase db;

  Future<int> add(DateTime date, TimeSlot slot, int gymId, {String? notes}) =>
      db
          .into(db.workouts)
          .insert(
            WorkoutsCompanion.insert(
              date: date,
              timeSlot: slot,
              gymId: gymId,
              notes: Value(notes),
            ),
          );

  Future<List<Workout>> recent({int limit = 20}) =>
      (db.select(db.workouts)
            ..orderBy([(w) => OrderingTerm.desc(w.date)])
            ..limit(limit))
          .get();

  Future<int> addExercise(int workoutId, int exerciseId, int position) => db
      .into(db.workoutExercises)
      .insert(
        WorkoutExercisesCompanion.insert(
          workoutId: workoutId,
          exerciseId: exerciseId,
          position: position,
        ),
      );

  Future<List<WorkoutExercise>> exercisesOf(int workoutId) =>
      (db.select(db.workoutExercises)
            ..where((x) => x.workoutId.equals(workoutId))
            ..orderBy([(x) => OrderingTerm.asc(x.position)]))
          .get();

  /// Guarda o limpia la nota de un ejercicio dentro de una sesión.
  Future<void> setExerciseNote(int workoutExerciseId, String? note) {
    final trimmed = note?.trim();
    final value = (trimmed == null || trimmed.isEmpty) ? null : trimmed;
    return (db.update(db.workoutExercises)
          ..where((x) => x.id.equals(workoutExerciseId)))
        .write(WorkoutExercisesCompanion(notes: Value(value)));
  }

  /// Cambia de forma atómica el ejercicio de [workoutExerciseId] en la sesión
  /// [workoutId] por [newExerciseId] conservando las series (o dejándolas
  /// vacías para volver a capturarlas si [keepValues] es false).
  ///
  /// - Si [newExerciseId] ya existe en esa misma sesión, fusiona las series al
  ///   final de ese ejercicio y elimina la fila origen ya vacía.
  /// - Si no existe, actualiza `exercise_id` en la misma fila.
  /// - Nunca borra series ni modifica entrenamientos de otros días.
  /// - Devuelve el id del `workout_exercise` resultante.
  Future<int> changeExercise({
    required int workoutId,
    required int workoutExerciseId,
    required int newExerciseId,
    bool keepValues = true,
    @visibleForTesting Future<void> Function()? beforeCommit,
  }) => db.transaction(() async {
    final source =
        await (db.select(db.workoutExercises)..where(
              (x) =>
                  x.id.equals(workoutExerciseId) &
                  x.workoutId.equals(workoutId),
            ))
            .getSingleOrNull();
    if (source == null) {
      throw StateError('Ejercicio no encontrado en la sesión');
    }
    if (source.exerciseId == newExerciseId) {
      if (beforeCommit != null) await beforeCommit();
      return source.id;
    }

    // Verifica si el nuevo ejercicio ya existe en esta misma sesión.
    final existingTarget =
        await (db.select(db.workoutExercises)
              ..where(
                (x) =>
                    x.workoutId.equals(workoutId) &
                    x.exerciseId.equals(newExerciseId) &
                    x.id.equals(source.id).not(),
              )
              ..orderBy([(x) => OrderingTerm.asc(x.position)])
              ..limit(1))
            .getSingleOrNull();

    final int resultId;
    if (existingTarget != null) {
      // Fusiona las series al final del ejercicio existente sin tocar las suyas.
      final targetSets =
          await (db.select(db.setEntries)
                ..where((s) => s.workoutExerciseId.equals(existingTarget.id))
                ..orderBy([(s) => OrderingTerm.asc(s.idx)]))
              .get();
      final nextIdx = targetSets.isEmpty ? 0 : targetSets.last.idx + 1;

      final sourceSets =
          await (db.select(db.setEntries)
                ..where((s) => s.workoutExerciseId.equals(source.id))
                ..orderBy([(s) => OrderingTerm.asc(s.idx)]))
              .get();

      for (var i = 0; i < sourceSets.length; i++) {
        final s = sourceSets[i];
        await (db.update(
          db.setEntries,
        )..where((row) => row.id.equals(s.id))).write(
          keepValues
              ? SetEntriesCompanion(
                  workoutExerciseId: Value(existingTarget.id),
                  idx: Value(nextIdx + i),
                )
              : SetEntriesCompanion(
                  workoutExerciseId: Value(existingTarget.id),
                  idx: Value(nextIdx + i),
                  reps: const Value(0),
                  weightKg: const Value(null),
                  enteredWeight: const Value(null),
                  enteredUnit: const Value(null),
                ),
        );
      }

      // Conserva la nota si el ejercicio origen tenía una.
      final srcNote = source.notes?.trim();
      if (srcNote != null && srcNote.isNotEmpty) {
        final dstNote = existingTarget.notes?.trim();
        final merged = (dstNote == null || dstNote.isEmpty)
            ? srcNote
            : (dstNote == srcNote ? dstNote : '$dstNote\n$srcNote');
        await (db.update(db.workoutExercises)
              ..where((x) => x.id.equals(existingTarget.id)))
            .write(WorkoutExercisesCompanion(notes: Value(merged)));
      }

      // La fila origen ya no tiene series; se quita y se renumeran posiciones.
      await (db.delete(
        db.workoutExercises,
      )..where((x) => x.id.equals(source.id))).go();
      final rest = await exercisesOf(workoutId);
      for (var i = 0; i < rest.length; i++) {
        await (db.update(db.workoutExercises)
              ..where((x) => x.id.equals(rest[i].id)))
            .write(WorkoutExercisesCompanion(position: Value(i)));
      }
      resultId = existingTarget.id;
    } else {
      // Reasigna en el lugar conservando posición, nota y orden de series.
      await (db.update(db.workoutExercises)
            ..where((x) => x.id.equals(source.id)))
          .write(WorkoutExercisesCompanion(exerciseId: Value(newExerciseId)));
      if (!keepValues) {
        await (db.update(
          db.setEntries,
        )..where((s) => s.workoutExerciseId.equals(source.id))).write(
          const SetEntriesCompanion(
            reps: Value(0),
            weightKg: Value(null),
            enteredWeight: Value(null),
            enteredUnit: Value(null),
          ),
        );
      }
      resultId = source.id;
    }

    if (beforeCommit != null) await beforeCommit();
    return resultId;
  });
}

class SetRepository {
  SetRepository(this.db);
  final AppDatabase db;

  /// [weight] null = ejercicio sin peso.
  Future<int> add(
    int workoutExerciseId,
    int idx,
    int reps, [
    EnteredWeight? weight,
  ]) => db
      .into(db.setEntries)
      .insert(
        SetEntriesCompanion.insert(
          workoutExerciseId: workoutExerciseId,
          idx: idx,
          reps: reps,
          weightKg: Value(weight?.kg),
          enteredWeight: Value(weight?.value),
          enteredUnit: Value(weight?.unit),
        ),
      );

  Future<List<SetEntry>> of(int workoutExerciseId) =>
      (db.select(db.setEntries)
            ..where((s) => s.workoutExerciseId.equals(workoutExerciseId))
            ..orderBy([(s) => OrderingTerm.asc(s.idx)]))
          .get();
}

class ProfileRepository {
  ProfileRepository(this.db);
  final AppDatabase db;

  Future<Profile?> get() =>
      (db.select(db.profiles)..where((p) => p.id.equals(1))).getSingleOrNull();

  Future<void> save(String name, {String? photoPath}) => db
      .into(db.profiles)
      .insertOnConflictUpdate(
        ProfilesCompanion.insert(
          id: const Value(1),
          name: name,
          photoPath: Value(photoPath),
        ),
      );
}

/// Registros de actividades de cardio (caminar, correr, nadar, etc.).
class ActivityLogRepository {
  ActivityLogRepository(this.db);
  final AppDatabase db;

  Future<int> add({
    required DateTime day,
    required String activityId,
    required int durationSec,
    double? distanceM,
    int? laps,
    int? steps,
    int? caloriesKcal,
    DateTime? createdAt,
  }) {
    final normalizedDay = DateTime(day.year, day.month, day.day);
    return db
        .into(db.activityLogs)
        .insert(
          ActivityLogsCompanion.insert(
            day: normalizedDay,
            activityId: activityId,
            durationSec: durationSec,
            distanceM: Value(distanceM),
            laps: Value(laps),
            steps: Value(steps),
            caloriesKcal: Value(caloriesKcal),
            createdAt: createdAt ?? DateTime.now(),
          ),
        );
  }

  Future<List<ActivityLog>> recent({int limit = 20}) =>
      (db.select(db.activityLogs)
            ..orderBy([
              (a) => OrderingTerm.desc(a.day),
              (a) => OrderingTerm.desc(a.createdAt),
              (a) => OrderingTerm.desc(a.id),
            ])
            ..limit(limit))
          .get();

  Future<List<ActivityLog>> since(DateTime from) =>
      (db.select(db.activityLogs)
            ..where((a) => a.day.isBiggerOrEqualValue(from))
            ..orderBy([
              (a) => OrderingTerm.desc(a.day),
              (a) => OrderingTerm.desc(a.createdAt),
              (a) => OrderingTerm.desc(a.id),
            ]))
          .get();

  Future<List<ActivityLog>> inRange(DateTime start, DateTime end) =>
      (db.select(db.activityLogs)
            ..where(
              (a) =>
                  a.day.isBiggerOrEqualValue(start) &
                  a.day.isSmallerThanValue(end),
            )
            ..orderBy([
              (a) => OrderingTerm.desc(a.day),
              (a) => OrderingTerm.desc(a.createdAt),
              (a) => OrderingTerm.desc(a.id),
            ]))
          .get();

  Future<void> delete(int id) =>
      (db.delete(db.activityLogs)..where((a) => a.id.equals(id))).go();
}

/// Registros de medidas corporales (peso y circunferencias).
class BodyMeasurementRepository {
  BodyMeasurementRepository(this.db);
  final AppDatabase db;

  static DateTime normalizeDay(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Inserta un nuevo registro de medidas corporales.
  /// Guarda siempre los valores canónicos (kg y cm) junto con los valores y
  /// unidades tal como se ingresaron.
  Future<int> add({
    required DateTime day,
    EnteredWeight? weight,
    EnteredLength? waist,
    EnteredLength? chest,
    EnteredLength? arm,
    EnteredLength? stomach,
    EnteredLength? hip,
    EnteredLength? thigh,
    EnteredLength? calf,
  }) {
    final lengthUnit =
        waist?.unit ??
        chest?.unit ??
        arm?.unit ??
        stomach?.unit ??
        hip?.unit ??
        thigh?.unit ??
        calf?.unit;
    return db
        .into(db.bodyMeasurements)
        .insert(
          BodyMeasurementsCompanion.insert(
            day: normalizeDay(day),
            weightKg: Value(weight?.kg),
            enteredWeight: Value(weight?.value),
            enteredWeightUnit: Value(weight?.unit),
            waistCm: Value(waist?.cm),
            chestCm: Value(chest?.cm),
            armCm: Value(arm?.cm),
            stomachCm: Value(stomach?.cm),
            hipCm: Value(hip?.cm),
            thighCm: Value(thigh?.cm),
            calfCm: Value(calf?.cm),
            enteredWaist: Value(waist?.value),
            enteredChest: Value(chest?.value),
            enteredArm: Value(arm?.value),
            enteredStomach: Value(stomach?.value),
            enteredHip: Value(hip?.value),
            enteredThigh: Value(thigh?.value),
            enteredCalf: Value(calf?.value),
            enteredLengthUnit: Value(lengthUnit),
          ),
        );
  }

  /// Guarda las medidas de un día. Si ya existe un registro para esa fecha,
  /// actualiza solo los campos proporcionados (conservando los demás del día);
  /// si no existe, inserta uno nuevo.
  Future<int> saveForDay({
    required DateTime day,
    EnteredWeight? weight,
    EnteredLength? waist,
    EnteredLength? chest,
    EnteredLength? arm,
    EnteredLength? stomach,
    EnteredLength? hip,
    EnteredLength? thigh,
    EnteredLength? calf,
  }) async {
    final norm = normalizeDay(day);
    final existing =
        await (db.select(db.bodyMeasurements)
              ..where((m) => m.day.equals(norm))
              ..orderBy([(m) => OrderingTerm.desc(m.id)])
              ..limit(1))
            .getSingleOrNull();
    if (existing == null) {
      return add(
        day: norm,
        weight: weight,
        waist: waist,
        chest: chest,
        arm: arm,
        stomach: stomach,
        hip: hip,
        thigh: thigh,
        calf: calf,
      );
    }
    final lengthUnit =
        waist?.unit ??
        chest?.unit ??
        arm?.unit ??
        stomach?.unit ??
        hip?.unit ??
        thigh?.unit ??
        calf?.unit;
    await (db.update(
      db.bodyMeasurements,
    )..where((m) => m.id.equals(existing.id))).write(
      BodyMeasurementsCompanion(
        weightKg: weight != null ? Value(weight.kg) : const Value.absent(),
        enteredWeight: weight != null
            ? Value(weight.value)
            : const Value.absent(),
        enteredWeightUnit: weight != null
            ? Value(weight.unit)
            : const Value.absent(),
        waistCm: waist != null ? Value(waist.cm) : const Value.absent(),
        chestCm: chest != null ? Value(chest.cm) : const Value.absent(),
        armCm: arm != null ? Value(arm.cm) : const Value.absent(),
        stomachCm: stomach != null ? Value(stomach.cm) : const Value.absent(),
        hipCm: hip != null ? Value(hip.cm) : const Value.absent(),
        thighCm: thigh != null ? Value(thigh.cm) : const Value.absent(),
        calfCm: calf != null ? Value(calf.cm) : const Value.absent(),
        enteredWaist: waist != null ? Value(waist.value) : const Value.absent(),
        enteredChest: chest != null ? Value(chest.value) : const Value.absent(),
        enteredArm: arm != null ? Value(arm.value) : const Value.absent(),
        enteredStomach: stomach != null
            ? Value(stomach.value)
            : const Value.absent(),
        enteredHip: hip != null ? Value(hip.value) : const Value.absent(),
        enteredThigh: thigh != null ? Value(thigh.value) : const Value.absent(),
        enteredCalf: calf != null ? Value(calf.value) : const Value.absent(),
        enteredLengthUnit: lengthUnit != null
            ? Value(lengthUnit)
            : const Value.absent(),
      ),
    );
    return existing.id;
  }

  /// Todos los registros ordenados cronológicamente (más antiguo primero).
  Future<List<BodyMeasurement>> allAscending() =>
      (db.select(db.bodyMeasurements)..orderBy([
            (m) => OrderingTerm.asc(m.day),
            (m) => OrderingTerm.asc(m.id),
          ]))
          .get();

  /// Todos los registros del más reciente al más antiguo.
  Future<List<BodyMeasurement>> allDescending() =>
      (db.select(db.bodyMeasurements)..orderBy([
            (m) => OrderingTerm.desc(m.day),
            (m) => OrderingTerm.desc(m.id),
          ]))
          .get();

  Future<BodyMeasurement?> latest() =>
      (db.select(db.bodyMeasurements)
            ..orderBy([
              (m) => OrderingTerm.desc(m.day),
              (m) => OrderingTerm.desc(m.id),
            ])
            ..limit(1))
          .getSingleOrNull();

  Future<void> delete(int id) =>
      (db.delete(db.bodyMeasurements)..where((m) => m.id.equals(id))).go();
}
