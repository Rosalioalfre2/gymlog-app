import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymlog/data/database.dart';
import 'package:gymlog/data/repositories.dart';
import 'package:gymlog/units.dart';
import 'package:sqlite3/sqlite3.dart' as sql;

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test(
    'series con pesos distintos en un ejercicio; peso nulo sin peso',
    () async {
      final gymId = await GymRepository(db).add('Smart Fit', WeightUnit.lb);
      final press = await ExerciseRepository(db).add(
        ExercisesCompanion.insert(
          name: 'Bench press',
          kind: ExerciseKind.freeWeight,
          source: ExerciseSource.catalog,
        ),
      );
      final sentadilla = await ExerciseRepository(db).add(
        ExercisesCompanion.insert(
          name: 'Air squat',
          kind: ExerciseKind.bodyweight,
          source: ExerciseSource.custom,
        ),
      );
      final workouts = WorkoutRepository(db);
      final w = await workouts.add(DateTime(2026, 1, 5), TimeSlot.tarde, gymId);
      final we1 = await workouts.addExercise(w, press, 0);
      final we2 = await workouts.addExercise(w, sentadilla, 1);

      final sets = SetRepository(db);
      await sets.add(we1, 0, 10, const EnteredWeight(135, WeightUnit.lb));
      await sets.add(we1, 1, 8, const EnteredWeight(155, WeightUnit.lb));
      await sets.add(we1, 2, 6, const EnteredWeight(60, WeightUnit.kg));
      await sets.add(we2, 0, 20);

      final rows = await sets.of(we1);
      expect(rows.map((s) => s.enteredWeight), [135, 155, 60]);
      expect(rows.map((s) => s.enteredUnit), [
        WeightUnit.lb,
        WeightUnit.lb,
        WeightUnit.kg,
      ]);
      expect(rows[0].weightKg, closeTo(135 * kgPerLb, 1e-9));
      expect(rows[2].weightKg, 60);

      final bw = (await sets.of(we2)).single;
      expect(bw.weightKg, isNull);
      expect(bw.enteredWeight, isNull);
      expect(bw.enteredUnit, isNull);
    },
  );

  test('perfil es una sola fila y búsqueda de ejercicios', () async {
    final p = ProfileRepository(db);
    expect(await p.get(), isNull);
    await p.save('Ana');
    await p.save('Ana B', photoPath: '/x.jpg');
    expect((await p.get())!.name, 'Ana B');
    expect(await db.select(db.profiles).get(), hasLength(1));

    final ex = ExerciseRepository(db);
    await ex.add(
      ExercisesCompanion.insert(
        name: 'Leg press',
        kind: ExerciseKind.machine,
        source: ExerciseSource.catalog,
      ),
    );
    expect(await ex.search('press'), hasLength(1));
    expect(await ex.search('zzz'), isEmpty);
  });

  test('migración v2 -> v3 conserva image existente como foto posición 0', () async {
    final tmp = await Directory.systemTemp.createTemp('gymlog_mig_');
    addTearDown(() => tmp.delete(recursive: true));
    final file = File('${tmp.path}/v2.sqlite');
    final raw = sql.sqlite3.open(file.path);
    raw.execute('''
      CREATE TABLE gym (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        unit TEXT NOT NULL
      );
      CREATE TABLE exercise (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        kind TEXT NOT NULL,
        equipment TEXT NULL,
        primary_muscles TEXT NOT NULL DEFAULT '',
        secondary_muscles TEXT NOT NULL DEFAULT '',
        image TEXT NULL,
        source TEXT NOT NULL,
        gym_id INTEGER NULL REFERENCES gym (id)
      );
      CREATE TABLE workout (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        date INTEGER NOT NULL,
        time_slot TEXT NOT NULL,
        gym_id INTEGER NOT NULL REFERENCES gym (id),
        notes TEXT NULL,
        finished_at INTEGER NULL
      );
      CREATE TABLE workout_exercise (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        workout_id INTEGER NOT NULL REFERENCES workout (id) ON DELETE CASCADE,
        exercise_id INTEGER NOT NULL REFERENCES exercise (id),
        position INTEGER NOT NULL
      );
      CREATE TABLE set_entry (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        workout_exercise_id INTEGER NOT NULL REFERENCES workout_exercise (id) ON DELETE CASCADE,
        idx INTEGER NOT NULL,
        reps INTEGER NOT NULL,
        weight_kg REAL NULL,
        entered_weight REAL NULL,
        entered_unit TEXT NULL
      );
      CREATE TABLE profile (
        id INTEGER NOT NULL PRIMARY KEY,
        name TEXT NOT NULL,
        photo_path TEXT NULL
      );
      INSERT INTO exercise (id, name, kind, primary_muscles, image, source)
        VALUES (1, 'Press propio', 'machine', 'Pecho', '/fotos/press.jpg', 'custom');
      INSERT INTO exercise (id, name, kind, primary_muscles, image, source)
        VALUES (2, 'Sin foto', 'machine', 'Pecho', NULL, 'custom');
      PRAGMA user_version = 2;
    ''');
    raw.close();

    final migrated = AppDatabase(NativeDatabase(file));
    addTearDown(migrated.close);

    final photos1 = await ExercisePhotoRepository(migrated).of(1);
    expect(photos1, hasLength(1));
    expect(photos1.single.path, '/fotos/press.jpg');
    expect(photos1.single.position, 0);

    final photos2 = await ExercisePhotoRepository(migrated).of(2);
    expect(photos2, isEmpty);

    final ex1 = await (migrated.select(
      migrated.exercises,
    )..where((e) => e.id.equals(1))).getSingle();
    expect(ex1.image, '/fotos/press.jpg');
  });

  test('fotos de ejercicio: tope de 5, reordenar cambia portada y quitar', () async {
    final exId = await ExerciseRepository(db).add(
      ExercisesCompanion.insert(
        name: 'Prensa propia',
        kind: ExerciseKind.machine,
        source: ExerciseSource.custom,
      ),
    );
    final repo = ExercisePhotoRepository(db);

    for (var i = 0; i < 5; i++) {
      await repo.add(exId, '/fotos/f$i.jpg');
    }
    expect(await repo.of(exId), hasLength(5));
    await expectLater(repo.add(exId, '/fotos/f5.jpg'), throwsStateError);
    await expectLater(
      repo.saveAll(exId, [for (var i = 0; i < 6; i++) '/fotos/x$i.jpg']),
      throwsArgumentError,
    );

    // Portada inicial es f0.
    Future<String?> cover() async =>
        (await (db.select(db.exercises)..where((e) => e.id.equals(exId)))
                .getSingle())
            .image;
    expect(await cover(), '/fotos/f0.jpg');

    // Reordenar: mover posición 2 (f2) a posición 0 cambia la portada.
    await repo.reorder(exId, 2, 0);
    final reordered = await repo.of(exId);
    expect(reordered.map((p) => p.path), [
      '/fotos/f2.jpg',
      '/fotos/f0.jpg',
      '/fotos/f1.jpg',
      '/fotos/f3.jpg',
      '/fotos/f4.jpg',
    ]);
    expect(reordered.map((p) => p.position), [0, 1, 2, 3, 4]);
    expect(await cover(), '/fotos/f2.jpg');

    // Quitar portada promueve la siguiente.
    await repo.remove(reordered.first.id);
    final afterRemove = await repo.of(exId);
    expect(afterRemove.map((p) => p.path), [
      '/fotos/f0.jpg',
      '/fotos/f1.jpg',
      '/fotos/f3.jpg',
      '/fotos/f4.jpg',
    ]);
    expect(await cover(), '/fotos/f0.jpg');
  });

  test('migración v3 -> v4 crea activity_logs y conserva datos previos', () async {
    final tmp = await Directory.systemTemp.createTemp('gymlog_mig4_');
    addTearDown(() => tmp.delete(recursive: true));
    final file = File('${tmp.path}/v3.sqlite');
    final raw = sql.sqlite3.open(file.path);
    raw.execute('''
      CREATE TABLE gym (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        unit TEXT NOT NULL
      );
      CREATE TABLE exercise (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        kind TEXT NOT NULL,
        equipment TEXT NULL,
        primary_muscles TEXT NOT NULL DEFAULT '',
        secondary_muscles TEXT NOT NULL DEFAULT '',
        image TEXT NULL,
        source TEXT NOT NULL,
        gym_id INTEGER NULL REFERENCES gym (id)
      );
      CREATE TABLE exercise_photos (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        exercise_id INTEGER NOT NULL REFERENCES exercise (id) ON DELETE CASCADE,
        path TEXT NOT NULL,
        position INTEGER NOT NULL
      );
      CREATE TABLE workout (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        date INTEGER NOT NULL,
        time_slot TEXT NOT NULL,
        gym_id INTEGER NOT NULL REFERENCES gym (id),
        notes TEXT NULL,
        finished_at INTEGER NULL
      );
      CREATE TABLE workout_exercise (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        workout_id INTEGER NOT NULL REFERENCES workout (id) ON DELETE CASCADE,
        exercise_id INTEGER NOT NULL REFERENCES exercise (id),
        position INTEGER NOT NULL
      );
      CREATE TABLE set_entry (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        workout_exercise_id INTEGER NOT NULL REFERENCES workout_exercise (id) ON DELETE CASCADE,
        idx INTEGER NOT NULL,
        reps INTEGER NOT NULL,
        weight_kg REAL NULL,
        entered_weight REAL NULL,
        entered_unit TEXT NULL
      );
      CREATE TABLE profile (
        id INTEGER NOT NULL PRIMARY KEY,
        name TEXT NOT NULL,
        photo_path TEXT NULL
      );
      INSERT INTO gym (id, name, unit) VALUES (1, 'Iron Gym', 'kg');
      PRAGMA user_version = 3;
    ''');
    raw.close();

    final migrated = AppDatabase(NativeDatabase(file));
    addTearDown(migrated.close);

    expect((await GymRepository(migrated).all()).single.name, 'Iron Gym');
    final repo = ActivityLogRepository(migrated);
    final id = await repo.add(
      day: DateTime(2026, 12, 15, 18, 30),
      activityId: 'swim',
      durationSec: 2700,
      distanceM: 1500,
      laps: 30,
      caloriesKcal: 380,
      createdAt: DateTime(2026, 12, 15, 18, 30),
    );
    expect(id, greaterThan(0));
    final logs = await repo.recent();
    expect(logs, hasLength(1));
    expect(logs.single.day, DateTime(2026, 12, 15));
    expect(logs.single.activityId, 'swim');
    expect(logs.single.durationSec, 2700);
    expect(logs.single.distanceM, 1500);
    expect(logs.single.laps, 30);
    expect(logs.single.caloriesKcal, 380);
  });

  test(
    'migración v4 -> v5 crea body_measurements y conserva datos previos',
    () async {
      final tmp = await Directory.systemTemp.createTemp('gymlog_mig5_');
      addTearDown(() => tmp.delete(recursive: true));
      final file = File('${tmp.path}/v4.sqlite');
      final raw = sql.sqlite3.open(file.path);
      raw.execute('''
        CREATE TABLE gym (
          id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          unit TEXT NOT NULL
        );
        CREATE TABLE exercise (
          id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          kind TEXT NOT NULL,
          equipment TEXT NULL,
          primary_muscles TEXT NOT NULL DEFAULT '',
          secondary_muscles TEXT NOT NULL DEFAULT '',
          image TEXT NULL,
          source TEXT NOT NULL,
          gym_id INTEGER NULL REFERENCES gym (id)
        );
        CREATE TABLE exercise_photos (
          id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
          exercise_id INTEGER NOT NULL REFERENCES exercise (id) ON DELETE CASCADE,
          path TEXT NOT NULL,
          position INTEGER NOT NULL
        );
        CREATE TABLE workout (
          id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
          date INTEGER NOT NULL,
          time_slot TEXT NOT NULL,
          gym_id INTEGER NOT NULL REFERENCES gym (id),
          notes TEXT NULL,
          finished_at INTEGER NULL
        );
        CREATE TABLE workout_exercise (
          id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
          workout_id INTEGER NOT NULL REFERENCES workout (id) ON DELETE CASCADE,
          exercise_id INTEGER NOT NULL REFERENCES exercise (id),
          position INTEGER NOT NULL
        );
        CREATE TABLE set_entry (
          id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
          workout_exercise_id INTEGER NOT NULL REFERENCES workout_exercise (id) ON DELETE CASCADE,
          idx INTEGER NOT NULL,
          reps INTEGER NOT NULL,
          weight_kg REAL NULL,
          entered_weight REAL NULL,
          entered_unit TEXT NULL
        );
        CREATE TABLE profile (
          id INTEGER NOT NULL PRIMARY KEY,
          name TEXT NOT NULL,
          photo_path TEXT NULL
        );
        CREATE TABLE activity_logs (
          id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
          day INTEGER NOT NULL,
          activity_id TEXT NOT NULL,
          duration_sec INTEGER NOT NULL,
          distance_m REAL NULL,
          laps INTEGER NULL,
          steps INTEGER NULL,
          calories_kcal INTEGER NULL,
          created_at INTEGER NOT NULL
        );
        INSERT INTO gym (id, name, unit) VALUES (1, 'Power Gym', 'lb');
        PRAGMA user_version = 4;
      ''');
      raw.close();

      final migrated = AppDatabase(NativeDatabase(file));
      addTearDown(migrated.close);

      expect((await GymRepository(migrated).all()).single.name, 'Power Gym');

      final repo = BodyMeasurementRepository(migrated);
      final id = await repo.add(
        day: DateTime(2026, 12, 15, 21, 0),
        weight: const EnteredWeight(172.5, WeightUnit.lb),
        waist: const EnteredLength(33, MeasurementUnit.inch),
        chest: const EnteredLength(40, MeasurementUnit.inch),
      );
      expect(id, greaterThan(0));

      final rows = await repo.allAscending();
      expect(rows, hasLength(1));
      final m = rows.single;
      expect(m.day, DateTime(2026, 12, 15));
      expect(m.weightKg, closeTo(172.5 * kgPerLb, 1e-9));
      expect(m.enteredWeight, 172.5);
      expect(m.enteredWeightUnit, WeightUnit.lb);
      expect(m.waistCm, closeTo(33 * cmPerInch, 1e-9));
      expect(m.enteredWaist, 33);
      expect(m.chestCm, closeTo(40 * cmPerInch, 1e-9));
      expect(m.enteredChest, 40);
      expect(m.enteredLengthUnit, MeasurementUnit.inch);
      expect(m.armCm, isNull);
    },
  );

  test(
    'migración v5 -> v6 agrega columna notes en workout_exercise sin perder datos',
    () async {
      final tmp = await Directory.systemTemp.createTemp('gymlog_mig_v6_');
      addTearDown(() => tmp.delete(recursive: true));
      final file = File('${tmp.path}/v5.sqlite');
      final raw = sql.sqlite3.open(file.path);
      raw.execute('''
        CREATE TABLE gym (
          id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          unit TEXT NOT NULL
        );
        CREATE TABLE exercise (
          id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          kind TEXT NOT NULL,
          equipment TEXT NULL,
          primary_muscles TEXT NOT NULL DEFAULT '',
          secondary_muscles TEXT NOT NULL DEFAULT '',
          image TEXT NULL,
          source TEXT NOT NULL,
          gym_id INTEGER NULL REFERENCES gym (id)
        );
        CREATE TABLE exercise_photos (
          id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
          exercise_id INTEGER NOT NULL REFERENCES exercise (id) ON DELETE CASCADE,
          path TEXT NOT NULL,
          position INTEGER NOT NULL
        );
        CREATE TABLE workout (
          id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
          date INTEGER NOT NULL,
          time_slot TEXT NOT NULL,
          gym_id INTEGER NOT NULL REFERENCES gym (id),
          notes TEXT NULL,
          finished_at INTEGER NULL
        );
        CREATE TABLE workout_exercise (
          id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
          workout_id INTEGER NOT NULL REFERENCES workout (id) ON DELETE CASCADE,
          exercise_id INTEGER NOT NULL REFERENCES exercise (id),
          position INTEGER NOT NULL
        );
        CREATE TABLE set_entry (
          id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
          workout_exercise_id INTEGER NOT NULL REFERENCES workout_exercise (id) ON DELETE CASCADE,
          idx INTEGER NOT NULL,
          reps INTEGER NOT NULL,
          weight_kg REAL NULL,
          entered_weight REAL NULL,
          entered_unit TEXT NULL
        );
        CREATE TABLE profile (
          id INTEGER NOT NULL PRIMARY KEY,
          name TEXT NOT NULL,
          photo_path TEXT NULL
        );
        CREATE TABLE activity_logs (
          id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
          day INTEGER NOT NULL,
          activity_id TEXT NOT NULL,
          duration_sec INTEGER NOT NULL,
          distance_m REAL NULL,
          laps INTEGER NULL,
          steps INTEGER NULL,
          calories_kcal INTEGER NULL,
          created_at INTEGER NOT NULL
        );
        CREATE TABLE body_measurements (
          id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
          day INTEGER NOT NULL,
          weight_kg REAL NULL,
          entered_weight REAL NULL,
          entered_weight_unit TEXT NULL,
          waist_cm REAL NULL,
          chest_cm REAL NULL,
          arm_cm REAL NULL,
          stomach_cm REAL NULL,
          hip_cm REAL NULL,
          thigh_cm REAL NULL,
          calf_cm REAL NULL,
          entered_waist REAL NULL,
          entered_chest REAL NULL,
          entered_arm REAL NULL,
          entered_stomach REAL NULL,
          entered_hip REAL NULL,
          entered_thigh REAL NULL,
          entered_calf REAL NULL,
          entered_length_unit TEXT NULL
        );
        INSERT INTO gym (id, name, unit) VALUES (1, 'Power Gym', 'kg');
        INSERT INTO exercise (id, name, kind, source) VALUES (1, 'Prensa', 'machine', 'custom');
        INSERT INTO workout (id, date, time_slot, gym_id) VALUES (1, 1780000000, 'tarde', 1);
        INSERT INTO workout_exercise (id, workout_id, exercise_id, position) VALUES (1, 1, 1, 0);
        PRAGMA user_version = 5;
      ''');
      raw.close();

      final migrated = AppDatabase(NativeDatabase(file));
      addTearDown(migrated.close);

      final repo = WorkoutRepository(migrated);
      final before = await repo.exercisesOf(1);
      expect(before, hasLength(1));
      expect(before.single.notes, isNull);

      await repo.setExerciseNote(1, 'Asiento 4');
      final after = await repo.exercisesOf(1);
      expect(after.single.notes, 'Asiento 4');
    },
  );
}
