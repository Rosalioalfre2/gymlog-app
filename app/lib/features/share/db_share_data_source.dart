import 'package:drift/drift.dart';

import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../l10n/l10n.dart';
import '../report/report_logic.dart';
import '../settings/app_prefs.dart';
import 'share_data.dart';

/// Datos reales para la tarjeta compartible. Una sola pasada de consultas
/// agrupadas por periodo; reutiliza la lógica pura del reporte.
class DbShareDataSource implements ShareDataSource {
  DbShareDataSource(this.db, this.prefs, {DateTime Function()? now})
    : _now = now ?? DateTime.now;
  final AppDatabase db;
  final AppPrefs prefs;
  final DateTime Function() _now;

  static const _day = "strftime('%Y-%m-%d', w.date, 'unixepoch', 'localtime')";
  static const _activityDay =
      "strftime('%Y-%m-%d', day, 'unixepoch', 'localtime')";
  static const _joins =
      'FROM workout w '
      'JOIN workout_exercise we ON we.workout_id = w.id '
      'JOIN set_entry s ON s.workout_exercise_id = we.id ';

  @override
  Future<ShareData> load(SharePeriod period) async {
    final today = dateOnly(_now());
    final start = switch (period) {
      SharePeriod.semana => DateTime(today.year, today.month, today.day - 6),
      SharePeriod.mes => DateTime(today.year, today.month),
      SharePeriod.noventaDias => DateTime(
        today.year,
        today.month,
        today.day - 89,
      ),
    };
    final end = DateTime(today.year, today.month, today.day + 1);
    final range = [
      Variable<int>(start.millisecondsSinceEpoch ~/ 1000),
      Variable<int>(end.millisecondsSinceEpoch ~/ 1000),
    ];
    const where = 'WHERE w.date >= ? AND w.date < ? ';
    final reads = <ResultSetImplementation>{
      db.workouts,
      db.workoutExercises,
      db.setEntries,
      db.exercises,
      db.activityLogs,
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
    final activityDaysPeriod = await db
        .customSelect(
          'SELECT DISTINCT $_activityDay AS d FROM activity_logs '
          'WHERE day >= ? AND day < ?',
          variables: range,
          readsFrom: {db.activityLogs},
        )
        .get();
    final allActivityDays = await db
        .customSelect(
          'SELECT DISTINCT $_activityDay AS d FROM activity_logs',
          readsFrom: {db.activityLogs},
        )
        .get();
    final groups = await db
        .customSelect(
          'SELECT e.primary_muscles AS m, COUNT(s.id) AS n $_joins'
          'JOIN exercise e ON e.id = we.exercise_id $where '
          'GROUP BY e.primary_muscles',
          variables: range,
          readsFrom: reads,
        )
        .get();
    final records = await db
        .customSelect(
          'SELECT e.name AS name, MAX(s.weight_kg) AS kg $_joins'
          'JOIN exercise e ON e.id = we.exercise_id $where '
          'AND s.weight_kg IS NOT NULL GROUP BY e.id ORDER BY kg DESC LIMIT 3',
          variables: range,
          readsFrom: reads,
        )
        .get();

    final setsByDay = <DateTime, int>{
      for (final x in perDay)
        DateTime.parse(x.read<String>('d')): x.read<int>('n'),
    };
    final cardioDays = <DateTime>{
      for (final x in activityDaysPeriod) DateTime.parse(x.read<String>('d')),
    };
    final byGroup = <String, int>{};
    for (final g in groups) {
      final k = muscleGroupOf(g.read<String>('m'));
      byGroup[k] = (byGroup[k] ?? 0) + g.read<int>('n');
    }
    final niveles = <int>[];
    for (
      var d = start;
      !d.isAfter(today);
      d = DateTime(d.year, d.month, d.day + 1)
    ) {
      final sets = setsByDay[d] ?? 0;
      niveles.add(
        sets > 0 ? heatLevel(sets) : (cardioDays.contains(d) ? 1 : 0),
      );
    }

    final profile = await ProfileRepository(db).get();
    final gymId = prefs.activeGymId;
    final gym = gymId == null ? null : await GymRepository(db).byId(gymId);

    return ShareData(
      entrenos: {...setsByDay.keys, ...cardioDays}.length,
      rachaDias: currentStreak({
        for (final x in allDays) DateTime.parse(x.read<String>('d')),
        for (final x in allActivityDays) DateTime.parse(x.read<String>('d')),
      }, today),
      seriesTotales: setsByDay.values.fold(0, (a, b) => a + b),
      niveles: niveles,
      records: [
        for (final r in records)
          ShareRecord(r.read<String>('name'), r.read<double>('kg')),
      ],
      musculos: [
        for (final m in muscleShares(byGroup)) ShareMuscle(m.name, m.percent),
      ],
      etiquetaPeriodo: switch (period) {
        SharePeriod.mes => monthTitle(today, lang: prefs.language),
        SharePeriod.semana => l10nFor(prefs.language).periodThisWeek,
        SharePeriod.noventaDias => l10nFor(prefs.language).periodLast90Days,
      },
      nombre: profile?.name ?? '',
      fotoPath: profile?.photoPath,
      gimnasio: gym?.name,
      unidad: prefs.preferredUnit,
    );
  }
}
