import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../l10n/l10n.dart';
import '../../theme.dart';
import '../../units.dart';
import '../settings/app_scope.dart';
import '../workout/workout_scope.dart';
import 'cardio_activities.dart';

/// Figura SVG de una actividad de cardio (alterna frames 0 y 1 si [animate]).
class CardioFigure extends StatefulWidget {
  const CardioFigure({
    super.key,
    required this.activity,
    this.size = 56,
    this.animate = false,
  });

  final CardioActivity activity;
  final double size;
  final bool animate;

  @override
  State<CardioFigure> createState() => _CardioFigureState();
}

class _CardioFigureState extends State<CardioFigure> {
  Timer? _timer;
  int _frame = 0;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void didUpdateWidget(CardioFigure old) {
    super.didUpdateWidget(old);
    if (old.animate != widget.animate) _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = widget.animate
        ? Timer.periodic(
            const Duration(milliseconds: 900),
            (_) => setState(() => _frame = 1 - _frame),
          )
        : null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fallback = Icon(
      widget.activity.icon,
      size: widget.size * 0.5,
      color: GymColors.textoTenue,
    );
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: SvgPicture.asset(
        'assets/figures/${widget.activity.figure}-$_frame.svg',
        key: ValueKey('${widget.activity.figure}-$_frame'),
        width: widget.size,
        height: widget.size,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}

/// Parsea una duración escrita como minutos (`45` -> 2700s), `mm:ss` (`45:30`)
/// o `h:mm:ss` (`1:05:00`). Devuelve null si el formato no es válido.
int? parseDurationSeconds(String raw) {
  final s = raw.trim();
  if (s.isEmpty) return null;
  if (!s.contains(':')) {
    final mins = double.tryParse(s.replaceAll(',', '.'));
    if (mins == null || mins <= 0) return null;
    return (mins * 60).round();
  }
  final parts = s.split(':');
  if (parts.length == 2) {
    final m = int.tryParse(parts[0]);
    final sec = int.tryParse(parts[1]);
    if (m == null || sec == null || m < 0 || sec < 0 || sec >= 60) return null;
    final total = m * 60 + sec;
    return total > 0 ? total : null;
  }
  if (parts.length == 3) {
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final sec = int.tryParse(parts[2]);
    if (h == null ||
        m == null ||
        sec == null ||
        h < 0 ||
        m < 0 ||
        m >= 60 ||
        sec < 0 ||
        sec >= 60) {
      return null;
    }
    final total = h * 3600 + m * 60 + sec;
    return total > 0 ? total : null;
  }
  return null;
}

/// Pantalla 18: Registrar actividad de cardio (ej. Nadar).
class LogActivityScreen extends StatefulWidget {
  const LogActivityScreen({
    super.key,
    required this.db,
    required this.activity,
    this.unit,
    this.today,
  });

  final AppDatabase db;
  final CardioActivity activity;
  final WeightUnit? unit;
  final DateTime? today;

  @override
  State<LogActivityScreen> createState() => _LogActivityScreenState();
}

class _LogActivityScreenState extends State<LogActivityScreen> {
  final _durationCtrl = TextEditingController(text: '30:00');
  final _distanceCtrl = TextEditingController();
  final _lapsCtrl = TextEditingController();
  final _stepsCtrl = TextEditingController();
  final _caloriesCtrl = TextEditingController();
  bool _caloriesEdited = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _syncEstimatedCalories();
  }

  @override
  void dispose() {
    _durationCtrl.dispose();
    _distanceCtrl.dispose();
    _lapsCtrl.dispose();
    _stepsCtrl.dispose();
    _caloriesCtrl.dispose();
    super.dispose();
  }

  WeightUnit _activeUnit(BuildContext context) =>
      widget.unit ??
      AppScope.maybeOf(context)?.prefs.preferredUnit ??
      WeightUnit.kg;

  int? get _durationSec => parseDurationSeconds(_durationCtrl.text);

  double? _distanceMeters(WeightUnit unit) {
    final raw = _distanceCtrl.text.trim().replaceAll(',', '.');
    if (raw.isEmpty) return null;
    final v = double.tryParse(raw);
    if (v == null || v <= 0) return null;
    return toMeters(v, unit);
  }

  void _syncEstimatedCalories() {
    if (_caloriesEdited) return;
    final sec = _durationSec;
    if (sec == null) {
      _caloriesCtrl.text = '';
      return;
    }
    final est = widget.activity.estimateCalories(sec);
    _caloriesCtrl.text = est > 0 ? '$est' : '';
  }

  Future<void> _save() async {
    if (_saving) return;
    final l10n = l10nOf(context);
    final sec = _durationSec;
    if (sec == null || sec <= 0) {
      setState(() => _error = l10n.activityDurationError);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final unit = _activeUnit(context);
      final distanceM = widget.activity.hasDistance
          ? _distanceMeters(unit)
          : null;
      final laps = widget.activity.hasLaps
          ? int.tryParse(_lapsCtrl.text.trim())
          : null;
      final steps = widget.activity.hasSteps
          ? int.tryParse(_stepsCtrl.text.trim())
          : null;
      final calories = int.tryParse(_caloriesCtrl.text.trim());
      final now = widget.today ?? DateTime.now();

      await ActivityLogRepository(widget.db).add(
        day: DateTime(now.year, now.month, now.day),
        activityId: widget.activity.id,
        durationSec: sec,
        distanceM: distanceM,
        laps: laps != null && laps > 0 ? laps : null,
        steps: steps != null && steps > 0 ? steps : null,
        caloriesKcal: calories != null && calories > 0 ? calories : null,
        createdAt: now,
      );
      if (!mounted) return;
      WorkoutScope.maybeOf(context)?.store.notifyChanged();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.activitySavedMessage)),
      );
      Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = langOf(context);
    final unit = _activeUnit(context);
    final a = widget.activity;
    final distUnit = distanceUnitLabel(unit);
    final sec = _durationSec ?? 0;
    final distM = _distanceMeters(unit);
    final paceText = formatPace(sec, distM, unit, per100m: a.pacePer100m);

    final cards = <Widget>[
      _MetricInputCard(
        key: const Key('field_duration'),
        label: l10n.activityDurationLabel,
        controller: _durationCtrl,
        hintText: '45:00',
        keyboardType: TextInputType.datetime,
        onChanged: (_) => setState(_syncEstimatedCalories),
      ),
      if (a.hasDistance)
        _MetricInputCard(
          key: const Key('field_distance'),
          label: l10n.activityDistanceLabel,
          controller: _distanceCtrl,
          hintText: '0.0',
          suffixText: distUnit,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => setState(() {}),
        ),
      if (a.hasLaps)
        _MetricInputCard(
          key: const Key('field_laps'),
          label: l10n.activityLapsLabel,
          controller: _lapsCtrl,
          hintText: '0',
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: (_) => setState(() {}),
        ),
      if (a.hasSteps)
        _MetricInputCard(
          key: const Key('field_steps'),
          label: a.jumpsAsSteps
              ? l10n.activityJumpsLabel
              : l10n.activityStepsLabel,
          controller: _stepsCtrl,
          hintText: '0',
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: (_) => setState(() {}),
        ),
      if (a.hasPace)
        _MetricReadonlyCard(
          key: const Key('field_pace'),
          label: l10n.activityPaceLabel,
          value: paceText,
        ),
    ];

    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
      extendBodyBehindAppBar: true,
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            height: 240,
            color: GymColors.tarjeta,
            alignment: Alignment.center,
            padding: const EdgeInsets.only(top: 32),
            child: CardioFigure(activity: a, size: 172, animate: true),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  a.nameFor(lang),
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${l10n.catalogTabCardio} · ${a.focusFor(lang)}',
                  style: const TextStyle(
                    fontSize: 15,
                    color: GymColors.textoTenue,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  l10n.logActivityTodayTitle,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: GymColors.textoTenue,
                  ),
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < cards.length; i += 2) ...[
                  Row(
                    children: [
                      Expanded(child: cards[i]),
                      const SizedBox(width: 12),
                      if (i + 1 < cards.length)
                        Expanded(child: cards[i + 1])
                      else
                        const Expanded(child: SizedBox.shrink()),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                _CaloriesCard(
                  label: l10n.activityCaloriesLabel,
                  hint: l10n.activityCaloriesHint,
                  controller: _caloriesCtrl,
                  onChanged: (_) => setState(() => _caloriesEdited = true),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Text(
                  l10n.activityCountsAsWorkout,
                  style: const TextStyle(
                    fontSize: 13,
                    color: GymColors.textoTenue,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: GymColors.acento,
                      foregroundColor: GymColors.sobreAcento,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    child: Text(l10n.saveActivityAction),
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

class _MetricInputCard extends StatelessWidget {
  const _MetricInputCard({
    super.key,
    required this.label,
    required this.controller,
    required this.hintText,
    required this.keyboardType,
    required this.onChanged,
    this.suffixText,
    this.inputFormatters,
  });

  final String label;
  final TextEditingController controller;
  final String hintText;
  final String? suffixText;
  final TextInputType keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
    decoration: BoxDecoration(
      color: GymColors.tarjeta,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: GymColors.textoTenue),
        ),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          onChanged: onChanged,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: GymColors.texto,
          ),
          decoration: InputDecoration(
            isDense: true,
            contentPadding: EdgeInsets.zero,
            border: InputBorder.none,
            hintText: hintText,
            hintStyle: const TextStyle(
              color: GymColors.textoTenue,
              fontWeight: FontWeight.w600,
            ),
            suffixText: suffixText,
            suffixStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: GymColors.textoTenue,
            ),
          ),
        ),
      ],
    ),
  );
}

class _MetricReadonlyCard extends StatelessWidget {
  const _MetricReadonlyCard({
    super.key,
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
    decoration: BoxDecoration(
      color: GymColors.tarjeta,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: GymColors.textoTenue),
        ),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: GymColors.acento,
            ),
          ),
        ),
      ],
    ),
  );
}

class _CaloriesCard extends StatelessWidget {
  const _CaloriesCard({
    required this.label,
    required this.hint,
    required this.controller,
    required this.onChanged,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    decoration: BoxDecoration(
      color: GymColors.tarjeta,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  color: GymColors.textoTenue,
                ),
              ),
              const SizedBox(height: 4),
              TextField(
                key: const Key('field_calories'),
                controller: controller,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: onChanged,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: GymColors.texto,
                ),
                decoration: const InputDecoration(
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                  prefixText: '~',
                  prefixStyle: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: GymColors.textoTenue,
                  ),
                  suffixText: ' kcal',
                  suffixStyle: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: GymColors.textoTenue,
                  ),
                ),
              ),
            ],
          ),
        ),
        Text(
          hint,
          style: const TextStyle(fontSize: 12, color: GymColors.textoTenue),
        ),
      ],
    ),
  );
}
