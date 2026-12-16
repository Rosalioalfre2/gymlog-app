import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../l10n/l10n.dart';
import '../../theme.dart';
import '../../units.dart';
import '../catalog/cardio_activities.dart';
import '../catalog/catalog_data.dart' show exerciseNameFor;
import '../measurements/measurements_logic.dart';
import '../measurements/measurements_section.dart';
import '../settings/app_scope.dart';
import '../workout/sets.dart';
import 'progress_queries.dart';
import 'report_logic.dart';

enum ProgressMetric { maxWeight, volume }

enum ProgressSectionTab { exercises, measurements }

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  List<({int id, String name})>? _exercises;
  List<ActivityLog> _activities = const [];
  List<BodyMeasurement> _measurements = const [];
  ({int id, String name})? _selected;
  List<ProgressPoint> _points = const [];
  ProgressMetric _metric = ProgressMetric.maxWeight;
  ProgressSectionTab _section = ProgressSectionTab.exercises;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _init();
  }

  Future<void> _init() async {
    final db = AppScope.of(context).db;
    final list = await loggedExercises(db);
    final activities = await ActivityLogRepository(db).recent(limit: 20);
    final measurements = await BodyMeasurementRepository(db).allAscending();
    final first = list.isEmpty ? null : list.first;
    final pts = first == null
        ? <ProgressPoint>[]
        : await progressOf(db, first.id);
    if (mounted) {
      setState(() {
        _exercises = list;
        _activities = activities;
        _measurements = measurements;
        _selected = first;
        _points = pts;
      });
    }
  }

  Future<void> _reloadMeasurements() async {
    final db = AppScope.of(context).db;
    final measurements = await BodyMeasurementRepository(db).allAscending();
    if (mounted) {
      setState(() => _measurements = measurements);
    }
  }

  Future<void> _openLogMeasurement(MeasurementField? field) async {
    final query = field == null ? '' : '?field=${field.name}';
    await context.push('/medidas/registrar$query');
    if (mounted) await _reloadMeasurements();
  }

  Future<void> _openCompareMeasurements() async {
    await context.push('/medidas/comparar');
    if (mounted) await _reloadMeasurements();
  }

  Future<void> _choose() async {
    final lang = langOf(context);
    final picked = await showModalBottomSheet<({int id, String name})>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final e in _exercises!)
              ListTile(
                minTileHeight: 48,
                title: Text(exerciseNameFor(e.name, lang: lang)),
                selected: e.id == _selected?.id,
                onTap: () => Navigator.pop(ctx, e),
              ),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;
    final pts = await progressOf(AppScope.of(context).db, picked.id);
    if (mounted) {
      setState(() {
        _selected = picked;
        _points = pts;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = langOf(context);
    final prefs = AppScope.of(context).prefs;
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: prefs,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.progressTitle,
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.push('/reporte'),
                    child: Text(l10n.viewReport),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: GymColors.tarjeta,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    for (final (tab, title) in [
                      (ProgressSectionTab.exercises, l10n.progressTabExercises),
                      (
                        ProgressSectionTab.measurements,
                        l10n.progressTabMeasurements,
                      ),
                    ])
                      Expanded(
                        child: Semantics(
                          button: true,
                          selected: _section == tab,
                          label: title,
                          excludeSemantics: true,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => setState(() => _section = tab),
                            child: Container(
                              height: 44,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: _section == tab
                                    ? GymColors.acento
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                title,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: _section == tab
                                      ? GymColors.sobreAcento
                                      : GymColors.texto,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (_exercises == null)
                const Center(child: CircularProgressIndicator())
              else if (_section == ProgressSectionTab.measurements)
                MeasurementsSection(
                  rows: _measurements,
                  weightUnit: prefs.preferredUnit,
                  lengthUnit: prefs.measurementUnit,
                  onLog: _openLogMeasurement,
                  onCompare: _openCompareMeasurements,
                )
              else if (_selected == null && _activities.isEmpty)
                const _Empty()
              else ...[
                if (_selected != null)
                  ..._content(prefs.preferredUnit, l10n, lang),
                if (_activities.isNotEmpty)
                  ..._cardioHistory(prefs.preferredUnit, l10n, lang),
                if (_selected == null) ...[
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: () => context.push('/compartir'),
                    icon: const Icon(Icons.ios_share),
                    label: Text(l10n.shareProgress),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _content(WeightUnit unit, AppLocalizations l10n, String lang) {
    final selectedName = exerciseNameFor(_selected!.name, lang: lang);
    final maxKg = _points
        .map((p) => p.maxKg)
        .whereType<double>()
        .fold<double?>(null, (a, b) => a == null || b > a ? b : a);
    final lastVol = _points.isEmpty ? null : _points.last.volumeKg;
    final series = [
      for (final p in _points)
        if (_metric == ProgressMetric.maxWeight
            ? p.maxKg != null
            : p.volumeKg > 0)
          (
            p.day,
            fromKg(
              _metric == ProgressMetric.maxWeight ? p.maxKg! : p.volumeKg,
              unit,
            ),
          ),
    ];
    return [
      Material(
        color: GymColors.tarjeta,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: _choose,
          child: Semantics(
            button: true,
            label: l10n.changeExerciseSemantic(selectedName),
            excludeSemantics: true,
            child: Container(
              constraints: const BoxConstraints(minHeight: 64),
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      selectedName,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    l10n.change,
                    style: const TextStyle(
                      color: GymColors.acento,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          _Card(
            l10n.maxWeight,
            maxKg == null ? '—' : formatWeight(maxKg, unit),
            accent: true,
          ),
          const SizedBox(width: 12),
          _Card(
            l10n.lastVolume,
            lastVol == null || lastVol == 0 ? '—' : formatWeight(lastVol, unit),
          ),
        ],
      ),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: GymColors.tarjeta,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            for (final (m, t) in [
              (ProgressMetric.maxWeight, l10n.maxWeight),
              (ProgressMetric.volume, l10n.volume),
            ])
              Expanded(
                child: Semantics(
                  button: true,
                  selected: _metric == m,
                  label: t,
                  excludeSemantics: true,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => setState(() => _metric = m),
                    child: Container(
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _metric == m
                            ? GymColors.acento
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        t,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: _metric == m
                              ? GymColors.sobreAcento
                              : GymColors.texto,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      Container(
        height: 260,
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
        decoration: BoxDecoration(
          color: GymColors.tarjeta,
          borderRadius: BorderRadius.circular(20),
        ),
        child: series.isEmpty
            ? Center(
                child: Text(
                  l10n.noWeightsLogged,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: GymColors.textoTenue),
                ),
              )
            : _Chart(series, unit),
      ),
      const SizedBox(height: 16),
      Text(
        l10n.weightsUnitHint,
        style: const TextStyle(color: GymColors.textoTenue),
      ),
      const SizedBox(height: 16),
      OutlinedButton.icon(
        onPressed: () => context.push('/compartir'),
        icon: const Icon(Icons.ios_share),
        label: Text(l10n.shareProgress),
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
      ),
    ];
  }

  List<Widget> _cardioHistory(
    WeightUnit unit,
    AppLocalizations l10n,
    String lang,
  ) {
    final now = DateTime.now();
    return [
      const SizedBox(height: 24),
      Text(
        l10n.cardioHistoryTitle,
        style: const TextStyle(
          color: GymColors.textoTenue,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 10),
      for (final a in _activities)
        Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: GymColors.tarjeta,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Icon(
                cardioActivityById(a.activityId)?.icon ?? Icons.directions_run,
                color: GymColors.acento,
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${cardioActivityName(a.activityId, lang: lang)} · '
                      '${relativeDay(a.day, now, lang: lang)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formatActivitySummary(a, unit: unit, lang: lang),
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
        ),
    ];
  }
}

class _Empty extends StatelessWidget {
  const _Empty();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: GymColors.tarjeta,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      l10nOf(context).progressEmpty,
      textAlign: TextAlign.center,
      style: const TextStyle(color: GymColors.textoTenue),
    ),
  );
}

class _Card extends StatelessWidget {
  const _Card(this.label, this.value, {this.accent = false});
  final String label, value;
  final bool accent;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: GymColors.tarjeta,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: GymColors.textoTenue, fontSize: 13),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: accent ? GymColors.acento : GymColors.texto,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

String _dayLabel(DateTime d, String lang) =>
    '${d.day} ${monthNamesFor(lang)[d.month - 1].substring(0, 3).toLowerCase()}';

/// Número sin ".0" sobrante, máx. 1 decimal.
String _num(double v) {
  final r = double.parse(v.toStringAsFixed(1));
  return r == r.roundToDouble() ? r.toInt().toString() : r.toString();
}

class _Chart extends StatelessWidget {
  const _Chart(this.series, this.unit);
  final List<(DateTime, double)> series;
  final WeightUnit unit;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = langOf(context);
    final t0 = series.first.$1;
    if (series.length == 1) {
      final (d, v) = series.first;
      return Center(
        child: Text(
          l10n.singleLogChart(_num(v), unit.name, _dayLabel(d, lang)),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      );
    }
    final spots = [
      for (final (d, v) in series) FlSpot(daysBetween(t0, d).toDouble(), v),
    ];
    final last = spots.last.x;
    final maxY = spots.map((p) => p.y).reduce((a, b) => a > b ? a : b);
    const labelStyle = TextStyle(color: GymColors.textoTenue, fontSize: 12);

    return Semantics(
      label: l10n.chartSemantic(
        series.length,
        _num(series.first.$2),
        _num(series.last.$2),
        unit.name,
      ),
      child: LineChart(
        LineChartData(
          minY: 0,
          maxY: maxY,
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: maxY / 2,
            getDrawingHorizontalLine: _grid,
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 44,
                interval: maxY / 2,
                getTitlesWidget: (v, meta) => Text(
                  _num(v),
                  style: labelStyle,
                  textAlign: TextAlign.right,
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                interval: last,
                getTitlesWidget: (x, meta) => Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _dayLabel(
                      DateTime(t0.year, t0.month, t0.day + x.toInt()),
                      lang,
                    ),
                    style: labelStyle,
                  ),
                ),
              ),
            ),
          ),
          lineTouchData: const LineTouchData(enabled: false),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              color: GymColors.acento,
              barWidth: 3,
              dotData: FlDotData(show: spots.length < 15),
            ),
          ],
        ),
      ),
    );
  }
}

FlLine _grid(double _) =>
    const FlLine(color: GymColors.tarjeta2, strokeWidth: 1);
