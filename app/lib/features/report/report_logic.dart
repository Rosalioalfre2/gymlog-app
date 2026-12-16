/// Lógica pura del reporte: sin Flutter ni base de datos, fácil de probar.
library;

import '../catalog/catalog_data.dart' show groupOfMuscle;

/// Solo año-mes-día, en hora local.
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Primer día del mes desplazado [delta] meses (maneja cambio de año).
DateTime shiftMonth(DateTime month, int delta) =>
    DateTime(month.year, month.month + delta);

/// [start, end) del mes de [month].
({DateTime start, DateTime end}) monthRange(DateTime month) => (
  start: DateTime(month.year, month.month),
  end: DateTime(month.year, month.month + 1),
);

/// No se permite navegar a meses posteriores al de [today].
bool canGoNext(DateTime month, DateTime today) => DateTime(
  month.year,
  month.month + 1,
).isBefore(DateTime(today.year, today.month + 1));

/// Nivel de calor por series del día: 0, 1–9, 10–19, 20+.
int heatLevel(int sets) => sets <= 0
    ? 0
    : sets < 10
    ? 1
    : sets < 20
    ? 2
    : 3;

/// Huecos antes del día 1 con la semana empezando en lunes (lunes = 0).
int leadingBlanks(DateTime month) =>
    DateTime(month.year, month.month).weekday - 1;

int daysInMonth(DateTime month) => DateTime(month.year, month.month + 1, 0).day;

/// Racha actual en días consecutivos con entreno. Si hoy aún no hay entreno,
/// la racha sigue viva y cuenta desde ayer.
int currentStreak(Set<DateTime> workoutDays, DateTime today) {
  final days = workoutDays.map(dateOnly).toSet();
  var d = dateOnly(today);
  if (!days.contains(d)) d = DateTime(d.year, d.month, d.day - 1);
  var n = 0;
  while (days.contains(d)) {
    n++;
    d = DateTime(d.year, d.month, d.day - 1);
  }
  return n;
}

class MuscleShare {
  const MuscleShare(this.name, this.sets, this.percent);
  final String name;
  final int sets;
  final int percent;
}

/// Porcentaje de series por grupo, de mayor a menor. Vacío si no hay series.
List<MuscleShare> muscleShares(Map<String, int> setsByGroup) {
  final total = setsByGroup.values.fold(0, (a, b) => a + b);
  if (total == 0) return const [];
  final list = setsByGroup.entries.where((e) => e.value > 0).toList()
    ..sort((a, b) {
      final c = b.value.compareTo(a.value);
      return c != 0 ? c : a.key.compareTo(b.key);
    });
  return [
    for (final e in list)
      MuscleShare(e.key, e.value, (e.value * 100 / total).round()),
  ];
}

/// Grupo de un ejercicio: el del primer músculo de `primaryMuscles` (separado
/// por comas). Catálogo (inglés) y ejercicios propios (ya traen el grupo) se
/// resuelven con `groupOfMuscle`. Vacío o desconocido = "Otros".
String muscleGroupOf(String primaryMuscles) =>
    groupOfMuscle(primaryMuscles.split(',').first.trim()) ?? 'Otros';

const monthNames = [
  'Enero',
  'Febrero',
  'Marzo',
  'Abril',
  'Mayo',
  'Junio',
  'Julio',
  'Agosto',
  'Septiembre',
  'Octubre',
  'Noviembre',
  'Diciembre',
];

const monthNamesEn = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

List<String> monthNamesFor(String lang) =>
    lang == 'en' ? monthNamesEn : monthNames;

String monthTitle(DateTime month, {String lang = 'es'}) =>
    '${monthNamesFor(lang)[month.month - 1]} ${month.year}';
