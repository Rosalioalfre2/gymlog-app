import '../../data/database.dart';
import '../../units.dart';

const maxReps = 999;
const maxWeightKg = 2000.0;

/// Reps entero entre 1 y [maxReps]; null si vacío o inválido.
int? parseReps(String s) {
  final v = int.tryParse(s.trim());
  return v != null && v >= 1 && v <= maxReps ? v : null;
}

/// Peso en la unidad dada (acepta coma decimal). Entre 0 y [maxWeightKg]
/// equivalentes; null si vacío o inválido.
double? parseWeight(String s, WeightUnit unit) {
  final v = double.tryParse(s.trim().replaceAll(',', '.'));
  if (v == null || v.isNaN || v < 0 || toKg(v, unit) > maxWeightKg) return null;
  return v;
}

/// Un decimal como máximo, sin ".0" sobrante.
String numText(double v) {
  final r = double.parse(v.toStringAsFixed(1));
  return r == r.roundToDouble() ? r.toInt().toString() : r.toString();
}

/// Peso de la serie en [unit]: lo ingresado si coincide la unidad (sin
/// deriva), si no el canónico convertido. Null = sin peso.
double? shownWeight(SetEntry s, WeightUnit unit) {
  if (s.weightKg == null) return null;
  if (s.enteredUnit == unit && s.enteredWeight != null) return s.enteredWeight;
  return fromKg(s.weightKg!, unit);
}

/// "3 × 10 · 40 kg" si todas iguales; "12 · 10 · 8 reps · 12 / 14 / 14 kg"
/// si varían; "sin peso" si ninguna tiene peso.
String summarizeSets(List<SetEntry> sets, WeightUnit unit) {
  if (sets.isEmpty) return 'Sin series';
  final w = [for (final s in sets) _numOrNull(shownWeight(s, unit))];
  final hasWeight = w.any((x) => x != null);
  final same =
      sets.map((s) => s.reps).toSet().length == 1 && w.toSet().length == 1;
  final weight = !hasWeight
      ? 'sin peso'
      : same
      ? '${w.first} ${unit.name}'
      : '${w.map((x) => x ?? '—').join(' / ')} ${unit.name}';
  return same
      ? '${sets.length} × ${sets.first.reps} · $weight'
      : '${sets.map((s) => s.reps).join(' · ')} reps · $weight';
}

String? _numOrNull(double? v) => v == null ? null : numText(v);

TimeSlot slotForHour(int hour) => hour < 6
    ? TimeSlot.madrugada
    : hour < 12
    ? TimeSlot.manana
    : hour < 18
    ? TimeSlot.tarde
    : TimeSlot.noche;

const slotLabels = {
  TimeSlot.madrugada: ('Madrugada', '12 am – 6 am'),
  TimeSlot.manana: ('Mañana', '6 am – 12 pm'),
  TimeSlot.tarde: ('Tarde', '12 pm – 6 pm'),
  TimeSlot.noche: ('Noche', '6 pm – 12 am'),
};

const _dias = [
  'lunes',
  'martes',
  'miércoles',
  'jueves',
  'viernes',
  'sábado',
  'domingo',
];
const _meses = [
  'ene',
  'feb',
  'mar',
  'abr',
  'may',
  'jun',
  'jul',
  'ago',
  'sep',
  'oct',
  'nov',
  'dic',
];

DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

/// "Hoy · domingo 13 dic" / "lunes 7 dic".
String longDay(DateTime d, DateTime now) {
  final s = '${_dias[d.weekday - 1]} ${d.day} ${_meses[d.month - 1]}';
  return dayOf(d) == dayOf(now) ? 'Hoy · $s' : s;
}

/// Días de calendario de [a] a [b], ignorando hora y cambios de horario
/// (un día local puede durar 23 o 25 h, así que no sirve `Duration.inDays`).
int calendarDaysBetween(DateTime a, DateTime b) =>
    DateTime.utc(b.year, b.month, b.day)
        .difference(DateTime.utc(a.year, a.month, a.day))
        .inDays;

/// "Hoy", "Ayer" o "Lun 7".
String relativeDay(DateTime d, DateTime now) {
  final diff = calendarDaysBetween(d, now);
  if (diff == 0) return 'Hoy';
  if (diff == 1) return 'Ayer';
  final n = _dias[d.weekday - 1];
  return '${n[0].toUpperCase()}${n.substring(1, 3)} ${d.day}';
}
