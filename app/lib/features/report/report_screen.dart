import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../theme.dart';
import '../settings/app_scope.dart';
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
    final d = _data;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Reporte',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: OutlinedButton.icon(
              onPressed: () => context.push('/compartir'),
              icon: const Icon(Icons.ios_share, size: 20),
              label: const Text('Compartir'),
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
                      _Stat('${d.workouts}', 'Entrenos', accent: true),
                      const SizedBox(width: 10),
                      _Stat(
                        d.streak == 1 ? '1 día' : '${d.streak} días',
                        'Racha actual',
                      ),
                      const SizedBox(width: 10),
                      _Stat('${d.totalSets}', 'Series'),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                HeatCalendar(
                  month: _month,
                  setsByDay: d.setsByDay,
                  today: _today,
                  onPrev: () => _go(-1),
                  onNext: canGoNext(_month, _today) ? () => _go(1) : null,
                ),
                const SizedBox(height: 24),
                const Text(
                  'Músculos más trabajados',
                  style: TextStyle(
                    color: GymColors.textoTenue,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                if (d.muscles.isEmpty)
                  const Text(
                    'Sin series este mes. Registra un entrenamiento para verlo aquí.',
                    style: TextStyle(color: GymColors.textoTenue),
                  ),
                for (final m in d.muscles) _MuscleBar(m),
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
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Semantics(
      label: '${m.name}: ${m.percent} por ciento de las series',
      excludeSemantics: true,
      child: Row(
        children: [
          SizedBox(width: 76, child: Text(m.name)),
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
