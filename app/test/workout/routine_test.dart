import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymlog/app.dart';
import 'package:gymlog/data/database.dart';
import 'package:gymlog/data/repositories.dart';
import 'package:gymlog/features/catalog/catalog_data.dart';
import 'package:gymlog/features/workout/workout_scope.dart';
import 'package:gymlog/features/workout/workout_store.dart';
import 'package:gymlog/theme.dart';
import 'package:gymlog/units.dart';

void main() {
  late AppDatabase db;
  late WorkoutStore store;
  late int gymId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    store = WorkoutStore(db);
    gymId = await store.gyms.add('Smart Fit', WeightUnit.kg);
  });

  tearDown(() => db.close());

  Future<Exercise> addEx(String name) async {
    final id = await ExerciseRepository(db).add(
      ExercisesCompanion.insert(
        name: name,
        kind: ExerciseKind.machine,
        primaryMuscles: const Value('quadriceps'),
        source: ExerciseSource.custom,
      ),
    );
    return (db.select(db.exercises)..where((e) => e.id.equals(id))).getSingle();
  }

  test('guardar, reemplazar, usar y borrar una rutina', () async {
    final a = await addEx('Prensa');
    final b = await addEx('Hack');
    final id = await store.saveRoutine(' Pierna ', [a.id, b.id]);

    var routines = await store.routines();
    expect(routines.single.routine.name, 'Pierna');
    expect(routines.single.exercises.map((e) => e.id), [a.id, b.id]);

    expect(await store.saveRoutine('Pierna B', [b.id, a.id], id: id), id);
    routines = await store.routines();
    expect(routines.single.routine.name, 'Pierna B');
    expect(routines.single.exercises.map((e) => e.id), [b.id, a.id]);

    final w = await store.start(DateTime(2026, 6, 1), TimeSlot.tarde, gymId);
    await store.addRoutine(w, id);
    final items = await store.items(w);
    expect(items.map((i) => i.exercise.id), [b.id, a.id]);
    expect(items.expand((i) => i.sets), isEmpty);

    // Cambiar un ejercicio ese día no toca la rutina.
    await store.changeExercise(
      workoutId: w,
      workoutExerciseId: items.first.entry.id,
      newExerciseId: a.id,
    );
    routines = await store.routines();
    expect(routines.single.exercises.map((e) => e.id), [b.id, a.id]);

    await store.deleteRoutine(id);
    expect(await store.routines(), isEmpty);
    expect(await db.select(db.routineExercises).get(), isEmpty);
  });

  test('borrar un ejercicio propio lo saca de las rutinas', () async {
    final a = await addEx('Prensa');
    final b = await addEx('Hack');
    await store.saveRoutine('Pierna', [a.id, b.id]);
    expect(await deleteCustomExercise(db, a.id), isTrue);
    expect((await store.routines()).single.exercises.map((e) => e.id), [b.id]);
  });

  test('migración 6 → 7 crea las tablas sin perder datos', () async {
    final tmp = await Directory.systemTemp.createTemp('routine_migration');
    addTearDown(() => tmp.delete(recursive: true));
    final file = File('${tmp.path}/db.sqlite');
    final v6 = AppDatabase(NativeDatabase(file));
    await WorkoutStore(v6).gyms.add('Power Gym', WeightUnit.kg);
    await v6.customStatement('DROP TABLE routine_exercise');
    await v6.customStatement('DROP TABLE routine');
    await v6.customStatement('PRAGMA user_version = 6');
    await v6.close();

    final migrated = AppDatabase(NativeDatabase(file));
    addTearDown(migrated.close);
    expect(
      (await migrated.select(migrated.gyms).get()).single.name,
      'Power Gym',
    );
    expect(await migrated.select(migrated.routines).get(), isEmpty);
    expect(await migrated.select(migrated.routineExercises).get(), isEmpty);
  });

  testWidgets('crear rutina al empezar un entreno y abrirlo con ella', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final prensa = (await tester.runAsync(() => addEx('Prensa de piernas')))!;
    await tester.runAsync(() => store.profile.save('Carlos'));
    await tester.pumpWidget(
      WorkoutScope(
        store: store,
        pickExercise: (_) async => prensa,
        child: MaterialApp.router(
          theme: buildTheme(),
          routerConfig: buildRouter(),
        ),
      ),
    );
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> tapOn(Finder f) async {
      await tester.ensureVisible(f);
      await tester.pump();
      await tester.tap(f);
      await settle();
    }

    await settle();
    await tapOn(find.text('Registrar entrenamiento'));
    expect(find.text('Sin rutina'), findsOneWidget);
    await tapOn(find.text('Cambiar').last); // la fila de rutina es la última
    await tapOn(find.text('Nueva rutina'));
    await tester.enterText(find.byType(TextField), 'Pierna');
    await tapOn(find.text('+ Agregar ejercicio'));
    await tapOn(find.text('Guardar rutina'));
    // La rutina recién creada queda elegida.
    expect(find.text('Pierna'), findsOneWidget);
    await tapOn(find.text('Empezar'));
    expect(find.text('Prensa de piernas'), findsOneWidget);
    expect(find.byTooltip('Guardar como rutina'), findsOneWidget);
  });
}
