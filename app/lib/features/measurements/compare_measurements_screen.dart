import 'package:flutter/material.dart';

import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../l10n/l10n.dart';
import '../../theme.dart';
import '../../units.dart';
import '../settings/app_scope.dart';
import 'body_model_painter.dart';
import 'measurements_logic.dart';

/// Pantalla de comparación y animación del modelo corporal entre fechas
/// (pantalla de referencia 20).
class CompareMeasurementsScreen extends StatefulWidget {
  const CompareMeasurementsScreen({super.key, this.now});

  final DateTime? now;

  @override
  State<CompareMeasurementsScreen> createState() =>
      _CompareMeasurementsScreenState();
}

class _CompareMeasurementsScreenState extends State<CompareMeasurementsScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  List<BodyMeasurement>? _rows;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3500),
      value: 1.0,
    )..addListener(() => setState(() {}));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final db = AppScope.of(context).db;
    final rows = await BodyMeasurementRepository(db).allAscending();
    if (mounted) {
      setState(() => _rows = rows);
    }
  }

  void _togglePlay() {
    if (_controller.isAnimating) {
      _controller.stop();
      setState(() {});
      return;
    }
    if (_controller.value >= 0.999) {
      _controller.value = 0.0;
    }
    _controller.forward();
  }

  String _summaryLine(
    BodySnapshot initial,
    BodySnapshot current,
    WeightUnit weightUnit,
    MeasurementUnit lengthUnit,
    AppLocalizations l10n,
  ) {
    final candidates = [
      (MeasurementField.waist, l10n.measurementsFieldWaist),
      (MeasurementField.weight, l10n.measurementsFieldWeight),
      (MeasurementField.chest, l10n.measurementsFieldChest),
      (MeasurementField.hip, l10n.measurementsFieldHip),
      (MeasurementField.arm, l10n.measurementsFieldArm),
      (MeasurementField.thigh, l10n.measurementsFieldThigh),
    ];
    for (final (field, label) in candidates) {
      final a = initial.valueFor(field);
      final b = current.valueFor(field);
      if (a != null && b != null) {
        if (field == MeasurementField.weight) {
          final aStr = formatCompactNumber(fromKg(a, weightUnit), decimals: 1);
          final bStr = formatWeight(b, weightUnit);
          return '$label  $aStr → $bStr';
        }
        final aStr = formatCompactNumber(fromCm(a, lengthUnit), decimals: 1);
        final bStr = formatLength(b, lengthUnit);
        return '$label  $aStr → $bStr';
      }
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = langOf(context);
    final prefs = AppScope.of(context).prefs;
    final now = widget.now ?? DateTime.now();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: GymColors.fondo,
        title: Text(
          l10n.measurementsCompareTitle,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: _rows == null
            ? const Center(child: CircularProgressIndicator())
            : ListenableBuilder(
                listenable: prefs,
                builder: (context, _) {
                  final filled = fillWithLastKnown(_rows!);
                  if (filled.length < 2) {
                    return Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: GymColors.tarjeta,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            l10n.measurementsCompareNeedTwo,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: GymColors.textoTenue,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                    );
                  }

                  final first = filled.first;
                  final last = filled.last;
                  final current = snapshotAtProgress(
                    _rows!,
                    _controller.value,
                    fallbackDay: now,
                  );

                  final startLabel = shortMeasurementDate(first.day, lang);
                  final endLabel = shortMeasurementDate(
                    last.day,
                    lang,
                    now: now,
                    useTodayLabel: true,
                  );
                  final currentLabel = shortMeasurementDate(
                    current.day,
                    lang,
                    now: now,
                    useTodayLabel: true,
                  );
                  final summary = _summaryLine(
                    first,
                    current,
                    prefs.preferredUnit,
                    prefs.measurementUnit,
                    l10n,
                  );

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                    children: [
                      Text(
                        l10n.measurementsCompareSubtitle(startLabel, endLabel),
                        style: const TextStyle(
                          color: GymColors.textoTenue,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
                        decoration: BoxDecoration(
                          color: GymColors.tarjeta,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    startLabel,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: GymColors.textoTenue,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 36),
                                Expanded(
                                  child: Text(
                                    currentLabel,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: GymColors.acento,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              height: 280,
                              child: Row(
                                children: [
                                  Expanded(
                                    child: CustomPaint(
                                      size: Size.infinite,
                                      painter: BodyModelPainter(
                                        snapshot: first,
                                        unit: prefs.measurementUnit,
                                        showGuides: false,
                                        silhouetteColor: const Color(
                                          0xFF45505C,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(
                                    width: 36,
                                    child: Icon(
                                      Icons.arrow_forward,
                                      color: GymColors.acento,
                                      size: 26,
                                    ),
                                  ),
                                  Expanded(
                                    child: CustomPaint(
                                      size: Size.infinite,
                                      painter: BodyModelPainter(
                                        snapshot: current,
                                        unit: prefs.measurementUnit,
                                        showGuides: false,
                                        silhouetteColor: const Color(
                                          0xFF7B9053,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (summary.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Text(
                                summary,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: GymColors.texto,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      Text(
                        l10n.measurementsTimelineLabel,
                        style: const TextStyle(
                          color: GymColors.textoTenue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          activeTrackColor: GymColors.acento,
                          inactiveTrackColor: GymColors.tarjeta2,
                          thumbColor: GymColors.acento,
                        ),
                        child: Slider(
                          value: _controller.value,
                          onChanged: (v) {
                            if (_controller.isAnimating) {
                              _controller.stop();
                            }
                            _controller.value = v;
                          },
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            startLabel,
                            style: const TextStyle(
                              color: GymColors.textoTenue,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            endLabel,
                            style: const TextStyle(
                              color: GymColors.textoTenue,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Center(
                        child: Semantics(
                          button: true,
                          label: _controller.isAnimating
                              ? l10n.measurementsPauseSemantic
                              : l10n.measurementsPlaySemantic,
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: _togglePlay,
                            child: Container(
                              width: 64,
                              height: 64,
                              decoration: const BoxDecoration(
                                color: GymColors.acento,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                _controller.isAnimating
                                    ? Icons.pause
                                    : Icons.play_arrow,
                                color: GymColors.sobreAcento,
                                size: 34,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        l10n.measurementsCompareHint,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: GymColors.textoTenue,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  );
                },
              ),
      ),
    );
  }
}
