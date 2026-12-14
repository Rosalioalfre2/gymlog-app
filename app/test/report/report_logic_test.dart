import 'package:flutter_test/flutter_test.dart';
import 'package:gymlog/features/report/report_logic.dart';

void main() {
  test('heatLevel: límites 0, 1–9, 10–19, 20+', () {
    expect([0, 1, 9, 10, 19, 20, 60].map(heatLevel), [0, 1, 1, 2, 2, 3, 3]);
  });

  test('shiftMonth cruza años y monthRange es [inicio, fin)', () {
    expect(shiftMonth(DateTime(2026, 1), -1), DateTime(2025, 12));
    expect(shiftMonth(DateTime(2025, 12), 1), DateTime(2026, 1));
    final r = monthRange(DateTime(2025, 12, 15));
    expect(r.start, DateTime(2025, 12));
    expect(r.end, DateTime(2026, 1));
    expect(daysInMonth(DateTime(2024, 2)), 29);
    expect(daysInMonth(DateTime(2026, 2)), 28);
  });

  test('canGoNext: no permite meses futuros', () {
    final today = DateTime(2026, 12, 13);
    expect(canGoNext(DateTime(2026, 11), today), isTrue);
    expect(canGoNext(DateTime(2026, 12), today), isFalse);
    expect(canGoNext(DateTime(2025, 12), today), isTrue);
  });

  test('semana empieza en lunes', () {
    expect(leadingBlanks(DateTime(2026, 12)), 1); // 1 dic 2026 = martes
    expect(leadingBlanks(DateTime(2026, 6)), 0); // 1 jun 2026 = lunes
    expect(leadingBlanks(DateTime(2026, 2)), 6); // 1 feb 2026 = domingo
  });

  group('currentStreak', () {
    final today = DateTime(2026, 12, 13);
    test('hoy sin entreno no rompe la racha', () {
      expect(
        currentStreak({DateTime(2026, 12, 12), DateTime(2026, 12, 11)}, today),
        2,
      );
    });
    test('hoy cuenta y un hueco la corta', () {
      expect(
        currentStreak({
          DateTime(2026, 12, 13),
          DateTime(2026, 12, 12),
          DateTime(2026, 12, 10),
        }, today),
        2,
      );
    });
    test('a las 00:01 sin entreno aún hoy, la racha de ayer sigue viva', () {
      final days = {
        DateTime(2026, 12, 13),
        DateTime(2026, 12, 12),
        DateTime(2026, 12, 11),
      };
      expect(currentStreak(days, DateTime(2026, 12, 14, 0, 1)), 3);
      expect(currentStreak(days, DateTime(2026, 12, 15, 0, 1)), 0);
    });
    test('sin entreno hoy ni ayer = 0; sin datos = 0', () {
      expect(currentStreak({DateTime(2026, 12, 10)}, today), 0);
      expect(currentStreak({}, today), 0);
    });
    test('cruza mes y año; varias horas el mismo día cuentan una vez', () {
      expect(
        currentStreak({
          DateTime(2026, 1, 1, 8),
          DateTime(2026, 1, 1, 20),
          DateTime(2025, 12, 31),
          DateTime(2025, 12, 30),
        }, DateTime(2026, 1, 1, 23)),
        3,
      );
    });
  });

  test('muscleShares: porcentajes ordenados; vacío sin series', () {
    final s = muscleShares({
      'Brazo': 15,
      'Pierna': 40,
      'Pecho': 25,
      'Espalda': 20,
    });
    expect(s.map((e) => '${e.name}:${e.percent}'), [
      'Pierna:40',
      'Pecho:25',
      'Espalda:20',
      'Brazo:15',
    ]);
    expect(muscleShares({}), isEmpty);
    expect(muscleShares({'Core': 0}), isEmpty);
  });

  test('muscleGroupOf toma el primer grupo', () {
    expect(muscleGroupOf('Pierna,Core'), 'Pierna');
    expect(muscleGroupOf(''), 'Otros');
  });

  test(
    'muscleGroupOf agrupa músculos del catálogo y respeta grupos propios',
    () {
      expect(muscleGroupOf('quadriceps,glutes'), 'Pierna');
      expect(muscleGroupOf('lower back'), 'Espalda');
      expect(muscleGroupOf('Pecho'), 'Pecho');
      expect(muscleGroupOf(''), 'Otros');
      expect(muscleGroupOf('algo raro'), 'Otros');
    },
  );
}
