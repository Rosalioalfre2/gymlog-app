import 'package:flutter_test/flutter_test.dart';
import 'package:gymlog/units.dart';

void main() {
  test('ida y vuelta kg↔lb sin deriva visible', () {
    for (var lb = 0.5; lb <= 1000; lb += 0.5) {
      final back = fromKg(toKg(lb, WeightUnit.lb), WeightUnit.lb);
      expect(back, closeTo(lb, 1e-9));
      expect(
        formatWeight(toKg(lb, WeightUnit.lb), WeightUnit.lb),
        formatWeight(lb * kgPerLb, WeightUnit.lb),
      );
    }
    expect(formatWeight(toKg(135, WeightUnit.lb), WeightUnit.lb), '135 lb');
    expect(formatWeight(toKg(42.5, WeightUnit.kg), WeightUnit.kg), '42.5 kg');
  });

  test('1 lb = 0.45359237 kg y muestra en la unidad del gimnasio', () {
    expect(toKg(1, WeightUnit.lb), 0.45359237);
    expect(formatWeight(100, WeightUnit.kg), '100 kg');
    expect(formatWeight(100, WeightUnit.lb), '220.46 lb');
  });

  test('discos de 1.25 no se redondean a 1.3', () {
    for (final (v, t) in [
      (1.25, '1.25'),
      (2.5, '2.5'),
      (20.0, '20'),
      (22.5, '22.5'),
    ]) {
      expect(formatWeight(v, WeightUnit.kg), '$t kg');
    }
  });

  test('peso nulo se muestra como guion', () {
    expect(formatWeight(null, WeightUnit.kg), '—');
  });

  test('conversión km/mi y 1 mi = 1609.344 m', () {
    expect(toMeters(1, WeightUnit.kg), 1000.0);
    expect(toMeters(1, WeightUnit.lb), 1609.344);
    expect(fromMeters(1609.344, WeightUnit.lb), closeTo(1.0, 1e-9));
    expect(fromMeters(1500, WeightUnit.kg), closeTo(1.5, 1e-9));
    expect(formatDistance(1500, WeightUnit.kg), '1.5 km');
    expect(formatDistance(1609.344, WeightUnit.lb), '1 mi');
    expect(formatDistance(5000, WeightUnit.lb), '3.11 mi');
    expect(formatDistance(null, WeightUnit.kg), '—');
  });

  test('duración y ritmo en km, mi y /100 m', () {
    expect(formatDuration(2700), '45:00');
    expect(formatDuration(3905), '1:05:05');
    expect(formatPace(1500, 5000, WeightUnit.kg), '5:00 /km');
    expect(formatPace(2700, 1500, WeightUnit.kg, per100m: true), '3:00 /100 m');
    expect(formatPace(480, 1609.344, WeightUnit.lb), '8:00 /mi');
    expect(formatPace(0, 1000, WeightUnit.kg), '—');
    expect(formatPace(600, null, WeightUnit.kg), '—');
  });

  test('conversión in/cm: 1 in = 2.54 cm, ida y vuelta y formato', () {
    expect(toCm(1, MeasurementUnit.inch), 2.54);
    expect(toCm(100, MeasurementUnit.cm), 100.0);
    expect(fromCm(2.54, MeasurementUnit.inch), closeTo(1.0, 1e-9));
    expect(fromCm(84, MeasurementUnit.cm), 84.0);

    for (var inch = 10.0; inch <= 60.0; inch += 0.5) {
      final cm = toCm(inch, MeasurementUnit.inch);
      expect(fromCm(cm, MeasurementUnit.inch), closeTo(inch, 1e-9));
    }

    const entered = EnteredLength(33, MeasurementUnit.inch);
    expect(entered.cm, closeTo(33 * 2.54, 1e-9));
    expect(formatLength(entered.cm, MeasurementUnit.inch), '33 in');
    expect(formatLength(84, MeasurementUnit.cm), '84 cm');
    expect(formatLength(84.5, MeasurementUnit.cm), '84.5 cm');
    expect(formatLength(null, MeasurementUnit.cm), '—');

    expect(measurementUnitFromCode('in'), MeasurementUnit.inch);
    expect(measurementUnitFromCode('cm'), MeasurementUnit.cm);
    expect(measurementUnitFromCode(null), MeasurementUnit.cm);

    expect(formatSignedDelta(-0.4), '−0.4');
    expect(formatSignedDelta(0.5), '+0.5');
    expect(formatSignedDelta(0), '0');
    expect(formatSignedDelta(-3.6, unit: 'kg'), '−3.6 kg');
  });
}
