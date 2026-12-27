import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymlog/app.dart';
import 'package:gymlog/data/database.dart';
import 'package:gymlog/data/repositories.dart';
import 'package:gymlog/features/catalog/catalog_data.dart';
import 'package:gymlog/features/report/progress_queries.dart';
import 'package:gymlog/features/report/report_queries.dart';
import 'package:gymlog/features/workout/sets.dart';
import 'package:gymlog/features/workout/workout_scope.dart';
import 'package:gymlog/features/workout/workout_store.dart';
import 'package:gymlog/theme.dart';
import 'package:gymlog/units.dart';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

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

  Future<Exercise> addEx(
    String name, {
    required ExerciseKind kind,
    required String primaryMuscles,
    String? equipment,
    ExerciseSource source = ExerciseSource.custom,
  }) async {
    final id = await ExerciseRepository(db).add(
      ExercisesCompanion.insert(
        name: name,
        kind: kind,
        equipment: Value(equipment),
        primaryMuscles: Value(primaryMuscles),
        source: source,
      ),
    );
    return (db.select(db.exercises)..where((e) => e.id.equals(id))).getSingle();
  }

  group('Equivalencia de ejercicios', () {
    test(
      'mismo músculo y movimiento => equivalente, con cualquier equipo',
      () async {
        final prensa = await addEx(
          'Prensa de piernas',
          kind: ExerciseKind.machine,
          primaryMuscles: 'quadriceps',
          equipment: 'machine',
        );
        final hack = await addEx(
          'Sentadilla hack',
          kind: ExerciseKind.machine,
          primaryMuscles: 'quadriceps',
          equipment: 'machine',
        );
        final barra = await addEx(
          'Sentadilla con barra',
          kind: ExerciseKind.freeWeight,
          primaryMuscles: 'quadriceps',
          equipment: 'barbell',
        );
        final pechoMaq = await addEx(
          'Press en máquina',
          kind: ExerciseKind.machine,
          primaryMuscles: 'chest',
          equipment: 'machine',
        );
        final sinMusculo = await addEx(
          'Sin músculo',
          kind: ExerciseKind.machine,
          primaryMuscles: '',
        );

        expect(isEquivalentExercise(prensa, hack), isTrue);
        expect(isEquivalentExercise(prensa, prensa), isFalse);
        // Máquina ocupada: la barra también sirve.
        expect(isEquivalentExercise(prensa, barra), isTrue);
        expect(isEquivalentExercise(prensa, pechoMaq), isFalse);
        expect(isEquivalentExercise(prensa, sinMusculo), isFalse);

        final list = equivalentExercises(prensa, [
          prensa,
          pechoMaq,
          barra,
          hack,
          sinMusculo,
        ]);
        expect(list.map((e) => e.id), [hack.id, barra.id]);
      },
    );

    test('catálogo real: primero el mismo movimiento y sin cardio ni estiramientos', () {
      final json =
          jsonDecode(File(catalogAsset).readAsStringSync()) as List<dynamic>;
      var id = 0;
      final all = [
        for (final e in json)
          Exercise(
            id: id++,
            name: e['name'] as String,
            kind: e['kind'] == 'free_weight'
                ? ExerciseKind.freeWeight
                : ExerciseKind.values.byName(e['kind'] as String),
            equipment: e['equipment'] as String?,
            primaryMuscles: (e['primary_muscles'] as List).join(','),
            secondaryMuscles: (e['secondary_muscles'] as List).join(','),
            source: ExerciseSource.catalog,
          ),
      ];
      List<String> top(String name, [int n = 12]) => [
        for (final e in equivalentExercises(
          all.firstWhere((e) => e.name == name),
          all,
          lang: 'en',
          limit: n,
        ))
          e.name,
      ];
      expect(top('Leg Press', 5), contains('Hack Squat'));
      expect(top('Machine Bench Press', 4), contains('Dumbbell Bench Press'));
      expect(
        top('Triceps Pushdown', 2),
        contains('Triceps Pushdown - Rope Attachment'),
      );
      expect(top('Wide-Grip Lat Pulldown', 2), contains('V-Bar Pulldown'));
      for (final name in ['Leg Press', 'Barbell Squat', 'Lying Leg Curls']) {
        expect(
          top(name).where(
            (e) => RegExp('Snatch|Clean|Jump|Bike|Burpee|Stretch').hasMatch(e),
          ),
          isEmpty,
          reason: name,
        );
      }
    });
  });

  group('WorkoutRepository.changeExercise', () {
    test(
      'reasigna en el lugar conservando unidades y sin alterar otros días',
      () async {
        final lbGym = await store.gyms.add('Iron', WeightUnit.lb);
        final prensa = await addEx(
          'Prensa de piernas',
          kind: ExerciseKind.machine,
          primaryMuscles: 'quadriceps',
        );
        final hack = await addEx(
          'Sentadilla hack',
          kind: ExerciseKind.machine,
          primaryMuscles: 'quadriceps',
        );

        // Día anterior con prensa (no debe tocarse).
        final yesterday = DateTime(2026, 6, 10);
        final wOld = await store.start(yesterday, TimeSlot.tarde, lbGym);
        final weOld = await store.addExercise(wOld, prensa.id);
        await store.addSet(weOld, 10, const EnteredWeight(200, WeightUnit.lb));
        await store.finish(wOld);

        // Sesión activa de hoy.
        final today = DateTime(2026, 6, 11);
        final wToday = await store.start(today, TimeSlot.manana, lbGym);
        final weToday = await store.addExercise(wToday, prensa.id);
        await store.addSet(
          weToday,
          12,
          const EnteredWeight(180, WeightUnit.lb),
        );
        await store.addSet(
          weToday,
          10,
          const EnteredWeight(200, WeightUnit.lb),
        );

        final resultWeId = await store.changeExercise(
          workoutId: wToday,
          workoutExerciseId: weToday,
          newExerciseId: hack.id,
          keepValues: true,
        );
        expect(resultWeId, weToday);

        // Hoy ahora es hack con las mismas series y unidades exactas (regla 5).
        final todayItems = await store.items(wToday);
        expect(todayItems, hasLength(1));
        expect(todayItems.single.exercise.id, hack.id);
        expect(todayItems.single.sets.map((s) => s.reps), [12, 10]);
        expect(todayItems.single.sets.map((s) => s.enteredWeight), [180, 200]);
        expect(todayItems.single.sets.map((s) => s.enteredUnit), [
          WeightUnit.lb,
          WeightUnit.lb,
        ]);
        expect(
          todayItems.single.sets.first.weightKg,
          closeTo(180 * kgPerLb, 1e-9),
        );

        // Ayer sigue intacto con prensa.
        final oldItems = await store.items(wOld);
        expect(oldItems.single.exercise.id, prensa.id);
        expect(oldItems.single.sets.single.enteredWeight, 200);

        // Regla 6: siguen contando los 2 días de entreno y el progreso cambió.
        final report = await loadReport(db, today, today);
        expect(report.workouts, 2);
        expect((await progressOf(db, prensa.id)).length, 1);
        expect((await progressOf(db, hack.id)).length, 1);
      },
    );

    test(
      'transacción atómica: si falla a mitad no deja nada a medias',
      () async {
        final a = await addEx(
          'Prensa',
          kind: ExerciseKind.machine,
          primaryMuscles: 'quadriceps',
        );
        final b = await addEx(
          'Hack',
          kind: ExerciseKind.machine,
          primaryMuscles: 'quadriceps',
        );

        final w = await store.start(
          DateTime(2026, 6, 12),
          TimeSlot.tarde,
          gymId,
        );
        final weA = await store.addExercise(w, a.id);
        await store.addSet(weA, 12, const EnteredWeight(80, WeightUnit.kg));
        await store.addSet(weA, 10, const EnteredWeight(90, WeightUnit.kg));
        final weB = await store.addExercise(w, b.id);
        await store.addSet(weB, 15, const EnteredWeight(60, WeightUnit.kg));

        // Fallo simulado justo antes de confirmar la fusión.
        await expectLater(
          () => store.workouts.changeExercise(
            workoutId: w,
            workoutExerciseId: weA,
            newExerciseId: b.id,
            keepValues: false,
            beforeCommit: () async => throw StateError('fallo simulado'),
          ),
          throwsStateError,
        );

        // Estado completamente intacto tras rollback.
        final items = await store.items(w);
        expect(items.map((i) => i.exercise.id), [a.id, b.id]);
        expect(items[0].sets.map((s) => [s.idx, s.reps, s.weightKg]), [
          [0, 12, 80.0],
          [1, 10, 90.0],
        ]);
        expect(items[1].sets.map((s) => [s.idx, s.reps, s.weightKg]), [
          [0, 15, 60.0],
        ]);

        // Fallo por FK con ejercicio destino inexistente tampoco limpia series.
        await expectLater(
          () => store.workouts.changeExercise(
            workoutId: w,
            workoutExerciseId: weA,
            newExerciseId: 999999,
            keepValues: false,
          ),
          throwsA(anything),
        );
        final afterFk = await store.items(w);
        expect(afterFk[0].exercise.id, a.id);
        expect(afterFk[0].sets.map((s) => s.reps), [12, 10]);
      },
    );

    test('fusión con ejercicio ya existente en la sesión: agrega series al final y conserva notas', () async {
      final a = await addEx(
        'Prensa',
        kind: ExerciseKind.machine,
        primaryMuscles: 'quadriceps',
      );
      final b = await addEx(
        'Hack',
        kind: ExerciseKind.machine,
        primaryMuscles: 'quadriceps',
      );
      final c = await addEx(
        'Extensión',
        kind: ExerciseKind.machine,
        primaryMuscles: 'quadriceps',
      );

      final w = await store.start(DateTime(2026, 6, 12), TimeSlot.tarde, gymId);
      final weA = await store.addExercise(w, a.id);
      await store.setExerciseNote(weA, 'Nota origen');
      await store.addSet(weA, 12, const EnteredWeight(80, WeightUnit.kg));
      await store.addSet(weA, 10, const EnteredWeight(90, WeightUnit.kg));

      final weB = await store.addExercise(w, b.id);
      await store.setExerciseNote(weB, 'Nota destino');
      await store.addSet(weB, 15, const EnteredWeight(60, WeightUnit.kg));

      final weC = await store.addExercise(w, c.id);
      await store.addSet(weC, 12, const EnteredWeight(40, WeightUnit.kg));

      final mergedId = await store.changeExercise(
        workoutId: w,
        workoutExerciseId: weA,
        newExerciseId: b.id,
        keepValues: true,
      );
      expect(mergedId, weB);

      final items = await store.items(w);
      expect(items.map((i) => i.exercise.id), [b.id, c.id]);
      expect(items.map((i) => i.entry.position), [0, 1]);
      expect(items.first.entry.notes, 'Nota destino\nNota origen');
      expect(items.first.sets.map((s) => [s.idx, s.reps, s.weightKg]), [
        [0, 15, 60.0],
        [1, 12, 80.0],
        [2, 10, 90.0],
      ]);
    });

    test('interruptor apagado (keepValues=false) vacía solo las series transferidas', () async {
      final a = await addEx(
        'Prensa',
        kind: ExerciseKind.machine,
        primaryMuscles: 'quadriceps',
      );
      final b = await addEx(
        'Hack',
        kind: ExerciseKind.machine,
        primaryMuscles: 'quadriceps',
      );
      final c = await addEx(
        'Smith',
        kind: ExerciseKind.machine,
        primaryMuscles: 'quadriceps',
      );

      // 1) Reasignación en el lugar con keepValues=false.
      final w1 = await store.start(
        DateTime(2026, 6, 13),
        TimeSlot.tarde,
        gymId,
      );
      final we1 = await store.addExercise(w1, a.id);
      await store.addSet(we1, 12, const EnteredWeight(80, WeightUnit.kg));
      await store.addSet(we1, 10, const EnteredWeight(90, WeightUnit.kg));

      await store.changeExercise(
        workoutId: w1,
        workoutExerciseId: we1,
        newExerciseId: b.id,
        keepValues: false,
      );
      final sets1 = (await store.items(w1)).single.sets;
      expect(sets1, hasLength(2));
      for (final s in sets1) {
        expect(s.reps, 0);
        expect(s.weightKg, isNull);
        expect(s.enteredWeight, isNull);
        expect(s.enteredUnit, isNull);
      }
      expect(summarizeSets(sets1, WeightUnit.kg), '2 series · por capturar');

      // 2) Fusión con keepValues=false: las series que ya estaban en destino se conservan.
      final weC = await store.addExercise(w1, c.id);
      await store.addSet(weC, 8, const EnteredWeight(70, WeightUnit.kg));
      await store.changeExercise(
        workoutId: w1,
        workoutExerciseId: we1,
        newExerciseId: c.id,
        keepValues: false,
      );
      final mergedSets = (await store.items(w1)).single.sets;
      expect(mergedSets.map((s) => [s.idx, s.reps, s.weightKg]), [
        [0, 8, 70.0],
        [1, 0, null],
        [2, 0, null],
      ]);
    });
  });

  group('Flujo de widgets: cambiar ejercicio', () {
    Future<void> pumpToSession(
      WidgetTester tester, {
      required ExercisePicker pickExercise,
    }) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        WorkoutScope(
          store: store,
          pickExercise: pickExercise,
          child: MaterialApp.router(
            theme: buildTheme(),
            routerConfig: buildRouter(),
          ),
        ),
      );
      await _settle(tester);
      await tester.tap(find.text('Continuar'));
      await _settle(tester);
    }

    testWidgets('menú -> elegir equivalente -> confirmar conservando series', (
      tester,
    ) async {
      final prensa = await addEx(
        'Prensa de piernas',
        kind: ExerciseKind.machine,
        primaryMuscles: 'quadriceps',
        equipment: 'machine',
      );
      await addEx(
        'Prensa horizontal',
        kind: ExerciseKind.machine,
        primaryMuscles: 'quadriceps',
        equipment: 'machine',
      );
      await addEx(
        'Press de banca',
        kind: ExerciseKind.freeWeight,
        primaryMuscles: 'chest',
        equipment: 'barbell',
      );

      final w = await store.start(DateTime.now(), TimeSlot.tarde, gymId);
      final we = await store.addExercise(w, prensa.id);
      await store.addSet(we, 12, const EnteredWeight(80, WeightUnit.kg));
      await store.addSet(we, 10, const EnteredWeight(90, WeightUnit.kg));

      await pumpToSession(tester, pickExercise: (_) async => null);
      expect(find.text('Prensa de piernas'), findsOneWidget);

      // Abrir menú del ejercicio (pantalla 26).
      await tester.tap(find.byIcon(Icons.more_vert));
      await _settle(tester);
      expect(find.text('Cambiar ejercicio'), findsOneWidget);
      expect(find.text('Conserva tus 2 series'), findsOneWidget);
      expect(find.text('Agregar nota'), findsOneWidget);
      expect(find.text('Quitar ejercicio y sus series'), findsOneWidget);

      // Elegir equivalente (pantalla 27).
      await tester.tap(find.text('Cambiar ejercicio'));
      await _settle(tester);
      expect(find.text('Prensa horizontal'), findsOneWidget);
      expect(find.text('Equivalente'), findsOneWidget);
      expect(find.text('Press de banca'), findsNothing);
      expect(find.text('Buscar en todo el catálogo'), findsOneWidget);

      // Confirmar cambio (pantalla 28).
      await tester.tap(find.text('Prensa horizontal'));
      await _settle(tester);
      expect(find.text('Confirmar cambio'), findsOneWidget);
      expect(find.text('Serie 1'), findsOneWidget);
      expect(find.text('80 kg × 12'), findsOneWidget);
      expect(find.text('Serie 2'), findsOneWidget);
      expect(find.text('90 kg × 10'), findsOneWidget);
      expect(find.text('Conservar peso y repeticiones'), findsOneWidget);

      await tester.tap(find.text('Cambiar y conservar series'));
      await _settle(tester);

      // De vuelta en sesión: aparece Prensa horizontal con las 2 series.
      expect(find.text('Prensa horizontal'), findsOneWidget);
      expect(find.text('12 · 10 reps · 80 / 90 kg'), findsOneWidget);
    });

    testWidgets(
      'no equivalente muestra aviso de cambio de músculo y permite apagar interruptor',
      (tester) async {
        final prensa = await addEx(
          'Prensa de piernas',
          kind: ExerciseKind.machine,
          primaryMuscles: 'quadriceps',
          equipment: 'machine',
        );
        final banca = await addEx(
          'Press de banca',
          kind: ExerciseKind.freeWeight,
          primaryMuscles: 'chest',
          equipment: 'barbell',
        );

        final w = await store.start(DateTime.now(), TimeSlot.tarde, gymId);
        final we = await store.addExercise(w, prensa.id);
        await store.addSet(we, 12, const EnteredWeight(80, WeightUnit.kg));
        await store.addSet(we, 10, const EnteredWeight(90, WeightUnit.kg));

        await pumpToSession(tester, pickExercise: (_) async => banca);

        await tester.tap(find.byIcon(Icons.more_vert));
        await _settle(tester);
        await tester.tap(find.text('Cambiar ejercicio'));
        await _settle(tester);

        await tester.tap(find.text('Buscar en todo el catálogo'));
        await _settle(tester);

        // Aviso de que cambia el músculo primario.
        expect(
          find.textContaining('cambia el músculo primario'),
          findsOneWidget,
        );

        // Apagar el interruptor "Conservar peso y repeticiones".
        await tester.tap(find.byType(Switch));
        await _settle(tester);
        expect(find.text('Por capturar'), findsNWidgets(2));

        await tester.tap(find.text('Cambiar y conservar series'));
        await _settle(tester);

        expect(find.text('Press de banca'), findsOneWidget);
        expect(find.text('2 series · por capturar'), findsOneWidget);

        final items = await store.items(w);
        expect(items.single.exercise.id, banca.id);
        expect(items.single.sets.map((s) => s.reps), [0, 0]);
        expect(items.single.sets.map((s) => s.weightKg), [null, null]);
      },
    );

    testWidgets('agregar nota desde el menú la guarda y la muestra', (
      tester,
    ) async {
      final prensa = await addEx(
        'Prensa de piernas',
        kind: ExerciseKind.machine,
        primaryMuscles: 'quadriceps',
      );
      final w = await store.start(DateTime.now(), TimeSlot.tarde, gymId);
      await store.addExercise(w, prensa.id);

      await pumpToSession(tester, pickExercise: (_) async => null);

      await tester.tap(find.byIcon(Icons.more_vert));
      await _settle(tester);
      await tester.tap(find.text('Agregar nota'));
      await _settle(tester);

      await tester.enterText(find.byType(TextField), 'Asiento en posición 4');
      await tester.tap(find.text('Guardar'));
      await _settle(tester);

      expect(find.text('Asiento en posición 4'), findsOneWidget);
      final items = await store.items(w);
      expect(items.single.entry.notes, 'Asiento en posición 4');
    });
  });
}
