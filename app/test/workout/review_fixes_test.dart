import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymlog/app.dart';
import 'package:gymlog/data/database.dart';
import 'package:gymlog/data/repositories.dart';
import 'package:gymlog/features/workout/workout_scope.dart';
import 'package:gymlog/features/workout/workout_store.dart';
// ignore: depend_on_referenced_packages
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:gymlog/theme.dart';
import 'package:gymlog/units.dart';

import 'dart:io';

Future<int> exercise(AppDatabase db, ExerciseKind k) => db
    .into(db.exercises)
    .insert(
      ExercisesCompanion.insert(
        name: 'Ej',
        kind: k,
        source: ExerciseSource.custom,
      ),
    );

Future<void> pumpApp(
  WidgetTester tester,
  WorkoutStore store, {
  String? start,
}) async {
  await tester.binding.setSurfaceSize(const Size(390, 844));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    WorkoutScope(
      store: store,
      pickExercise: (_) async => null,
      child: MaterialApp.router(
        theme: buildTheme(),
        routerConfig: buildRouter(),
      ),
    ),
  );
  await settle(tester);
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late WorkoutStore store;
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    store = WorkoutStore(db);
  });
  tearDown(() => db.close());

  testWidgets('agregar serie con la anterior inválida no inventa 10 ni 0', (
    tester,
  ) async {
    final gym = await store.gyms.add('Casa', WeightUnit.lb);
    final w = await store.start(DateTime.now(), TimeSlot.tarde, gym);
    final we = await store.addExercise(
      w,
      await exercise(db, ExerciseKind.machine),
    );
    await store.addSet(we, 8, const EnteredWeight(100, WeightUnit.lb));
    await pumpApp(tester, store);
    await tester.tap(find.text('Continuar'));
    await settle(tester);
    await tester.tap(find.text('Ej'));
    await settle(tester);
    await tester.tap(find.text('Serie por serie'));
    await settle(tester);

    // Válida: copia 8 reps y 100 lb de la anterior.
    await tester.tap(find.text('+ Agregar serie'));
    await settle(tester);
    var rows = (await tester.runAsync(() => store.sets.of(we)))!;
    expect(rows.map((r) => [r.reps, r.weightKg]), [
      [8, 100 * kgPerLb],
      [8, 100 * kgPerLb],
    ]);

    // Peso de la última en 0 (inválido): no agrega y avisa.
    await tester.enterText(find.byType(TextField).at(3), '0');
    await settle(tester);
    await tester.tap(find.text('+ Agregar serie'));
    await settle(tester);
    rows = (await tester.runAsync(() => store.sets.of(we)))!;
    expect(rows, hasLength(2));
    expect(find.textContaining('Corrige la serie 2'), findsOneWidget);
    expect(find.textContaining('hasta 4409 lb'), findsWidgets);
    expect(find.textContaining('hasta 2000 kg'), findsNothing);
  });

  testWidgets('mensaje de límite en Igual para todas usa lb', (tester) async {
    final gym = await store.gyms.add('Casa', WeightUnit.lb);
    final w = await store.start(DateTime.now(), TimeSlot.tarde, gym);
    await store.addExercise(w, await exercise(db, ExerciseKind.machine));
    await pumpApp(tester, store);
    await tester.tap(find.text('Continuar'));
    await settle(tester);
    await tester.tap(find.text('Ej'));
    await settle(tester);
    await tester.tap(find.text('Igual para todas'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).at(2), '99999');
    await tester.pump();
    expect(find.textContaining('mayor que 0 y hasta 4409 lb'), findsOneWidget);
    expect(find.textContaining('kg'), findsNothing);
  });

  testWidgets('Inicio cuenta días distintos con series, incluido el en curso', (
    tester,
  ) async {
    final gym = await store.gyms.add('Casa', WeightUnit.kg);
    final ex = await exercise(db, ExerciseKind.machine);
    final today = DateTime.now();
    // Dos sesiones terminadas el mismo día (1 día) + una en curso hoy.
    final base = DateTime(
      today.year,
      today.month,
      today.day - (today.weekday - 1),
    );
    for (var i = 0; i < 2; i++) {
      final w = await store.start(base, TimeSlot.manana, gym);
      final we = await store.addExercise(w, ex);
      await store.addSet(we, 10, const EnteredWeight(20, WeightUnit.kg));
      await store.finish(w);
    }
    final cur = await store.start(today, TimeSlot.tarde, gym);
    final we = await store.addExercise(cur, ex);
    await store.addSet(we, 10, const EnteredWeight(20, WeightUnit.kg));
    await pumpApp(tester, store);
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pump();
    final expected = today.weekday == 1 ? 1 : 2;
    expect(
      find.text(
        expected == 1
            ? '1 entreno esta semana'
            : '$expected entrenos esta semana',
      ),
      findsOneWidget,
    );
  });

  test('huérfanos: sin series se borran, con series se terminan', () async {
    final gym = await store.gyms.add('A', WeightUnit.kg);
    final ex = await exercise(db, ExerciseKind.machine);
    final conSeries = await store.start(
      DateTime(2026, 1, 5),
      TimeSlot.tarde,
      gym,
    );
    await store.addSet(
      await store.addExercise(conSeries, ex),
      5,
      const EnteredWeight(10, WeightUnit.kg),
    );
    final vacio = await store.start(DateTime(2026, 1, 6), TimeSlot.tarde, gym);
    await store.addExercise(vacio, ex); // ejercicio sin series
    // start() ya cerró 'conSeries' (huérfano al iniciar otro).
    final actual = await store.start(DateTime(2026, 1, 7), TimeSlot.tarde, gym);
    expect(await store.workout(vacio), isNull);
    final cerrado = (await store.workout(conSeries))!;
    expect(cerrado.finishedAt, DateTime(2026, 1, 5));
    expect((await store.unfinished())!.id, actual);
  });

  test('huérfanos antiguos se cierran al reanudar', () async {
    final gym = await store.gyms.add('A', WeightUnit.kg);
    final ex = await exercise(db, ExerciseKind.machine);
    // Insertados directo: simulan datos de una versión sin esta limpieza.
    final viejo = await store.workouts.add(
      DateTime(2026, 1, 5),
      TimeSlot.tarde,
      gym,
    );
    await store.sets.add(await store.workouts.addExercise(viejo, ex, 0), 0, 5);
    final nuevo = await store.workouts.add(
      DateTime(2026, 1, 6),
      TimeSlot.tarde,
      gym,
    );
    expect((await store.unfinished())!.id, nuevo);
    expect((await store.workout(viejo))!.finishedAt, DateTime(2026, 1, 5));
  });

  test('doble toque simultáneo no repite idx ni position', () async {
    final gym = await store.gyms.add('A', WeightUnit.kg);
    final ex = await exercise(db, ExerciseKind.machine);
    final w = await store.start(DateTime(2026, 1, 5), TimeSlot.tarde, gym);
    final ids = await Future.wait([
      store.addExercise(w, ex),
      store.addExercise(w, ex),
      store.addExercise(w, ex),
    ]);
    expect((await store.items(w)).map((i) => i.entry.position).toSet(), {
      0,
      1,
      2,
    });
    await Future.wait([
      for (var i = 0; i < 3; i++)
        store.addSet(ids.first, 5, const EnteredWeight(10, WeightUnit.kg)),
    ]);
    expect((await store.sets.of(ids.first)).map((s) => s.idx), [0, 1, 2]);
  });

  test('PRAGMA foreign_keys = 1 tras abrir', () async {
    final r = await db.customSelect('PRAGMA foreign_keys').getSingle();
    expect(r.data['foreign_keys'], 1);
  });

  test('migración 1→2 conserva datos y deja series legibles', () async {
    final dir = Directory.systemTemp.createTempSync('gymlog_mig');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/v1.sqlite');
    final raw = sqlite.sqlite3.open(file.path);
    raw.execute('''
      CREATE TABLE gym (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, unit TEXT NOT NULL);
      CREATE TABLE exercise (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, kind TEXT NOT NULL, equipment TEXT, primary_muscles TEXT NOT NULL DEFAULT '', secondary_muscles TEXT NOT NULL DEFAULT '', image TEXT, source TEXT NOT NULL, gym_id INTEGER REFERENCES gym(id));
      CREATE TABLE workout (id INTEGER PRIMARY KEY AUTOINCREMENT, date INTEGER NOT NULL, time_slot TEXT NOT NULL, gym_id INTEGER NOT NULL REFERENCES gym(id), notes TEXT);
      CREATE TABLE workout_exercise (id INTEGER PRIMARY KEY AUTOINCREMENT, workout_id INTEGER NOT NULL REFERENCES workout(id) ON DELETE CASCADE, exercise_id INTEGER NOT NULL REFERENCES exercise(id), position INTEGER NOT NULL);
      CREATE TABLE set_entry (id INTEGER PRIMARY KEY AUTOINCREMENT, workout_exercise_id INTEGER NOT NULL REFERENCES workout_exercise(id) ON DELETE CASCADE, idx INTEGER NOT NULL, reps INTEGER NOT NULL, weight_kg REAL, entered_weight REAL, entered_unit TEXT);
      CREATE TABLE profile (id INTEGER NOT NULL PRIMARY KEY, name TEXT NOT NULL, photo_path TEXT);
      INSERT INTO gym VALUES (1, 'Smart Fit', 'lb');
      INSERT INTO exercise (id, name, kind, source) VALUES (1, 'Press', 'machine', 'catalog');
      INSERT INTO workout VALUES (1, 1767571200, 'tarde', 1, 'nota');
      INSERT INTO workout_exercise VALUES (1, 1, 1, 0);
      INSERT INTO set_entry VALUES (1, 1, 0, 10, 61.2349, 135, 'lb');
      INSERT INTO set_entry VALUES (2, 1, 1, 8, NULL, NULL, NULL);
      INSERT INTO profile VALUES (1, 'Ana', NULL);
      PRAGMA user_version = 1;
    ''');
    raw.close();

    final d = AppDatabase(NativeDatabase(file));
    addTearDown(d.close);
    final w = (await WorkoutRepository(d).recent()).single;
    expect(w.notes, 'nota');
    expect(w.finishedAt, w.date); // lo previo cuenta como terminado
    final sets = await SetRepository(d).of(1);
    expect(
      sets.map((s) => [s.reps, s.weightKg, s.enteredWeight, s.enteredUnit]),
      [
        [10, 61.2349, 135.0, WeightUnit.lb],
        [8, null, null, null],
      ],
    );
    expect((await ProfileRepository(d).get())!.name, 'Ana');
    expect(await WorkoutStore(d).unfinished(), isNull);
  });
}
