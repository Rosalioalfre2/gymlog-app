import 'package:drift/drift.dart';

import '../../data/database.dart';
import 'report_logic.dart';

class ReportData {
  const ReportData({
    required this.setsByDay,
    required this.streak,
    required this.muscles,
  });

  /// Series por día del mes (solo días con al menos una serie).
  final Map<DateTime, int> setsByDay;
  final int streak;
  final List<MuscleShare> muscles;

  int get workouts => setsByDay.length;
  int get totalSets => setsByDay.values.fold(0, (a, b) => a + b);
}

// Día local del entreno. `date` lo guarda drift como segundos unix.
const _day = "strftime('%Y-%m-%d', w.date, 'unixepoch', 'localtime')";
// Cuenta todo entreno con series, incluso uno en curso (sin finished_at): no filtrar.
const _joins =
    'FROM workout w '
    'JOIN workout_exercise we ON we.workout_id = w.id '
    'JOIN set_entry s ON s.workout_exercise_id = we.id ';

DateTime _parse(String ymd) => DateTime.parse(ymd);

/// Todo con consultas agrupadas: el volumen de filas devuelto es
/// (días del mes) + (días con entreno) + (grupos), nunca una fila por serie.
Future<ReportData> loadReport(
  AppDatabase db,
  DateTime month,
  DateTime today,
) async {
  final r = monthRange(month);
  final range = [
    Variable<int>(r.start.millisecondsSinceEpoch ~/ 1000),
    Variable<int>(r.end.millisecondsSinceEpoch ~/ 1000),
  ];
  const where = 'WHERE w.date >= ? AND w.date < ? ';
  final reads = <ResultSetImplementation>{
    db.workouts,
    db.workoutExercises,
    db.setEntries,
    db.exercises,
  };

  final perDay = await db
      .customSelect(
        'SELECT $_day AS d, COUNT(s.id) AS n $_joins$where GROUP BY d',
        variables: range,
        readsFrom: reads,
      )
      .get();
  final allDays = await db
      .customSelect('SELECT DISTINCT $_day AS d $_joins', readsFrom: reads)
      .get();
  final groups = await db
      .customSelect(
        'SELECT e.primary_muscles AS m, COUNT(s.id) AS n $_joins'
        'JOIN exercise e ON e.id = we.exercise_id $where GROUP BY e.primary_muscles',
        variables: range,
        readsFrom: reads,
      )
      .get();

  final byGroup = <String, int>{};
  for (final g in groups) {
    final k = muscleGroupOf(g.read<String>('m'));
    byGroup[k] = (byGroup[k] ?? 0) + g.read<int>('n');
  }
  return ReportData(
    setsByDay: {
      for (final x in perDay) _parse(x.read<String>('d')): x.read<int>('n'),
    },
    streak: currentStreak({
      for (final x in allDays) _parse(x.read<String>('d')),
    }, today),
    muscles: muscleShares(byGroup),
  );
}
