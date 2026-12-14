import 'package:flutter_test/flutter_test.dart';
import 'package:gymlog/units.dart';

void main() {
  test('ida y vuelta kg↔lb sin deriva visible', () {
    for (var lb = 0.5; lb <= 1000; lb += 0.5) {
      final back = fromKg(toKg(lb, WeightUnit.lb), WeightUnit.lb);
      expect(back, closeTo(lb, 1e-9));
      expect(formatWeight(toKg(lb, WeightUnit.lb), WeightUnit.lb),
          formatWeight(lb * kgPerLb, WeightUnit.lb));
    }
    expect(formatWeight(toKg(135, WeightUnit.lb), WeightUnit.lb), '135 lb');
    expect(formatWeight(toKg(42.5, WeightUnit.kg), WeightUnit.kg), '42.5 kg');
  });

  test('1 lb = 0.45359237 kg y muestra en la unidad del gimnasio', () {
    expect(toKg(1, WeightUnit.lb), 0.45359237);
    expect(formatWeight(100, WeightUnit.kg), '100 kg');
    expect(formatWeight(100, WeightUnit.lb), '220.5 lb');
  });

  test('peso nulo se muestra como guion', () {
    expect(formatWeight(null, WeightUnit.kg), '—');
  });
}
