import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/database.dart';
import '../../l10n/l10n.dart';
import '../../theme.dart';
import '../../units.dart';
import '../catalog/cardio_activities.dart';
import '../catalog/catalog_data.dart' show muscleGroupLabel;
import '../settings/app_scope.dart';
import '../workout/sets.dart' show relativeDay;
import 'heat_calendar.dart';
import 'report_logic.dart';
import 'report_queries.dart';

class ReportScreen extends StatefulWidget {
  /// [today] inyectable para pruebas.
  const ReportScreen({super.key, this.today});
  final DateTime? today;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  late final DateTime _today = dateOnly(widget.today ?? DateTime.now());
  late DateTime _month = DateTime(_today.year, _today.month);
  ReportData? _data;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _load();
    }
  }

  Future<void> _load() async {
    final month = _month;
    final data = await loadReport(AppScope.of(context).db, month, _today);
    if (mounted && month == _month) setState(() => _data = data);
  }

  void _go(int delta) {
    setState(() {
      _month = shiftMonth(_month, delta);
      _data = null;
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final d = _data;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.reportTitle,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: OutlinedButton.icon(
              onPressed: () => context.push('/compartir'),
              icon: const Icon(Icons.ios_share, size: 20),
              label: Text(l10n.shareAction),
              style: OutlinedButton.styleFrom(
                foregroundColor: GymColors.acento,
                side: const BorderSide(color: GymColors.acento, width: 1.5),
                minimumSize: const Size(48, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                textStyle: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
      body: d == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(24),
              children: [
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Stat('${d.workouts}', l10n.statWorkouts, accent: true),
                      const SizedBox(width: 10),
                      _Stat(l10n.dayCount(d.streak), l10n.statCurrentStreak),
                      const SizedBox(width: 10),
                      _Stat('${d.totalSets}', l10n.statSets),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                HeatCalendar(
                  month: _month,
                  setsByDay: d.setsByDay,
                  activityDays: d.activityDays,
                  today: _today,
                  onPrev: () => _go(-1),
                  onNext: canGoNext(_month, _today) ? () => _go(1) : null,
                ),
                const SizedBox(height: 24),
                Text(
                  l10n.mostWorkedMuscles,
                  style: const TextStyle(
                    color: GymColors.textoTenue,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                if (d.muscles.isEmpty)
                  Text(
                    l10n.noSetsThisMonth,
                    style: const TextStyle(color: GymColors.textoTenue),
                  ),
                for (final m in d.muscles) _MuscleBar(m),
                if (d.activities.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Text(
                    l10n.cardioHistoryTitle,
                    style: const TextStyle(
                      color: GymColors.textoTenue,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final a in d.activities)
                    _CardioLogTile(
                      a,
                      today: _today,
                      unit: AppScope.of(context).prefs.preferredUnit,
                    ),
                ],
              ],
            ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label, {this.accent = false});
  final String value, label;
  final bool accent;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: GymColors.tarjeta,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: accent ? GymColors.acento : GymColors.texto,
              ),
            ),
          ),
          Text(
            label,
            style: const TextStyle(color: GymColors.textoTenue, fontSize: 12),
          ),
        ],
      ),
    ),
  );
}

class _MuscleBar extends StatelessWidget {
  const _MuscleBar(this.m);
  final MuscleShare m;
  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final label = muscleGroupLabel(m.name, lang: langOf(context));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Semantics(
        label: l10n.musclePercentSemantic(label, m.percent),
        excludeSemantics: true,
        child: Row(
          children: [
            SizedBox(width: 76, child: Text(label)),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: m.percent / 100,
                minHeight: 8,
                color: GymColors.acento,
                backgroundColor: GymColors.tarjeta,
              ),
            ),
          ),
          SizedBox(
            width: 48,
            child: Text(
              '${m.percent}%',
              textAlign: TextAlign.end,
              style: const TextStyle(color: GymColors.textoTenue),
            ),
          ),
        ],
      ),
    ),
  );
  }
}

class _CardioLogTile extends StatelessWidget {
  const _CardioLogTile(this.log, {required this.today, required this.unit});
  final ActivityLog log;
  final DateTime today;
  final WeightUnit unit;

  @override
  Widget build(BuildContext context) {
    final lang = langOf(context);
    final name = cardioActivityName(log.activityId, lang: lang);
    final summary = formatActivitySummary(log, unit: unit, lang: lang);
    final dayLabel = relativeDay(log.day, today, lang: lang);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: GymColors.tarjeta,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(
            cardioActivityById(log.activityId)?.icon ?? Icons.directions_run,
            color: GymColors.acento,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$name · $dayLabel',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  summary,
                  style: const TextStyle(
                    color: GymColors.textoTenue,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
