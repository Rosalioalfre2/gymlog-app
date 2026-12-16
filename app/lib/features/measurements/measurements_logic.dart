import '../../data/database.dart';
import '../../units.dart';
import '../report/report_logic.dart';
import '../workout/sets.dart';

/// Campos medibles del cuerpo (peso + 7 circunferencias).
enum MeasurementField {
  weight,
  waist,
  chest,
  arm,
  stomach,
  hip,
  thigh,
  calf,
}

/// Rangos de tiempo para la gráfica de peso.
enum WeightRange { oneMonth, threeMonths, sixMonths, all }

/// Instantánea canónica de medidas corporales en una fecha (kg y cm).
class BodySnapshot {
  const BodySnapshot({
    required this.day,
    this.weightKg,
    this.waistCm,
    this.chestCm,
    this.armCm,
    this.stomachCm,
    this.hipCm,
    this.thighCm,
    this.calfCm,
  });

  final DateTime day;
  final double? weightKg;
  final double? waistCm;
  final double? chestCm;
  final double? armCm;
  final double? stomachCm;
  final double? hipCm;
  final double? thighCm;
  final double? calfCm;

  factory BodySnapshot.fromRow(BodyMeasurement m) => BodySnapshot(
    day: DateTime(m.day.year, m.day.month, m.day.day),
    weightKg: m.weightKg,
    waistCm: m.waistCm,
    chestCm: m.chestCm,
    armCm: m.armCm,
    stomachCm: m.stomachCm,
    hipCm: m.hipCm,
    thighCm: m.thighCm,
    calfCm: m.calfCm,
  );

  bool get hasAnyMeasurement =>
      weightKg != null ||
      waistCm != null ||
      chestCm != null ||
      armCm != null ||
      stomachCm != null ||
      hipCm != null ||
      thighCm != null ||
      calfCm != null;

  double? valueFor(MeasurementField field) => switch (field) {
    MeasurementField.weight => weightKg,
    MeasurementField.waist => waistCm,
    MeasurementField.chest => chestCm,
    MeasurementField.arm => armCm,
    MeasurementField.stomach => stomachCm,
    MeasurementField.hip => hipCm,
    MeasurementField.thigh => thighCm,
    MeasurementField.calf => calfCm,
  };
}

/// Ordena cronológicamente y rellena cada campo faltante con la última medida
/// conocida de ese campo en fechas anteriores.
List<BodySnapshot> fillWithLastKnown(List<BodyMeasurement> rows) {
  if (rows.isEmpty) return const [];
  final sorted = [...rows]
    ..sort((a, b) {
      final c = a.day.compareTo(b.day);
      return c != 0 ? c : a.id.compareTo(b.id);
    });

  double? weightKg;
  double? waistCm;
  double? chestCm;
  double? armCm;
  double? stomachCm;
  double? hipCm;
  double? thighCm;
  double? calfCm;

  final out = <BodySnapshot>[];
  for (final r in sorted) {
    weightKg = r.weightKg ?? weightKg;
    waistCm = r.waistCm ?? waistCm;
    chestCm = r.chestCm ?? chestCm;
    armCm = r.armCm ?? armCm;
    stomachCm = r.stomachCm ?? stomachCm;
    hipCm = r.hipCm ?? hipCm;
    thighCm = r.thighCm ?? thighCm;
    calfCm = r.calfCm ?? calfCm;
    out.add(
      BodySnapshot(
        day: DateTime(r.day.year, r.day.month, r.day.day),
        weightKg: weightKg,
        waistCm: waistCm,
        chestCm: chestCm,
        armCm: armCm,
        stomachCm: stomachCm,
        hipCm: hipCm,
        thighCm: thighCm,
        calfCm: calfCm,
      ),
    );
  }
  return out;
}

/// Último valor conocido de cada campo a partir del historial completo.
BodySnapshot latestKnownSnapshot(
  List<BodyMeasurement> rows, {
  DateTime? fallbackDay,
}) {
  final filled = fillWithLastKnown(rows);
  if (filled.isEmpty) {
    final d = fallbackDay ?? DateTime.now();
    return BodySnapshot(day: DateTime(d.year, d.month, d.day));
  }
  return filled.last;
}

/// Último valor conocido de cada campo estrictamente anterior a [day].
BodySnapshot? previousKnownBefore(List<BodyMeasurement> rows, DateTime day) {
  final norm = DateTime(day.year, day.month, day.day);
  final prior = [
    for (final r in rows)
      if (DateTime(r.day.year, r.day.month, r.day.day).isBefore(norm)) r,
  ];
  if (prior.isEmpty) return null;
  return fillWithLastKnown(prior).last;
}

/// Interpola linealmente entre dos instantáneas con [t] en [0, 1].
BodySnapshot interpolateSnapshots(BodySnapshot a, BodySnapshot b, double t) {
  final clamped = t.clamp(0.0, 1.0);
  double? lerp(double? x, double? y) {
    if (x != null && y != null) return x + (y - x) * clamped;
    return x ?? y;
  }

  final spanDays = daysBetween(a.day, b.day);
  final day = DateTime(
    a.day.year,
    a.day.month,
    a.day.day + (spanDays * clamped).round(),
  );

  return BodySnapshot(
    day: day,
    weightKg: lerp(a.weightKg, b.weightKg),
    waistCm: lerp(a.waistCm, b.waistCm),
    chestCm: lerp(a.chestCm, b.chestCm),
    armCm: lerp(a.armCm, b.armCm),
    stomachCm: lerp(a.stomachCm, b.stomachCm),
    hipCm: lerp(a.hipCm, b.hipCm),
    thighCm: lerp(a.thighCm, b.thighCm),
    calfCm: lerp(a.calfCm, b.calfCm),
  );
}

/// Evalúa la instantánea interpolada en una posición normalizada [progress]
/// entre 0.0 (primera fecha) y 1.0 (última fecha), usando la última medida
/// conocida de cada campo cuando falta algún dato.
BodySnapshot snapshotAtProgress(
  List<BodyMeasurement> rows,
  double progress, {
  DateTime? fallbackDay,
}) {
  final filled = fillWithLastKnown(rows);
  if (filled.isEmpty) {
    final d = fallbackDay ?? DateTime.now();
    return BodySnapshot(day: DateTime(d.year, d.month, d.day));
  }
  if (filled.length == 1) return filled.first;

  final p = progress.clamp(0.0, 1.0);
  if (p <= 0.0) return filled.first;
  if (p >= 1.0) return filled.last;

  final totalDays = daysBetween(filled.first.day, filled.last.day);
  if (totalDays <= 0) {
    final scaled = p * (filled.length - 1);
    final idx = scaled.floor().clamp(0, filled.length - 2);
    return interpolateSnapshots(filled[idx], filled[idx + 1], scaled - idx);
  }

  final targetDays = p * totalDays;
  for (var i = 0; i < filled.length - 1; i++) {
    final startD = daysBetween(filled.first.day, filled[i].day).toDouble();
    final endD = daysBetween(filled.first.day, filled[i + 1].day).toDouble();
    if (targetDays <= endD || i == filled.length - 2) {
      final segLen = endD - startD;
      final localT = segLen <= 0 ? 1.0 : (targetDays - startD) / segLen;
      return interpolateSnapshots(filled[i], filled[i + 1], localT);
    }
  }
  return filled.last;
}

/// Filtra los registros con peso dentro del rango seleccionado, ordenados por
/// fecha ascendente.
List<({DateTime day, double weightKg})> filterWeightSeries(
  List<BodyMeasurement> rows,
  WeightRange range, {
  DateTime? now,
}) {
  final ref = now ?? DateTime.now();
  final today = DateTime(ref.year, ref.month, ref.day);
  final DateTime? cutoff = switch (range) {
    WeightRange.oneMonth => DateTime(today.year, today.month - 1, today.day),
    WeightRange.threeMonths => DateTime(today.year, today.month - 3, today.day),
    WeightRange.sixMonths => DateTime(today.year, today.month - 6, today.day),
    WeightRange.all => null,
  };

  final sorted = [...rows]
    ..sort((a, b) {
      final c = a.day.compareTo(b.day);
      return c != 0 ? c : a.id.compareTo(b.id);
    });

  // Si hay más de un registro el mismo día, conserva el último de ese día.
  final byDay = <DateTime, double>{};
  for (final r in sorted) {
    if (r.weightKg == null) continue;
    final d = DateTime(r.day.year, r.day.month, r.day.day);
    if (cutoff != null && d.isBefore(cutoff)) continue;
    byDay[d] = r.weightKg!;
  }
  return [for (final e in byDay.entries) (day: e.key, weightKg: e.value)];
}

/// Formatea un campo en la unidad visible actual (kg/lb para peso, cm/in para circunferencias).
String formatMeasurementValue(
  MeasurementField field,
  double? canonicalValue,
  WeightUnit weightUnit,
  MeasurementUnit lengthUnit,
) {
  if (canonicalValue == null) return '—';
  if (field == MeasurementField.weight) {
    return formatWeight(canonicalValue, weightUnit);
  }
  return formatLength(canonicalValue, lengthUnit);
}

/// Fecha corta tipo "12 oct" (o "Hoy" si coincide con [now] y [useTodayLabel] es true).
String shortMeasurementDate(
  DateTime day,
  String lang, {
  DateTime? now,
  bool useTodayLabel = false,
}) {
  if (useTodayLabel && now != null) {
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(day.year, day.month, day.day);
    if (d == today) return lang == 'en' ? 'Today' : 'Hoy';
  }
  final month = monthNamesFor(lang)[day.month - 1].substring(0, 3).toLowerCase();
  return '${day.day} $month';
}
