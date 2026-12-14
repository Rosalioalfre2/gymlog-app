import 'package:flutter_test/flutter_test.dart';
import 'package:gymlog/dates.dart';
import 'package:gymlog/data/database.dart';
import 'package:gymlog/features/workout/sets.dart';
import 'package:gymlog/units.dart';

SetEntry s(int reps, double? kg, [double? entered, WeightUnit? u]) => SetEntry(
  id: 0,
  workoutExerciseId: 0,
  idx: 0,
  reps: reps,
  weightKg: kg,
  enteredWeight: entered ?? kg,
  enteredUnit: u ?? (kg == null ? null : WeightUnit.kg),
);

void main() {
  group('resumen de series', () {
    test('iguales', () {
      expect(
        summarizeSets([s(10, 40), s(10, 40), s(10, 40)], WeightUnit.kg),
        '3 × 10 · 40 kg',
      );
    });
    test('distintas', () {
      expect(
        summarizeSets([s(12, 12), s(10, 14), s(8, 14)], WeightUnit.kg),
        '12 · 10 · 8 reps · 12 / 14 / 14 kg',
      );
    });
    test('sin peso', () {
      expect(
        summarizeSets([for (var i = 0; i < 4; i++) s(15, null)], WeightUnit.kg),
        '4 × 15 · sin peso',
      );
    });
    test('vacío', () => expect(summarizeSets([], WeightUnit.kg), 'Sin series'));
    test('convierte a la unidad del gimnasio actual', () {
      final lb = s(10, 100 * kgPerLb, 100, WeightUnit.lb);
      expect(summarizeSets([lb], WeightUnit.lb), '1 × 10 · 100 lb');
      expect(summarizeSets([lb], WeightUnit.kg), '1 × 10 · 45.36 kg');
      final kg = s(10, 60);
      expect(summarizeSets([kg], WeightUnit.lb), '1 × 10 · 132.28 lb');
    });
  });

  group('validación', () {
    test('reps', () {
      expect(parseReps('10'), 10);
      expect(parseReps(' 999 '), 999);
      for (final bad in ['', '0', '-1', '1000', '2.5', 'a']) {
        expect(parseReps(bad), isNull, reason: bad);
      }
    });
    test('peso', () {
      expect(parseWeight('0', WeightUnit.kg), isNull); // peso > 0
      expect(parseWeight('1,25', WeightUnit.kg), 1.25);
      expect(parseWeight('42,5', WeightUnit.kg), 42.5);
      expect(parseWeight('2000', WeightUnit.kg), 2000);
      expect(parseWeight('2000.1', WeightUnit.kg), isNull);
      expect(parseWeight('4500', WeightUnit.lb), isNull); // > 2000 kg
      expect(parseWeight('4000', WeightUnit.lb), 4000);
      for (final bad in ['', '-1', 'x', 'NaN', 'Infinity']) {
        expect(parseWeight(bad, WeightUnit.kg), isNull, reason: bad);
      }
    });
  });

  test('franja por hora', () {
    expect([0, 5, 6, 11, 12, 17, 18, 23].map(slotForHour), [
      TimeSlot.madrugada,
      TimeSlot.madrugada,
      TimeSlot.manana,
      TimeSlot.manana,
      TimeSlot.tarde,
      TimeSlot.tarde,
      TimeSlot.noche,
      TimeSlot.noche,
    ]);
  });

  test('día relativo', () {
    final now = DateTime(2026, 12, 13, 10);
    expect(relativeDay(DateTime(2026, 12, 13), now), 'Hoy');
    expect(relativeDay(DateTime(2026, 12, 12), now), 'Ayer');
    expect(relativeDay(DateTime(2026, 12, 7), now), 'Lun 7');
    expect(longDay(now, now), 'Hoy · domingo 13 dic');
  });

  test('número con 2 decimales sin ceros sobrantes', () {
    expect([1.25, 2.5, 20.0, 22.5].map(numText), ['1.25', '2.5', '20', '22.5']);
  });

  test('días de calendario no se desplazan con DST', () {
    // 2026-03-08 (EE. UU.) y 2026-03-29 (UE): el día local dura 23 h.
    for (final (a, b) in [
      (DateTime(2026, 3, 8), DateTime(2026, 3, 10)),
      (DateTime(2026, 3, 28), DateTime(2026, 3, 30)),
      (DateTime(2026, 11, 1), DateTime(2026, 11, 3)),
    ]) {
      expect(calendarDaysBetween(a, b), 2);
      expect(relativeDay(a, b), isNot('Ayer'));
    }
    expect(
      calendarDaysBetween(DateTime(2026, 12, 7, 23), DateTime(2026, 12, 13, 1)),
      6,
    );
    expect(
      calendarDaysBetween(DateTime(2026, 12, 13), DateTime(2026, 12, 7)),
      -6,
    );
  });
}
