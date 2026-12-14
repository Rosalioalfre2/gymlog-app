import 'package:drift/drift.dart';

import '../../data/database.dart';

class ProgressPoint {
  const ProgressPoint(this.day, this.maxKg, this.volumeKg);
  final DateTime day;

  /// Null si ese día no hubo series con peso.
  final double? maxKg;
  final double volumeKg;
}

const _joins =
    'FROM workout w '
    'JOIN workout_exercise we ON we.workout_id = w.id '
    'JOIN set_entry s ON s.workout_exercise_id = we.id ';

/// Ejercicios con al menos una serie registrada, por nombre.
Future<List<({int id, String name})>> loggedExercises(AppDatabase db) async {
  final rows = await db
      .customSelect(
        'SELECT e.id AS id, e.name AS name FROM exercise e WHERE EXISTS ('
        'SELECT 1 FROM workout_exercise we JOIN set_entry s ON s.workout_exercise_id = we.id '
        'WHERE we.exercise_id = e.id) ORDER BY e.name COLLATE NOCASE',
        readsFrom: <ResultSetImplementation>{
          db.exercises,
          db.workoutExercises,
          db.setEntries,
        },
      )
      .get();
  return [
    for (final r in rows) (id: r.read<int>('id'), name: r.read<String>('name')),
  ];
}

/// Un punto por día de entreno: peso máximo y volumen (Σ reps × peso), en kg.
Future<List<ProgressPoint>> progressOf(AppDatabase db, int exerciseId) async {
  final rows = await db
      .customSelect(
        "SELECT strftime('%Y-%m-%d', w.date, 'unixepoch', 'localtime') AS d, "
        'MAX(s.weight_kg) AS mx, SUM(s.reps * COALESCE(s.weight_kg, 0)) AS vol '
        '$_joins WHERE we.exercise_id = ? GROUP BY d ORDER BY d',
        variables: [Variable.withInt(exerciseId)],
        readsFrom: <ResultSetImplementation>{
          db.workouts,
          db.workoutExercises,
          db.setEntries,
        },
      )
      .get();
  return [
    for (final r in rows)
      ProgressPoint(
        DateTime.parse(r.read<String>('d')),
        r.readNullable<double>('mx'),
        r.read<double>('vol'),
      ),
  ];
}
