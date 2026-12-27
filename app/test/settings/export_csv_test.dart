import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymlog/data/database.dart';
import 'package:gymlog/data/repositories.dart';
import 'package:gymlog/features/settings/export_csv.dart';
import 'package:gymlog/units.dart';

void main() {
  test('csvCell escapa comas, comillas y fórmulas', () {
    expect(csvCell('a,b'), '"a,b"');
    expect(csvCell('di "hola"'), '"di ""hola"""');
    expect(csvCell('=SUM(A1)'), "'=SUM(A1)");
    expect(csvCell('-5'), '-5');
    expect(csvCell(null), '');
  });

  test('buildWorkoutCsv: una fila por serie, series sin peso vacías', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final gym = await GymRepository(db).add('Smart, Fit', WeightUnit.lb);
    final ex = await ExerciseRepository(db).add(
      ExercisesCompanion.insert(
        name: 'Bench press',
        kind: ExerciseKind.freeWeight,
        source: ExerciseSource.catalog,
      ),
    );
    final w = WorkoutRepository(db);
    final id = await w.add(DateTime(2026, 1, 5), TimeSlot.tarde, gym);
    final we = await w.addExercise(id, ex, 0);
    final sets = SetRepository(db);
    await sets.add(we, 0, 10, const EnteredWeight(135, WeightUnit.lb));
    await sets.add(we, 1, 8);

    final lines = (await buildWorkoutCsv(db)).trimRight().split('\r\n');
    expect(lines.length, 3);
    expect(lines[1], startsWith('2026-01-05,"Smart, Fit",Bench press,1,10,'));
    expect(lines[1], endsWith(',135.0,lb'));
    expect(lines[2], '2026-01-05,"Smart, Fit",Bench press,2,8,,,');
  });
}
