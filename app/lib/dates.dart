/// Días de calendario entre [from] y [to] (negativo si [to] es anterior).
/// Compara fechas como UTC para que un cambio de horario (DST) no mueva un
/// día: `difference().inDays` sobre horas locales da 23 h o 25 h.
int calendarDaysBetween(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;
