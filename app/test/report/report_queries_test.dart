import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymlog/data/database.dart';
import 'package:gymlog/data/repositories.dart';
import 'package:gymlog/features/report/progress_queries.dart';
import 'package:gymlog/features/report/report_queries.dart';
import 'package:gymlog/features/settings/app_prefs.dart';
import 'package:gymlog/features/share/db_share_data_source.dart';
import 'package:gymlog/features/share/share_data.dart';
import 'package:gymlog/units.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'synthetic_data.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<int> addEx(String name, String muscles) => ExerciseRepository(db).add(
    ExercisesCompanion.insert(
      name: name,
      kind: ExerciseKind.machine,
      source: ExerciseSource.catalog,
      primaryMuscles: Value(muscles),
    ),
  );

  Future<void> workout(
    int gym,
    int ex,
    DateTime date,
    List<int> repsPerSet, {
    double? kg,
  }) async {
    final w = WorkoutRepository(db);
    final id = await w.add(date, TimeSlot.manana, gym);
    final we = await w.addExercise(id, ex, 0);
    for (var i = 0; i < repsPerSet.length; i++) {
      await SetRepository(db).add(
        we,
        i,
        repsPerSet[i],
        kg == null ? null : EnteredWeight(kg, WeightUnit.kg),
      );
    }
  }

  test('mes sin datos: todo en cero', () async {
    final d = await loadReport(db, DateTime(2026, 3), DateTime(2026, 12, 13));
    expect([d.workouts, d.totalSets, d.streak], [0, 0, 0]);
    expect(d.muscles, isEmpty);
  });

  test(
    'varios entrenos el mismo día suman series y cuentan un solo entreno',
    () async {
      final gym = await GymRepository(db).add('G', WeightUnit.kg);
      final pierna = await addEx('Prensa', 'Pierna');
      final pecho = await addEx('Press', 'Pecho');
      await workout(gym, pierna, DateTime(2026, 12, 12, 7), [10, 10, 10]);
      await workout(gym, pecho, DateTime(2026, 12, 12, 19), [8]);
      await workout(gym, pierna, DateTime(2026, 12, 13, 8), [10]);
      await workout(gym, pierna, DateTime(2026, 11, 30, 23, 30), [
        5,
        5,
      ]); // mes anterior

      final d = await loadReport(
        db,
        DateTime(2026, 12),
        DateTime(2026, 12, 13),
      );
      expect(d.setsByDay, {
        DateTime(2026, 12, 12): 4,
        DateTime(2026, 12, 13): 1,
      });
      expect([d.workouts, d.totalSets], [2, 5]);
      expect(d.streak, 2); // 12 y 13 (30 nov no es consecutivo con el 12)
      expect(
        {for (final m in d.muscles) m.name: m.percent},
        {'Pierna': 80, 'Pecho': 20},
      );

      final nov = await loadReport(
        db,
        DateTime(2026, 11),
        DateTime(2026, 12, 13),
      );
      expect(nov.setsByDay, {DateTime(2026, 11, 30): 2});
    },
  );

  test('racha cruza el cambio de año', () async {
    final gym = await GymRepository(db).add('G', WeightUnit.kg);
    final ex = await addEx('Prensa', 'Pierna');
    for (final d in [DateTime(2025, 12, 31), DateTime(2026, 1, 1)]) {
      await workout(gym, ex, d.add(const Duration(hours: 9)), [10]);
    }
    final d = await loadReport(db, DateTime(2026, 1), DateTime(2026, 1, 1));
    expect(d.streak, 2);
    expect(d.setsByDay.keys, [DateTime(2026, 1, 1)]);
  });

  test(
    'progreso: peso máximo y volumen por día; solo ejercicios registrados',
    () async {
      final gym = await GymRepository(db).add('G', WeightUnit.lb);
      final ex = await addEx('Prensa', 'Pierna');
      await addEx('Sin registros', 'Core');
      await workout(gym, ex, DateTime(2026, 12, 1, 8), [10, 10], kg: 100);
      await workout(gym, ex, DateTime(2026, 12, 8, 8), [5], kg: 120);
      expect((await loggedExercises(db)).map((e) => e.name), ['Prensa']);
      final pts = await progressOf(db, ex);
      expect(pts.map((p) => p.maxKg), [100, 120]);
      expect(pts.map((p) => p.volumeKg), [2000, 600]);
      expect(pts.first.day, DateTime(2026, 12, 1));
    },
  );

  test(
    '90 días sintéticos: los números cuadran con una consulta manual',
    () async {
      final today = DateTime(2026, 12, 13);
      final expected = await seedSynthetic(db, today);
      final month = DateTime(2026, 12);
      final d = await loadReport(db, month, today);

      // Consulta manual: una fila por serie, agrupando en Dart.
      final rows = await db
          .customSelect(
            'SELECT w.date AS dt, e.primary_muscles AS m FROM set_entry s '
            'JOIN workout_exercise we ON we.id = s.workout_exercise_id '
            'JOIN workout w ON w.id = we.workout_id JOIN exercise e ON e.id = we.exercise_id',
          )
          .get();
      final byDay = <DateTime, int>{};
      final byGroup = <String, int>{};
      for (final r in rows) {
        final dt = DateTime.fromMillisecondsSinceEpoch(
          r.read<int>('dt') * 1000,
        );
        if (dt.year != 2026 || dt.month != 12) continue;
        final k = DateTime(dt.year, dt.month, dt.day);
        byDay[k] = (byDay[k] ?? 0) + 1;
        byGroup[r.read<String>('m')] = (byGroup[r.read<String>('m')] ?? 0) + 1;
      }
      expect(d.setsByDay, byDay);
      expect({
        for (final e in expected.entries)
          if (e.key.month == 12) e.key: e.value,
      }, byDay);
      final total = byGroup.values.fold(0, (a, b) => a + b);
      expect({for (final m in d.muscles) m.name: m.sets}, byGroup);
      expect(
        d.muscles.map((m) => m.percent).first,
        (byGroup.values.reduce((a, b) => a > b ? a : b) * 100 / total).round(),
      );
      expect(d.totalSets, total);
    },
  );

  test('rendimiento: reporte con 90 días abre en menos de 300 ms', () async {
    final today = DateTime(2026, 12, 13);
    await seedSynthetic(db, today);
    final sw = Stopwatch()..start();
    await loadReport(db, DateTime(2026, 12), today);
    sw.stop();
    // ignore: avoid_print
    print('loadReport 90 días: ${sw.elapsedMilliseconds} ms');
    expect(sw.elapsedMilliseconds, lessThan(300));
  });

  test(
    'entrenos cuentan días con solo cardio y no duplican días con series y cardio',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await AppPrefs.load();
      final gym = await GymRepository(db).add('G', WeightUnit.kg);
      final ex = await addEx('Prensa', 'Pierna');
      final act = ActivityLogRepository(db);

      // Día 11: solo cardio.
      await act.add(
        day: DateTime(2026, 12, 11),
        activityId: 'run',
        durationSec: 1800,
        distanceM: 5000,
        createdAt: DateTime(2026, 12, 11, 7),
      );
      // Día 12: series Y cardio (debe contar como 1 solo entreno).
      await workout(gym, ex, DateTime(2026, 12, 12, 8), [10, 10]);
      await act.add(
        day: DateTime(2026, 12, 12),
        activityId: 'swim',
        durationSec: 2700,
        distanceM: 1500,
        laps: 30,
        createdAt: DateTime(2026, 12, 12, 19),
      );
      // Día 13: solo cardio (mantiene racha de 3 días: 11, 12, 13).
      await act.add(
        day: DateTime(2026, 12, 13),
        activityId: 'walk',
        durationSec: 1200,
        distanceM: 2000,
        steps: 2600,
        createdAt: DateTime(2026, 12, 13, 9),
      );

      final today = DateTime(2026, 12, 13);
      final report = await loadReport(db, DateTime(2026, 12), today);
      expect(report.workouts, 3);
      expect(report.totalSets, 2);
      expect(report.streak, 3);
      expect(report.activityDays, {
        DateTime(2026, 12, 11),
        DateTime(2026, 12, 12),
        DateTime(2026, 12, 13),
      });
      expect(report.activities, hasLength(3));

      final share = await DbShareDataSource(
        db,
        prefs,
        now: () => today,
      ).load(SharePeriod.mes);
      expect(share.entrenos, 3);
      expect(share.rachaDias, 3);
      expect(share.seriesTotales, 2);
      expect(share.vacio, isFalse);
      // Niveles del 1 al 13 de diciembre: días 11, 12 y 13 deben ser > 0.
      expect(share.niveles[10], 1); // 11 dic (solo cardio)
      expect(share.niveles[11], 1); // 12 dic (2 series + cardio)
      expect(share.niveles[12], 1); // 13 dic (solo cardio)
    },
  );
}
