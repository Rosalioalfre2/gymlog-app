import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../data/database.dart';
import '../../l10n/l10n.dart';
import '../../theme.dart';
import '../../units.dart';
import '../workout/sets.dart';
import 'body_model_painter.dart';
import 'measurements_logic.dart';

/// Sección "Medidas" dentro de Progreso (pantalla de referencia 19).
class MeasurementsSection extends StatefulWidget {
  const MeasurementsSection({
    super.key,
    required this.rows,
    required this.weightUnit,
    required this.lengthUnit,
    required this.onLog,
    required this.onCompare,
  });

  final List<BodyMeasurement> rows;
  final WeightUnit weightUnit;
  final MeasurementUnit lengthUnit;
  final ValueChanged<MeasurementField?> onLog;
  final VoidCallback onCompare;

  @override
  State<MeasurementsSection> createState() => _MeasurementsSectionState();
}

class _MeasurementsSectionState extends State<MeasurementsSection> {
  WeightRange _range = WeightRange.threeMonths;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = langOf(context);
    final now = DateTime.now();
    final weightPoints = filterWeightSeries(widget.rows, _range, now: now);
    final latest = latestKnownSnapshot(widget.rows, fallbackDay: now);
    final distinctDays = {
      for (final r in widget.rows) DateTime(r.day.year, r.day.month, r.day.day),
    }.length;

    final double? latestWeightKg = weightPoints.isNotEmpty
        ? weightPoints.last.weightKg
        : latest.weightKg;
    String? deltaLabel;
    if (weightPoints.length >= 2) {
      final deltaDisplay =
          fromKg(weightPoints.last.weightKg, widget.weightUnit) -
          fromKg(weightPoints.first.weightKg, widget.weightUnit);
      final deltaStr = formatSignedDelta(
        deltaDisplay,
        unit: widget.weightUnit.name,
      );
      final sinceStr = shortMeasurementDate(weightPoints.first.day, lang);
      deltaLabel = l10n.measurementsDeltaSince(deltaStr, sinceStr);
    }

    final guideLabels = {
      MeasurementField.chest: l10n.measurementsFieldChest,
      MeasurementField.waist: l10n.measurementsFieldWaist,
      MeasurementField.hip: l10n.measurementsFieldHip,
      MeasurementField.thigh: l10n.measurementsFieldThigh,
      MeasurementField.arm: l10n.measurementsFieldArm,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.measurementsSubtitle,
          style: const TextStyle(color: GymColors.textoTenue, fontSize: 15),
        ),
        const SizedBox(height: 14),
        // Tarjeta de peso con gráfica fl_chart.
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: GymColors.tarjeta,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.measurementsWeightLabel,
                      style: const TextStyle(
                        color: GymColors.textoTenue,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        latestWeightKg == null
                            ? '—'
                            : formatWeight(latestWeightKg, widget.weightUnit),
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: GymColors.texto,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      deltaLabel ?? l10n.measurementsNoWeight,
                      style: TextStyle(
                        color: deltaLabel != null
                            ? GymColors.acento
                            : GymColors.textoTenue,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 5,
                child: SizedBox(
                  height: 92,
                  child: _WeightMiniChart(
                    points: weightPoints,
                    unit: widget.weightUnit,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Selector de rango: 1 m / 3 m / 6 m / Todo.
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: GymColors.tarjeta,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              for (final (r, text) in [
                (WeightRange.oneMonth, l10n.measurementsRange1m),
                (WeightRange.threeMonths, l10n.measurementsRange3m),
                (WeightRange.sixMonths, l10n.measurementsRange6m),
                (WeightRange.all, l10n.measurementsRangeAll),
              ])
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: _range == r,
                    label: text,
                    excludeSemantics: true,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => setState(() => _range = r),
                      child: Container(
                        height: 36,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _range == r
                              ? GymColors.acento
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          text,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: _range == r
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
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.measurementsBodyModelTitle,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (distinctDays >= 2)
              TextButton.icon(
                onPressed: widget.onCompare,
                icon: const Icon(Icons.compare_arrows, size: 18),
                label: Text(l10n.measurementsCompareAction),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          decoration: BoxDecoration(
            color: GymColors.tarjeta,
            borderRadius: BorderRadius.circular(20),
          ),
          child: InteractiveBodyModel(
            snapshot: latest,
            unit: widget.lengthUnit,
            labels: guideLabels,
            onTapField: widget.onLog,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.measurementsTapToLogHint,
          style: const TextStyle(color: GymColors.textoTenue, fontSize: 13),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () => widget.onLog(null),
          icon: const Icon(Icons.add),
          label: Text(l10n.measurementsLogAction),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            textStyle: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
        ),
        if (distinctDays < 2) ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: widget.onCompare,
            icon: const Icon(Icons.compare_arrows),
            label: Text(l10n.measurementsCompareAction),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
          ),
        ],
      ],
    );
  }
}

class _WeightMiniChart extends StatelessWidget {
  const _WeightMiniChart({required this.points, required this.unit});

  final List<({DateTime day, double weightKg})> points;
  final WeightUnit unit;

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) {
      return Center(
        child: Container(
          height: 2,
          color: GymColors.tarjeta2,
        ),
      );
    }

    final t0 = points.first.day;
    final spots = [
      for (final p in points)
        FlSpot(daysBetween(t0, p.day).toDouble(), fromKg(p.weightKg, unit)),
    ];
    final minY = spots.map((s) => s.y).reduce((a, b) => a < b ? a : b);
    final maxY = spots.map((s) => s.y).reduce((a, b) => a > b ? a : b);
    final padY = (maxY - minY).abs() < 0.5 ? 2.0 : (maxY - minY) * 0.25;

    return LineChart(
      LineChartData(
        minY: (minY - padY).clamp(0, double.infinity),
        maxY: maxY + padY,
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: ((maxY - minY) + 2 * padY) / 2,
          getDrawingHorizontalLine: (_) =>
              const FlLine(color: GymColors.tarjeta2, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: const FlTitlesData(
          topTitles: AxisTitles(),
          rightTitles: AxisTitles(),
          leftTitles: AxisTitles(),
          bottomTitles: AxisTitles(),
        ),
        lineTouchData: const LineTouchData(enabled: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: false,
            color: GymColors.acento,
            barWidth: 3,
            dotData: FlDotData(
              show: true,
              checkToShowDot: (spot, _) => spot == spots.last,
              getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                radius: 4.5,
                color: GymColors.acento,
                strokeWidth: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
