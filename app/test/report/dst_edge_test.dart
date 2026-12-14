import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymlog/data/database.dart';
import 'package:gymlog/data/repositories.dart';
import 'package:gymlog/features/report/report_queries.dart';
import 'package:gymlog/features/settings/app_prefs.dart';
import 'package:gymlog/features/share/db_share_data_source.dart';
import 'package:gymlog/features/share/share_data.dart';
import 'package:gymlog/features/workout/sets.dart';
import 'package:gymlog/units.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Estas pruebas valen en cualquier zona; los cambios de horario solo se
// ejercitan con TZ de DST, p. ej. `TZ=America/New_York flutter test`.
void main() {
  late AppDatabase db;
  late int gym, ex;
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    gym = await GymRepository(db).add('G', WeightUnit.kg);
    ex = await ExerciseRepository(db).add(
      ExercisesCompanion.insert(
        name: 'Prensa',
        kind: ExerciseKind.machine,
        source: ExerciseSource.catalog,
        primaryMuscles: const Value('Pierna'),
      ),
    );
  });
  tearDown(() => db.close());

  Future<void> workout(DateTime date, int sets) async {
    final w = WorkoutRepository(db);
    final we = await w.addExercise(
      await w.add(date, TimeSlot.tarde, gym),
      ex,
      0,
    );
    for (var i = 0; i < sets; i++) {
      await SetRepository(db).add(we, i, 10);
    }
  }

  test('daysBetween no se desplaza con cambios de horario', () {
    for (final (a, b, n) in [
      (DateTime(2026, 3, 7), DateTime(2026, 3, 9), 2), // EE. UU. adelanta
      (DateTime(2026, 3, 28), DateTime(2026, 3, 30), 2), // Europa adelanta
      (DateTime(2026, 10, 31), DateTime(2026, 11, 2), 2), // atrasa
      (DateTime(2026, 1, 1), DateTime(2026, 12, 31), 364),
    ]) {
      expect(daysBetween(a, b), n);
    }
    // Con la hora del día distinta también cuenta días de calendario.
    expect(
      daysBetween(DateTime(2026, 3, 8, 23, 59), DateTime(2026, 3, 9, 0, 1)),
      1,
    );
    expect(relativeDay(DateTime(2026, 3, 8), DateTime(2026, 3, 9, 10)), 'Ayer');
  });

  test(
    'reporte: límites de mes y dos entrenos el mismo día (cambio de horario)',
    () async {
      await workout(DateTime(2026, 3, 31, 23, 59, 59), 2);
      await workout(DateTime(2026, 4, 1), 3);
      await workout(DateTime(2026, 3, 8, 0, 30), 4); // día de cambio en EE. UU.
      await workout(DateTime(2026, 3, 8, 23, 30), 5);
      await workout(DateTime(2026, 11, 1, 0, 30), 1); // día de cambio (atrasa)
      await workout(DateTime(2026, 11, 1, 23, 30), 1);

      final mar = await loadReport(db, DateTime(2026, 3), DateTime(2026, 4, 2));
      expect(mar.setsByDay, {
        DateTime(2026, 3, 8): 9,
        DateTime(2026, 3, 31): 2,
      });
      final abr = await loadReport(db, DateTime(2026, 4), DateTime(2026, 4, 2));
      expect(abr.setsByDay, {DateTime(2026, 4, 1): 3});
      final nov = await loadReport(
        db,
        DateTime(2026, 11),
        DateTime(2026, 11, 2),
      );
      expect(nov.setsByDay, {DateTime(2026, 11, 1): 2});
      expect(mar.workouts, 2); // días distintos, no entrenos sueltos
    },
  );

  test('compartir: ventanas de 7 y 90 días sin off-by-one', () async {
    SharedPreferences.setMockInitialValues({});
    final src = DbShareDataSource(
      db,
      await AppPrefs.load(),
      now: () => DateTime(2026, 3, 10, 12),
    );
    await workout(DateTime(2026, 3, 3, 23, 59, 59), 1); // fuera de la semana
    await workout(DateTime(2026, 3, 4), 2); // primer día de la semana
    await workout(DateTime(2026, 3, 10, 23, 59), 4); // hoy, fin del día
    await workout(DateTime(2026, 3, 11), 8); // mañana: fuera
    await workout(DateTime(2025, 12, 10, 23, 59), 16); // 90 días: fuera
    await workout(DateTime(2025, 12, 11), 32); // 90 días: primer día

    final sem = await src.load(SharePeriod.semana);
    expect([sem.entrenos, sem.seriesTotales, sem.niveles.length], [2, 6, 7]);
    final n90 = await src.load(SharePeriod.noventaDias);
    expect([n90.entrenos, n90.niveles.length], [4, 90]);
    expect(n90.seriesTotales, 1 + 2 + 4 + 32);
    final mes = await src.load(SharePeriod.mes);
    expect([mes.entrenos, mes.seriesTotales, mes.niveles.length], [3, 7, 10]);
  });
}
