import 'package:drift/drift.dart';
import 'package:flutter/widgets.dart';

import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../units.dart';
import '../catalog/catalog_data.dart';
import 'sets.dart';

/// Lo que el feature catálogo provee: abre el selector y devuelve el ejercicio.
typedef ExercisePicker = Future<Exercise?> Function(BuildContext context);

class SessionItem {
  const SessionItem(this.entry, this.exercise, this.sets);
  final WorkoutExercise entry;
  final Exercise exercise;
  final List<SetEntry> sets;
}

class WorkoutSummary {
  const WorkoutSummary(this.workout, this.exercises, this.sets, this.muscles);
  final Workout workout;
  final int exercises;
  final int sets;
  final List<String> muscles;
}

/// Consultas y escrituras del registro de entrenamientos sobre los
/// repositorios existentes. Toda serie se escribe al instante en SQLite.
class WorkoutStore {
  /// [activeGymId]: gimnasio elegido en Ajustes (null = ninguno). [refresh]:
  /// fuente externa (p. ej. las preferencias) cuyo cambio recarga las pantallas.
  WorkoutStore(this.db, {this.activeGymId, this.refresh})
    : gyms = GymRepository(db),
      workouts = WorkoutRepository(db),
      sets = SetRepository(db),
      profile = ProfileRepository(db),
      activities = ActivityLogRepository(db) {
    refresh?.addListener(_onRefresh);
  }

  final Listenable? refresh;
  final int? Function()? activeGymId;
  bool _disposed = false;

  void _onRefresh() {
    if (!_disposed) changes.value++;
  }

  /// Quita el listener de [refresh] y libera [changes].
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    refresh?.removeListener(_onRefresh);
    changes.dispose();
  }

  final AppDatabase db;
  final GymRepository gyms;
  final WorkoutRepository workouts;
  final SetRepository sets;
  final ProfileRepository profile;
  final ActivityLogRepository activities;

  /// Sube con cada escritura; las pantallas que listan datos lo escuchan.
  final changes = ValueNotifier<int>(0);
  T _bump<T>(T v) {
    changes.value++;
    return v;
  }

  /// Notifica cambios externos (p. ej. al guardar una actividad de cardio).
  void notifyChanged() {
    if (!_disposed) changes.value++;
  }

  /// Gimnasio activo de Ajustes si es válido; si no, el del último
  /// entrenamiento; si no, el primero; si no hay ninguno, crea "Mi gimnasio".
  Future<Gym> activeGym() async {
    final chosen = activeGymId?.call();
    if (chosen != null) {
      final g = await gyms.byId(chosen);
      if (g != null) return g;
    }
    final last = await workouts.recent(limit: 1);
    if (last.isNotEmpty) {
      final g = await gyms.byId(last.first.gymId);
      if (g != null) return g;
    }
    final all = await gyms.all();
    if (all.isNotEmpty) return all.first;
    final id = await gyms.add('Mi gimnasio', WeightUnit.kg);
    return (await gyms.byId(id))!;
  }

  Future<int> start(DateTime day, TimeSlot slot, int gymId) async {
    await _closeOrphans();
    return _bump(await workouts.add(dayOf(day), slot, gymId));
  }

  /// Entrenamientos sin terminar que ya no son el actual ([keepId]): sin
  /// series se eliminan; con series se marcan terminados (la tabla de series
  /// no guarda hora, se usa la fecha del entrenamiento) para no perder datos.
  Future<void> _closeOrphans({int? keepId}) async {
    final open = await (db.select(
      db.workouts,
    )..where((w) => w.finishedAt.isNull())).get();
    for (final w in open.where((w) => w.id != keepId)) {
      if ((await summary(w)).sets == 0) {
        await (db.delete(db.workouts)..where((x) => x.id.equals(w.id))).go();
      } else {
        await (db.update(db.workouts)..where((x) => x.id.equals(w.id))).write(
          WorkoutsCompanion(finishedAt: Value(w.date)),
        );
      }
    }
  }

  Future<Workout?> workout(int id) =>
      (db.select(db.workouts)..where((w) => w.id.equals(id))).getSingleOrNull();

  /// El entrenamiento en curso más reciente; cierra los huérfanos antiguos.
  Future<Workout?> unfinished() async {
    final latest =
        await (db.select(db.workouts)
              ..where((w) => w.finishedAt.isNull())
              ..orderBy([(w) => OrderingTerm.desc(w.id)])
              ..limit(1))
            .getSingleOrNull();
    if (latest == null) return null;
    await _closeOrphans(keepId: latest.id);
    return latest;
  }

  /// Termina el entrenamiento; si no tiene ejercicios lo descarta.
  Future<void> finish(int id) async {
    if ((await workouts.exercisesOf(id)).isEmpty) {
      await (db.delete(db.workouts)..where((w) => w.id.equals(id))).go();
    } else {
      await (db.update(db.workouts)..where((w) => w.id.equals(id))).write(
        WorkoutsCompanion(finishedAt: Value(DateTime.now())),
      );
    }
    _bump(null);
  }

  Future<List<SessionItem>> items(int workoutId) async {
    final out = <SessionItem>[];
    for (final we in await workouts.exercisesOf(workoutId)) {
      final ex = await (db.select(
        db.exercises,
      )..where((e) => e.id.equals(we.exerciseId))).getSingle();
      out.add(SessionItem(we, ex, await sets.of(we.id)));
    }
    return out;
  }

  Future<int> addExercise(int workoutId, int exerciseId) async {
    // MAX+1 dentro de una transacción: un doble toque no repite posición.
    return _bump(
      await db.transaction(() async {
        final last = (await workouts.exercisesOf(workoutId)).lastOrNull;
        return workouts.addExercise(
          workoutId,
          exerciseId,
          last == null ? 0 : last.position + 1,
        );
      }),
    );
  }

  Future<void> removeExercise(int workoutId, int weId) async {
    await (db.delete(
      db.workoutExercises,
    )..where((x) => x.id.equals(weId))).go();
    await _renumber(workoutId);
    _bump(null);
  }

  /// Guarda o limpia la nota de un ejercicio de la sesión.
  Future<void> setExerciseNote(int weId, String? note) async {
    await workouts.setExerciseNote(weId, note);
    _bump(null);
  }

  /// Cambia de ejercicio en la sesión de forma atómica conservando las series
  /// (o vaciando sus valores si [keepValues] es false). Devuelve el id del
  /// `workout_exercise` resultante.
  Future<int> changeExercise({
    required int workoutId,
    required int workoutExerciseId,
    required int newExerciseId,
    bool keepValues = true,
  }) async {
    final id = await workouts.changeExercise(
      workoutId: workoutId,
      workoutExerciseId: workoutExerciseId,
      newExerciseId: newExerciseId,
      keepValues: keepValues,
    );
    return _bump(id);
  }

  /// [order] = ids de workout_exercise en el orden nuevo.
  Future<void> reorder(List<int> order) async {
    await db.transaction(() async {
      for (var i = 0; i < order.length; i++) {
        await (db.update(db.workoutExercises)
              ..where((x) => x.id.equals(order[i])))
            .write(WorkoutExercisesCompanion(position: Value(i)));
      }
    });
    _bump(null);
  }

  Future<void> _renumber(int workoutId) async =>
      reorder([for (final x in await workouts.exercisesOf(workoutId)) x.id]);

  Future<SetEntry> addSet(int weId, int reps, EnteredWeight? w) async {
    final id = await db.transaction(() async {
      final last = (await sets.of(weId)).lastOrNull;
      return sets.add(weId, last == null ? 0 : last.idx + 1, reps, w);
    });
    _bump(null);
    return (db.select(
      db.setEntries,
    )..where((s) => s.id.equals(id))).getSingle();
  }

  /// Inserta una serie en la posición [idx] y recorre las siguientes.
  Future<int> insertSetAt(int weId, int idx, int reps, EnteredWeight? w) async {
    final id = await db.transaction(() async {
      await db.customUpdate(
        'UPDATE set_entry SET idx = idx + 1 '
        'WHERE workout_exercise_id = ? AND idx >= ?',
        variables: [Variable.withInt(weId), Variable.withInt(idx)],
        updates: {db.setEntries},
      );
      return sets.add(weId, idx, reps, w);
    });
    _bump(null);
    return id;
  }

  Future<void> updateSet(int id, int reps, EnteredWeight? w) async {
    await (db.update(db.setEntries)..where((s) => s.id.equals(id))).write(
      SetEntriesCompanion(
        reps: Value(reps),
        weightKg: Value(w?.kg),
        enteredWeight: Value(w?.value),
        enteredUnit: Value(w?.unit),
      ),
    );
    _bump(null);
  }

  Future<void> deleteSet(int weId, int id) async {
    await (db.delete(db.setEntries)..where((s) => s.id.equals(id))).go();
    await db.transaction(() async {
      final rest = await sets.of(weId);
      for (var i = 0; i < rest.length; i++) {
        await (db.update(db.setEntries)..where((s) => s.id.equals(rest[i].id)))
            .write(SetEntriesCompanion(idx: Value(i)));
      }
    });
    _bump(null);
  }

  /// Modo "Igual para todas": reemplaza las series por [n] filas iguales.
  Future<void> replaceSets(int weId, int n, int reps, EnteredWeight? w) async {
    await db.transaction(() async {
      await (db.delete(
        db.setEntries,
      )..where((s) => s.workoutExerciseId.equals(weId))).go();
      for (var i = 0; i < n; i++) {
        await sets.add(weId, i, reps, w);
      }
    });
    _bump(null);
  }

  /// Última serie con peso de [exerciseId] en otro entrenamiento.
  Future<SetEntry?> lastWeighted(int exerciseId, int exceptWorkoutId) async {
    final q =
        db.select(db.setEntries).join([
            innerJoin(
              db.workoutExercises,
              db.workoutExercises.id.equalsExp(db.setEntries.workoutExerciseId),
            ),
            innerJoin(
              db.workouts,
              db.workouts.id.equalsExp(db.workoutExercises.workoutId),
            ),
          ])
          ..where(
            db.workoutExercises.exerciseId.equals(exerciseId) &
                db.workouts.id.equals(exceptWorkoutId).not() &
                db.setEntries.weightKg.isNotNull(),
          )
          ..orderBy([
            OrderingTerm.desc(db.workouts.date),
            OrderingTerm.desc(db.workouts.id),
            OrderingTerm.desc(db.setEntries.idx),
          ])
          ..limit(1);
    final r = await q.getSingleOrNull();
    return r?.readTable(db.setEntries);
  }

  /// Récord de peso: el máximo de [exerciseId] en [workoutId] supera al de
  /// todos los demás entrenos. Sin historial previo con peso no cuenta.
  Future<bool> isWeightRecord(int exerciseId, int workoutId) async {
    final r = await db
        .customSelect(
          'SELECT MAX(CASE WHEN w.id = ?1 THEN s.weight_kg END) AS cur, '
          'MAX(CASE WHEN w.id <> ?1 THEN s.weight_kg END) AS prev '
          'FROM workout w '
          'JOIN workout_exercise we ON we.workout_id = w.id '
          'JOIN set_entry s ON s.workout_exercise_id = we.id '
          'WHERE we.exercise_id = ?2',
          variables: [
            Variable.withInt(workoutId),
            Variable.withInt(exerciseId),
          ],
          readsFrom: <ResultSetImplementation>{
            db.workouts,
            db.workoutExercises,
            db.setEntries,
          },
        )
        .getSingle();
    final cur = r.readNullable<double>('cur');
    final prev = r.readNullable<double>('prev');
    return cur != null && prev != null && cur > prev;
  }

  /// Rutinas por nombre, cada una con sus ejercicios en orden.
  Future<List<({Routine routine, List<Exercise> exercises})>> routines() async {
    final all = await (db.select(
      db.routines,
    )..orderBy([(r) => OrderingTerm.asc(r.name)])).get();
    final out = <({Routine routine, List<Exercise> exercises})>[];
    for (final r in all) {
      final rows =
          await (db.select(db.routineExercises).join([
                  innerJoin(
                    db.exercises,
                    db.exercises.id.equalsExp(db.routineExercises.exerciseId),
                  ),
                ])
                ..where(db.routineExercises.routineId.equals(r.id))
                ..orderBy([OrderingTerm.asc(db.routineExercises.position)]))
              .get();
      out.add((
        routine: r,
        exercises: [for (final row in rows) row.readTable(db.exercises)],
      ));
    }
    return out;
  }

  /// Crea la rutina, o reemplaza nombre y ejercicios de [id]. Devuelve su id.
  Future<int> saveRoutine(
    String name,
    List<int> exerciseIds, {
    int? id,
  }) async => _bump(
    await db.transaction(() async {
      final routineId =
          id ??
          await db
              .into(db.routines)
              .insert(RoutinesCompanion.insert(name: name.trim()));
      if (id != null) {
        await (db.update(db.routines)..where((r) => r.id.equals(id))).write(
          RoutinesCompanion(name: Value(name.trim())),
        );
        await (db.delete(
          db.routineExercises,
        )..where((r) => r.routineId.equals(id))).go();
      }
      for (var i = 0; i < exerciseIds.length; i++) {
        await db
            .into(db.routineExercises)
            .insert(
              RoutineExercisesCompanion.insert(
                routineId: routineId,
                exerciseId: exerciseIds[i],
                position: i,
              ),
            );
      }
      return routineId;
    }),
  );

  Future<void> deleteRoutine(int id) async {
    await (db.delete(db.routines)..where((r) => r.id.equals(id))).go();
    _bump(null);
  }

  /// Agrega al entreno los ejercicios de la rutina, sin series: un entreno
  /// solo cuenta cuando se registra alguna.
  Future<void> addRoutine(int workoutId, int routineId) async {
    final rows =
        await (db.select(db.routineExercises)
              ..where((r) => r.routineId.equals(routineId))
              ..orderBy([(r) => OrderingTerm.asc(r.position)]))
            .get();
    for (final row in rows) {
      await addExercise(workoutId, row.exerciseId);
    }
  }

  /// Copia ejercicios y series (con sus valores tal como se ingresaron) de
  /// [sourceId] a [workoutId]. Las notas no se copian.
  Future<void> copyInto(int workoutId, int sourceId) async {
    await db.transaction(() async {
      for (final it in await items(sourceId)) {
        final we = await workouts.addExercise(
          workoutId,
          it.exercise.id,
          it.entry.position,
        );
        for (final s in it.sets) {
          final w = s.enteredWeight != null && s.enteredUnit != null
              ? EnteredWeight(s.enteredWeight!, s.enteredUnit!)
              : s.weightKg != null
              ? EnteredWeight(s.weightKg!, WeightUnit.kg)
              : null;
          await sets.add(we, s.idx, s.reps, w);
        }
      }
    });
    _bump(null);
  }

  Future<WorkoutSummary> summary(Workout w, {String lang = 'es'}) async {
    final items = await this.items(w.id);
    final muscles = <String>{
      for (final i in items)
        for (final m in splitMuscles(i.exercise.primaryMuscles))
          if (m.trim().isNotEmpty) muscleLabel(m.trim(), lang: lang),
    };
    return WorkoutSummary(
      w,
      items.length,
      items.fold(0, (a, i) => a + i.sets.length),
      muscles.toList(),
    );
  }

  /// Incluye el entrenamiento en curso: sus series ya están guardadas.
  Future<List<Workout>> since(DateTime from, {int? limit}) =>
      (db.select(db.workouts)
            ..where((w) => w.date.isBiggerOrEqualValue(from))
            ..orderBy([
              (w) => OrderingTerm.desc(w.date),
              (w) => OrderingTerm.desc(w.id),
            ])
            ..limit(limit ?? 1000))
          .get();

  Future<List<Workout>> lastFinished(int n) =>
      (db.select(db.workouts)
            ..where((w) => w.finishedAt.isNotNull())
            ..orderBy([
              (w) => OrderingTerm.desc(w.date),
              (w) => OrderingTerm.desc(w.id),
            ])
            ..limit(n))
          .get();
}
