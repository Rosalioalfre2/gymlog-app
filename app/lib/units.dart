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

const metersPerKm = 1000.0;
const metersPerMile = 1609.344;

/// Unidad de distancia asociada a la preferencia del usuario (kg -> km, lb -> mi).
String distanceUnitLabel(WeightUnit unit) =>
    unit == WeightUnit.lb ? 'mi' : 'km';

/// Convierte una distancia ingresada en km o mi a metros canónicos.
double toMeters(double value, WeightUnit unit) =>
    unit == WeightUnit.lb ? value * metersPerMile : value * metersPerKm;

/// Convierte metros canónicos a km o mi según la preferencia de unidad.
double fromMeters(double meters, WeightUnit unit) =>
    unit == WeightUnit.lb ? meters / metersPerMile : meters / metersPerKm;

/// Texto para mostrar una distancia guardada en metros en km o mi.
/// Máx. 2 decimales, sin ceros sobrantes. Null = sin distancia.
String formatDistance(double? meters, WeightUnit unit) {
  if (meters == null) return '—';
  final v = double.parse(fromMeters(meters, unit).toStringAsFixed(2));
  final s = v == v.roundToDouble() ? v.toInt().toString() : v.toString();
  return '$s ${distanceUnitLabel(unit)}';
}

/// Duración en segundos a formato mm:ss o h:mm:ss.
String formatDuration(int seconds) {
  if (seconds <= 0) return '0:00';
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  final s = seconds % 60;
  String pad(int n) => n.toString().padLeft(2, '0');
  return h > 0 ? '$h:${pad(m)}:${pad(s)}' : '$m:${pad(s)}';
}

/// Ritmo a partir de duración (seg) y distancia (m).
/// Con [per100m] devuelve min/100 m (natación); si no, min/km o min/mi.
String formatPace(
  int durationSec,
  double? distanceM,
  WeightUnit unit, {
  bool per100m = false,
}) {
  if (durationSec <= 0 || distanceM == null || distanceM <= 0) return '—';
  final double secPerUnit;
  final String suffix;
  if (per100m) {
    secPerUnit = durationSec / (distanceM / 100.0);
    suffix = '/100 m';
  } else {
    final dist = fromMeters(distanceM, unit);
    if (dist <= 0) return '—';
    secPerUnit = durationSec / dist;
    suffix = '/${distanceUnitLabel(unit)}';
  }
  final totalSec = secPerUnit.round();
  final m = totalSec ~/ 60;
  final s = totalSec % 60;
  return '$m:${s.toString().padLeft(2, '0')} $suffix';
}

/// Unidad de medidas corporales (centímetros o pulgadas).
enum MeasurementUnit { cm, inch }

const cmPerInch = 2.54;

extension MeasurementUnitX on MeasurementUnit {
  /// Etiqueta corta estándar ('cm' o 'in').
  String get label => this == MeasurementUnit.inch ? 'in' : 'cm';

  /// Código persistido en preferencias ('cm' o 'in').
  String get code => label;
}

/// Parsea el código guardado en preferencias ('in' -> inch; por defecto cm).
MeasurementUnit measurementUnitFromCode(String? code) =>
    code == 'in' || code == 'inch' ? MeasurementUnit.inch : MeasurementUnit.cm;

/// Medida corporal tal como se ingresó más su valor canónico en cm.
/// Se guardan ambos para que mostrar en la unidad ingresada nunca derive.
class EnteredLength {
  const EnteredLength(this.value, this.unit);
  final double value;
  final MeasurementUnit unit;

  double get cm => toCm(value, unit);
}

/// Convierte una medida ingresada en cm o pulgadas a centímetros canónicos.
double toCm(double value, MeasurementUnit unit) =>
    unit == MeasurementUnit.inch ? value * cmPerInch : value;

/// Convierte centímetros canónicos a cm o pulgadas.
double fromCm(double cm, MeasurementUnit unit) =>
    unit == MeasurementUnit.inch ? cm / cmPerInch : cm;

/// Formatea un número con hasta [decimals] decimales sin ceros sobrantes.
String formatCompactNumber(double value, {int decimals = 1}) {
  final rounded = double.parse(value.toStringAsFixed(decimals));
  if (rounded == 0) return '0';
  return rounded == rounded.roundToDouble()
      ? rounded.toInt().toString()
      : rounded.toString();
}

/// Texto para mostrar una medida corporal canónica (en cm) en la unidad elegida.
/// Máx. 1 decimal, sin ceros sobrantes. Null = sin dato.
String formatLength(double? cm, MeasurementUnit unit, {int decimals = 1}) {
  if (cm == null) return '—';
  return '${formatCompactNumber(fromCm(cm, unit), decimals: decimals)} ${unit.label}';
}

/// Formatea un cambio numérico con signo ('+0.5', '−1', '0'), usando signo menos tipográfico.
String formatSignedDelta(double delta, {String? unit, int decimals = 1}) {
  final rounded = double.parse(delta.toStringAsFixed(decimals));
  final suffix = unit == null || unit.isEmpty ? '' : ' $unit';
  if (rounded == 0) return '0$suffix';
  final absText = formatCompactNumber(rounded.abs(), decimals: decimals);
  final sign = rounded > 0 ? '+' : '−';
  return '$sign$absText$suffix';
}
