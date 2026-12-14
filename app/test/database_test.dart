import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymlog/data/database.dart';
import 'package:gymlog/data/repositories.dart';
import 'package:gymlog/units.dart';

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
}
