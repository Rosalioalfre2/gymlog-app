import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../theme.dart';
import '../../units.dart';
import '../settings/app_scope.dart';
import '../workout/sets.dart';
import 'progress_queries.dart';
import 'report_logic.dart';

enum ProgressMetric { maxWeight, volume }

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  List<({int id, String name})>? _exercises;
  ({int id, String name})? _selected;
  List<ProgressPoint> _points = const [];
  ProgressMetric _metric = ProgressMetric.maxWeight;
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
    final first = list.isEmpty ? null : list.first;
    final pts = first == null
        ? <ProgressPoint>[]
        : await progressOf(db, first.id);
    if (mounted) {
      setState(() {
        _exercises = list;
        _selected = first;
        _points = pts;
      });
    }
  }

  Future<void> _choose() async {
    final picked = await showModalBottomSheet<({int id, String name})>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final e in _exercises!)
              ListTile(
                minTileHeight: 48,
                title: Text(e.name),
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
                  const Expanded(
                    child: Text(
                      'Progreso',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.push('/reporte'),
                    child: const Text('Ver reporte'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (_exercises == null)
                const Center(child: CircularProgressIndicator())
              else if (_selected == null)
                const _Empty()
              else
                ..._content(prefs.preferredUnit),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _content(WeightUnit unit) {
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
            label: 'Cambiar ejercicio, actual: ${_selected!.name}',
            excludeSemantics: true,
            child: Container(
              constraints: const BoxConstraints(minHeight: 64),
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _selected!.name,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Text(
                    'Cambiar',
                    style: TextStyle(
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
            'Peso máximo',
            maxKg == null ? '—' : formatWeight(maxKg, unit),
            accent: true,
          ),
          const SizedBox(width: 12),
          _Card(
            'Volumen último',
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
              (ProgressMetric.maxWeight, 'Peso máximo'),
              (ProgressMetric.volume, 'Volumen'),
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
            ? const Center(
                child: Text(
                  'Este ejercicio no tiene pesos registrados.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: GymColors.textoTenue),
                ),
              )
            : _Chart(series, unit),
      ),
      const SizedBox(height: 16),
      const Text(
        'Los pesos se muestran en la unidad que elijas, aunque los hayas registrado en otro gimnasio.',
        style: TextStyle(color: GymColors.textoTenue),
      ),
      const SizedBox(height: 16),
      OutlinedButton.icon(
        onPressed: () => context.push('/compartir'),
        icon: const Icon(Icons.ios_share),
        label: const Text('Compartir progreso'),
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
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
    child: const Text(
      'Aún no hay datos. Registra un entrenamiento y aquí verás cómo avanzas en cada ejercicio.',
      textAlign: TextAlign.center,
      style: TextStyle(color: GymColors.textoTenue),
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

String _dayLabel(DateTime d) =>
    '${d.day} ${monthNames[d.month - 1].substring(0, 3).toLowerCase()}';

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
    final t0 = series.first.$1;
    if (series.length == 1) {
      final (d, v) = series.first;
      return Center(
        child: Text(
          'Un solo registro: ${_num(v)} ${unit.name} el ${_dayLabel(d)}',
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
      label:
          'Gráfica de progreso con ${series.length} registros, '
          'de ${_num(series.first.$2)} a ${_num(series.last.$2)} ${unit.name}',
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
                    _dayLabel(DateTime(t0.year, t0.month, t0.day + x.toInt())),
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
