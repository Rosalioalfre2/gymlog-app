enum WeightUnit { kg, lb }

const kgPerLb = 0.45359237;

/// Peso tal como se ingresó más su valor canónico en kg.
/// Se guarda ambos para que mostrar en la unidad ingresada nunca derive.
class EnteredWeight {
  const EnteredWeight(this.value, this.unit);
  final double value;
  final WeightUnit unit;

  double get kg => toKg(value, unit);
}

double toKg(double value, WeightUnit unit) =>
    unit == WeightUnit.lb ? value * kgPerLb : value;

double fromKg(double kg, WeightUnit unit) =>
    unit == WeightUnit.lb ? kg / kgPerLb : kg;

/// Texto para mostrar un peso canónico en la unidad del gimnasio.
/// Máx. 2 decimales (discos de 1.25), sin ceros sobrantes. Null = ejercicio sin peso.
String formatWeight(double? kg, WeightUnit unit) {
  if (kg == null) return '—';
  final v = double.parse(fromKg(kg, unit).toStringAsFixed(2));
  final s = v == v.roundToDouble() ? v.toInt().toString() : v.toString();
  return '$s ${unit.name}';
}
