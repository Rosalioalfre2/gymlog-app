import '../catalog/catalog_data.dart';
import '../../data/database.dart';
import '../../units.dart';

const maxReps = 999;
const maxWeightKg = 2000.0;

/// Reps entero entre 1 y [maxReps]; null si vacío o inválido.
int? parseReps(String s) {
  final v = int.tryParse(s.trim());
  return v != null && v >= 1 && v <= maxReps ? v : null;
}

/// Peso en la unidad dada (acepta coma decimal). Mayor que 0 y hasta
/// [maxWeightKg] equivalentes; null si vacío o inválido. Sin peso = ejercicio
/// sin peso, no 0 kg (el volumen y los récords no se ensucian con ceros).
double? parseWeight(String s, WeightUnit unit) {
  final v = double.tryParse(s.trim().replaceAll(',', '.'));
  if (v == null || v.isNaN || v <= 0 || toKg(v, unit) > maxWeightKg) {
    return null;
  }
  return v;
}

/// Dos decimales como máximo (1.25), sin ceros sobrantes.
String numText(double v) {
  final r = double.parse(v.toStringAsFixed(2));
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

/// Días calendario de [from] a [to]; vía UTC para que el cambio de horario
/// (días de 23/25 h) no reste un día.
int daysBetween(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

/// "Hoy · domingo 13 dic" / "lunes 7 dic".
String longDay(DateTime d, DateTime now) {
  final s = '${_dias[d.weekday - 1]} ${d.day} ${_meses[d.month - 1]}';
  return dayOf(d) == dayOf(now) ? 'Hoy · $s' : s;
}

/// "Hoy", "Ayer" o "Lun 7".
String relativeDay(DateTime d, DateTime now) {
  final diff = daysBetween(d, now);
  if (diff == 0) return 'Hoy';
  if (diff == 1) return 'Ayer';
  final n = _dias[d.weekday - 1];
  return '${n[0].toUpperCase()}${n.substring(1, 3)} ${d.day}';
}

String _capital(String s) => '${s[0].toUpperCase()}${s.substring(1)}';

/// "Pecho · Bíceps · Mancuerna": músculos y equipo en español. Sin equipo
/// (ejercicio propio) usa el tipo.
String exerciseLine(Exercise ex) => [
  for (final m in splitMuscles(ex.primaryMuscles)) muscleLabel(m),
  _capital(equipmentLabel(ex)),
].join(' · ');
