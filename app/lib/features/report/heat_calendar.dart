import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../theme.dart';
import '../workout/sets.dart' show weekdayLettersFor;
import 'report_logic.dart';

const heatColors = [
  GymColors.tarjeta,
  Color(0xFF2F4210),
  Color(0xFF6E9115),
  GymColors.acento,
];

/// Calendario mensual de calor, semana desde el lunes.
class HeatCalendar extends StatelessWidget {
  const HeatCalendar({
    super.key,
    required this.month,
    required this.setsByDay,
    required this.today,
    required this.onPrev,
    required this.onNext,
    this.activityDays = const {},
  });

  final DateTime month;
  final Map<DateTime, int> setsByDay;
  final Set<DateTime> activityDays;
  final DateTime today;
  final VoidCallback onPrev;

  /// Null cuando no se puede avanzar (mes actual).
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = langOf(context);
    final blanks = leadingBlanks(month);
    final total = daysInMonth(month);
    final t = dateOnly(today);
    return Column(
      children: [
        Row(
          children: [
            IconButton(
              tooltip: l10n.prevMonthTooltip,
              onPressed: onPrev,
              icon: const Icon(Icons.chevron_left, color: GymColors.textoTenue),
            ),
            Expanded(
              child: Text(
                monthTitle(month, lang: lang),
                key: const Key('month_title'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton(
              tooltip: l10n.nextMonthTooltip,
              onPressed: onNext,
              icon: Icon(
                Icons.chevron_right,
                color: onNext == null
                    ? GymColors.tarjeta2
                    : GymColors.textoTenue,
              ),
            ),
          ],
        ),
        Row(
          children: [
            for (final d in weekdayLettersFor(lang))
              Expanded(
                child: Center(
                  child: Text(
                    d,
                    style: const TextStyle(
                      color: GymColors.textoTenue,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 6,
          crossAxisSpacing: 6,
          children: [
            for (var i = 0; i < blanks; i++) const SizedBox.shrink(),
            for (var day = 1; day <= total; day++)
              _cell(DateTime(month.year, month.month, day), t, l10n, lang),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              l10n.heatLess,
              style: const TextStyle(color: GymColors.textoTenue, fontSize: 12),
            ),
            for (final c in heatColors)
              Container(
                width: 16,
                height: 16,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: c,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            Text(
              l10n.heatMoreSets,
              style: const TextStyle(color: GymColors.textoTenue, fontSize: 12),
            ),
          ],
        ),
      ],
    );
  }

  Widget _cell(
    DateTime date,
    DateTime today,
    AppLocalizations l10n,
    String lang,
  ) {
    final future = date.isAfter(today);
    final sets = future ? 0 : (setsByDay[date] ?? 0);
    final hasActivity = !future && activityDays.contains(date);
    final level = sets > 0 ? heatLevel(sets) : (hasActivity ? 1 : 0);
    final isToday = date == today;
    final monthName = monthNamesFor(lang)[date.month - 1];
    return Semantics(
      label: future
          ? l10n.heatDayFutureSemantic(date.day, monthName)
          : sets > 0
          ? l10n.heatDaySetsSemantic(date.day, monthName, sets)
          : hasActivity
          ? l10n.heatDayActivitySemantic(date.day, monthName)
          : l10n.heatDayNoSetsSemantic(date.day, monthName),
      excludeSemantics: true,
      child: Container(
        key: Key('day_${date.day}'),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: heatColors[level],
          borderRadius: BorderRadius.circular(12),
          border: isToday
              ? Border.all(color: GymColors.acento, width: 2)
              : null,
        ),
        child: Text(
          '${date.day}',
          style: TextStyle(
            fontWeight: level == 3 || isToday
                ? FontWeight.w800
                : FontWeight.w500,
            color: future
                ? const Color(0xFF3A444F)
                : level == 3
                ? GymColors.sobreAcento
                : isToday
                ? GymColors.acento
                : GymColors.texto,
          ),
        ),
      ),
    );
  }
}
