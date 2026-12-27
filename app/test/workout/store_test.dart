import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymlog/data/database.dart';
import 'package:gymlog/features/workout/workout_store.dart';
import 'package:gymlog/units.dart';

Future<int> ex(AppDatabase db, String name, ExerciseKind k) => db
    .into(db.exercises)
    .insert(
      ExercisesCompanion.insert(
        name: name,
        kind: k,
        source: ExerciseSource.custom,
      ),
    );

void main() {
  // El test de persistencia abre una 2.ª base a propósito (archivo distinto).
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late WorkoutStore store;
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    store = WorkoutStore(db);
  });
  tearDown(() => db.close());

  test(
    '"Igual para todas" genera N filas y editar una no afecta las demás',
    () async {
      final gym = await store.gyms.add('A', WeightUnit.kg);
      final w = await store.start(DateTime(2026, 1, 5), TimeSlot.tarde, gym);
      final we = await store.addExercise(
        w,
        await ex(db, 'Press', ExerciseKind.machine),
      );
      await store.replaceSets(
        we,
        4,
        12,
        const EnteredWeight(90, WeightUnit.kg),
      );
      var rows = await store.sets.of(we);
      expect(rows, hasLength(4));
      expect(rows.map((r) => [r.idx, r.reps, r.weightKg]), [
        for (var i = 0; i < 4; i++) [i, 12, 90.0],
      ]);

      await store.updateSet(
        rows[1].id,
        10,
        const EnteredWeight(100, WeightUnit.kg),
      );
      rows = await store.sets.of(we);
      expect(rows.map((r) => r.reps), [12, 10, 12, 12]);
      expect(rows.map((r) => r.weightKg), [90, 100, 90, 90]);

      await store.deleteSet(we, rows[0].id);
      expect((await store.sets.of(we)).map((r) => r.idx), [0, 1, 2]);
    },
  );

  test('peso nulo en ejercicio sin peso', () async {
    final gym = await store.gyms.add('A', WeightUnit.lb);
    final w = await store.start(DateTime(2026, 1, 5), TimeSlot.tarde, gym);
    final we = await store.addExercise(
      w,
      await ex(db, 'Sentadilla', ExerciseKind.bodyweight),
    );
    await store.replaceSets(we, 3, 15, null);
    for (final r in await store.sets.of(we)) {
      expect([r.weightKg, r.enteredWeight, r.enteredUnit], [null, null, null]);
    }
  });

  test(
    'conversión kg/lb: el historial de otro gimnasio se convierte',
    () async {
      final kg = await store.gyms.add('Kg', WeightUnit.kg);
      final lb = await store.gyms.add('Lb', WeightUnit.lb);
      final press = await ex(db, 'Press', ExerciseKind.freeWeight);
      final w1 = await store.start(DateTime(2026, 1, 5), TimeSlot.tarde, kg);
      final we1 = await store.addExercise(w1, press);
      await store.replaceSets(
        we1,
        1,
        8,
        const EnteredWeight(60, WeightUnit.kg),
      );
      await store.finish(w1);

      final w2 = await store.start(DateTime(2026, 1, 8), TimeSlot.tarde, lb);
      final last = (await store.lastWeighted(press, w2))!;
      expect(last.weightKg, 60);
      expect(fromKg(last.weightKg!, WeightUnit.lb), closeTo(132.277, 1e-3));

      final we2 = await store.addExercise(w2, press);
      await store.replaceSets(
        we2,
        1,
        8,
        const EnteredWeight(135, WeightUnit.lb),
      );
      final s = (await store.sets.of(we2)).single;
      expect(s.weightKg, closeTo(135 * kgPerLb, 1e-9));
      expect(s.enteredUnit, WeightUnit.lb);
      expect(await store.lastWeighted(press, w1), isNotNull); // el de w2 en lb
    },
  );

  test('persiste al recrear la base y ofrece continuar la sesión', () async {
    final dir = Directory.systemTemp.createTempSync('gymlog');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/t.sqlite');
    var d = AppDatabase(NativeDatabase(file));
    var s = WorkoutStore(d);
    final gym = await s.gyms.add('A', WeightUnit.kg);
    final w = await s.start(DateTime(2026, 1, 5), TimeSlot.noche, gym);
    final we = await s.addExercise(w, await ex(d, 'Press', ExerciseKind.cable));
    final set = await s.addSet(we, 10, const EnteredWeight(40, WeightUnit.kg));
    await s.updateSet(set.id, 9, const EnteredWeight(42.5, WeightUnit.kg));
    await d.close(); // "cierra la app" sin terminar

    d = AppDatabase(NativeDatabase(file));
    s = WorkoutStore(d);
    expect((await s.unfinished())!.id, w);
    final r = (await s.sets.of(we)).single;
    expect([r.reps, r.weightKg], [9, 42.5]);
    await s.finish(w);
    expect(await s.unfinished(), isNull);
    await d.close();
  });

  test('terminar sin ejercicios descarta el entrenamiento', () async {
    final gym = await store.gyms.add('A', WeightUnit.kg);
    final w = await store.start(DateTime(2026, 1, 5), TimeSlot.tarde, gym);
    await store.finish(w);
    expect(await store.workout(w), isNull);
  });

  test('reordenar y quitar ejercicios renumera', () async {
    final gym = await store.gyms.add('A', WeightUnit.kg);
    final w = await store.start(DateTime(2026, 1, 5), TimeSlot.tarde, gym);
    final a = await store.addExercise(w, await ex(db, 'A', ExerciseKind.cable));
    final b = await store.addExercise(w, await ex(db, 'B', ExerciseKind.cable));
    final c = await store.addExercise(w, await ex(db, 'C', ExerciseKind.cable));
    await store.reorder([c, a, b]);
    expect((await store.items(w)).map((i) => i.exercise.name), ['C', 'A', 'B']);
    await store.removeExercise(w, a);
    final left = await store.items(w);
    expect(left.map((i) => i.entry.position), [0, 1]);
    expect(left.map((i) => i.exercise.name), ['C', 'B']);
  });

  test('isWeightRecord: solo si supera el máximo de otros entrenos', () async {
    final gym = await store.gyms.add('A', WeightUnit.kg);
    final press = await ex(db, 'Press', ExerciseKind.freeWeight);
    Future<int> session(DateTime d, double kg) async {
      final w = await store.start(d, TimeSlot.tarde, gym);
      final we = await store.addExercise(w, press);
      await store.replaceSets(we, 1, 5, EnteredWeight(kg, WeightUnit.kg));
      return w;
    }

    final w1 = await session(DateTime(2026, 1, 5), 60);
    expect(await store.isWeightRecord(press, w1), isFalse); // sin historial
    final w2 = await session(DateTime(2026, 1, 8), 60);
    expect(await store.isWeightRecord(press, w2), isFalse); // empate
    final w3 = await session(DateTime(2026, 1, 11), 65);
    expect(await store.isWeightRecord(press, w3), isTrue);
  });

  test('copyInto copia ejercicios y series con su unidad ingresada', () async {
    final gym = await store.gyms.add('A', WeightUnit.lb);
    final press = await ex(db, 'Press', ExerciseKind.freeWeight);
    final sq = await ex(db, 'Sentadilla', ExerciseKind.bodyweight);
    final w1 = await store.start(DateTime(2026, 1, 5), TimeSlot.tarde, gym);
    final a = await store.addExercise(w1, press);
    await store.replaceSets(a, 2, 8, const EnteredWeight(135, WeightUnit.lb));
    final b = await store.addExercise(w1, sq);
    await store.replaceSets(b, 1, 15, null);
    await store.finish(w1);

    final w2 = await store.start(DateTime(2026, 1, 8), TimeSlot.tarde, gym);
    await store.copyInto(w2, w1);
    final items = await store.items(w2);
    expect(items.map((i) => i.exercise.name), ['Press', 'Sentadilla']);
    expect(items[0].sets.length, 2);
    expect(items[0].sets.first.enteredWeight, 135);
    expect(items[0].sets.first.enteredUnit, WeightUnit.lb);
    expect(items[1].sets.single.weightKg, isNull);
  });
}
