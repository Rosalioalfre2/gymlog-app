import 'package:flutter/material.dart';

import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../l10n/l10n.dart';
import '../../theme.dart';
import '../../units.dart';
import '../settings/app_scope.dart';
import 'measurements_logic.dart';

/// Pantalla para registrar nuevas medidas corporales (pantalla de referencia 21).
class LogMeasurementScreen extends StatefulWidget {
  const LogMeasurementScreen({super.key, this.initialField, this.now});

  final MeasurementField? initialField;
  final DateTime? now;

  @override
  State<LogMeasurementScreen> createState() => _LogMeasurementScreenState();
}

class _LogMeasurementScreenState extends State<LogMeasurementScreen> {
  final _controllers = <MeasurementField, TextEditingController>{
    for (final f in MeasurementField.values) f: TextEditingController(),
  };
  final _focusNodes = <MeasurementField, FocusNode>{
    for (final f in MeasurementField.values) f: FocusNode(),
  };

  late DateTime _selectedDay;
  List<BodyMeasurement> _allRows = const [];
  BodySnapshot? _previous;
  bool _loaded = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final n = widget.now ?? DateTime.now();
    _selectedDay = DateTime(n.year, n.month, n.day);
    for (final c in _controllers.values) {
      c.addListener(_onInputChanged);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    _loadData();
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.removeListener(_onInputChanged);
      c.dispose();
    }
    for (final f in _focusNodes.values) {
      f.dispose();
    }
    super.dispose();
  }

  void _onInputChanged() {
    if (_error != null) {
      setState(() => _error = null);
    } else {
      setState(() {});
    }
  }

  Future<void> _loadData() async {
    final db = AppScope.of(context).db;
    final rows = await BodyMeasurementRepository(db).allAscending();
    if (!mounted) return;
    _allRows = rows;
    _syncForDay(_selectedDay);
    if (widget.initialField != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _focusNodes[widget.initialField!]?.requestFocus();
        }
      });
    }
  }

  void _syncForDay(DateTime day) {
    final prefs = AppScope.of(context).prefs;
    final norm = BodyMeasurementRepository.normalizeDay(day);
    final existing = _allRows.cast<BodyMeasurement?>().lastWhere(
      (r) =>
          r != null &&
          BodyMeasurementRepository.normalizeDay(r.day) == norm,
      orElse: () => null,
    );
    final prev = previousKnownBefore(_allRows, norm);

    void setField(MeasurementField field, double? canonical) {
      if (canonical == null) {
        _controllers[field]!.text = '';
        return;
      }
      final v = field == MeasurementField.weight
          ? fromKg(canonical, prefs.preferredUnit)
          : fromCm(canonical, prefs.measurementUnit);
      _controllers[field]!.text = formatCompactNumber(v, decimals: 1);
    }

    if (existing != null) {
      // Si la unidad coincide con la ingresada, respeta el valor ingresado exacto.
      if (existing.enteredWeight != null &&
          existing.enteredWeightUnit == prefs.preferredUnit) {
        _controllers[MeasurementField.weight]!.text = formatCompactNumber(
          existing.enteredWeight!,
          decimals: 2,
        );
      } else {
        setField(MeasurementField.weight, existing.weightKg);
      }

      final sameLengthUnit =
          existing.enteredLengthUnit == prefs.measurementUnit;
      void setLen(MeasurementField f, double? entered, double? cm) {
        if (sameLengthUnit && entered != null) {
          _controllers[f]!.text = formatCompactNumber(entered, decimals: 2);
        } else {
          setField(f, cm);
        }
      }

      setLen(MeasurementField.waist, existing.enteredWaist, existing.waistCm);
      setLen(MeasurementField.chest, existing.enteredChest, existing.chestCm);
      setLen(MeasurementField.arm, existing.enteredArm, existing.armCm);
      setLen(
        MeasurementField.stomach,
        existing.enteredStomach,
        existing.stomachCm,
      );
      setLen(MeasurementField.hip, existing.enteredHip, existing.hipCm);
      setLen(MeasurementField.thigh, existing.enteredThigh, existing.thighCm);
      setLen(MeasurementField.calf, existing.enteredCalf, existing.calfCm);
    } else {
      for (final c in _controllers.values) {
        c.text = '';
      }
    }

    setState(() {
      _selectedDay = norm;
      _previous = prev;
    });
  }

  double? _parseField(MeasurementField field) {
    final raw = _controllers[field]!.text.trim().replaceAll(',', '.');
    if (raw.isEmpty) return null;
    final v = double.tryParse(raw);
    if (v == null || v <= 0) return null;
    return v;
  }

  Future<void> _pickDate() async {
    final now = widget.now ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDay,
      firstDate: DateTime(2015),
      lastDate: DateTime(now.year, now.month, now.day),
    );
    if (picked != null && mounted) {
      _syncForDay(picked);
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    final l10n = l10nOf(context);
    final prefs = AppScope.of(context).prefs;
    final wUnit = prefs.preferredUnit;
    final lUnit = prefs.measurementUnit;

    final weightVal = _parseField(MeasurementField.weight);
    final waistVal = _parseField(MeasurementField.waist);
    final chestVal = _parseField(MeasurementField.chest);
    final armVal = _parseField(MeasurementField.arm);
    final stomachVal = _parseField(MeasurementField.stomach);
    final hipVal = _parseField(MeasurementField.hip);
    final thighVal = _parseField(MeasurementField.thigh);
    final calfVal = _parseField(MeasurementField.calf);

    final hasAny =
        weightVal != null ||
        waistVal != null ||
        chestVal != null ||
        armVal != null ||
        stomachVal != null ||
        hipVal != null ||
        thighVal != null ||
        calfVal != null;

    if (!hasAny) {
      setState(() => _error = l10n.measurementsValidationEmpty);
      return;
    }

    setState(() => _saving = true);
    try {
      final db = AppScope.of(context).db;
      await BodyMeasurementRepository(db).saveForDay(
        day: _selectedDay,
        weight: weightVal != null ? EnteredWeight(weightVal, wUnit) : null,
        waist: waistVal != null ? EnteredLength(waistVal, lUnit) : null,
        chest: chestVal != null ? EnteredLength(chestVal, lUnit) : null,
        arm: armVal != null ? EnteredLength(armVal, lUnit) : null,
        stomach: stomachVal != null ? EnteredLength(stomachVal, lUnit) : null,
        hip: hipVal != null ? EnteredLength(hipVal, lUnit) : null,
        thigh: thighVal != null ? EnteredLength(thighVal, lUnit) : null,
        calf: calfVal != null ? EnteredLength(calfVal, lUnit) : null,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.measurementsSavedMessage)));
      Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _fieldLabel(MeasurementField field, AppLocalizations l10n) =>
      switch (field) {
        MeasurementField.weight => l10n.measurementsFieldWeight,
        MeasurementField.waist => l10n.measurementsFieldWaist,
        MeasurementField.chest => l10n.measurementsFieldChest,
        MeasurementField.arm => l10n.measurementsFieldArm,
        MeasurementField.stomach => l10n.measurementsFieldStomach,
        MeasurementField.hip => l10n.measurementsFieldHip,
        MeasurementField.thigh => l10n.measurementsFieldThigh,
        MeasurementField.calf => l10n.measurementsFieldCalf,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = langOf(context);
    final prefs = AppScope.of(context).prefs;
    final now = widget.now ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dateShort = shortMeasurementDate(_selectedDay, lang);
    final dateTitle = _selectedDay == today
        ? l10n.measurementsDateToday(dateShort)
        : dateShort;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: GymColors.fondo,
        title: Text(
          l10n.measurementsNewTitle,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: prefs,
          builder: (context, _) {
            final wUnit = prefs.preferredUnit;
            final lUnit = prefs.measurementUnit;
            return ListView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: _pickDate,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 6,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            dateTitle,
                            style: const TextStyle(
                              color: GymColors.textoTenue,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.calendar_today,
                            size: 16,
                            color: GymColors.textoTenue,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                for (final field in MeasurementField.values) ...[
                  _MeasurementRow(
                    key: ValueKey('field_${field.name}'),
                    label: _fieldLabel(field, l10n),
                    unitLabel: field == MeasurementField.weight
                        ? wUnit.name
                        : lUnit.label,
                    controller: _controllers[field]!,
                    focusNode: _focusNodes[field]!,
                    previousDisplay: _previousDisplayValue(field, wUnit, lUnit),
                    deltaText: _deltaTextFor(field, wUnit, lUnit),
                  ),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 6),
                Text(
                  l10n.measurementsUnitHint(wUnit.name, lUnit.label),
                  style: const TextStyle(
                    color: GymColors.textoTenue,
                    fontSize: 13,
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: Text(l10n.measurementsSaveButton),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  double? _previousDisplayValue(
    MeasurementField field,
    WeightUnit wUnit,
    MeasurementUnit lUnit,
  ) {
    final prevCanonical = _previous?.valueFor(field);
    if (prevCanonical == null) return null;
    return field == MeasurementField.weight
        ? fromKg(prevCanonical, wUnit)
        : fromCm(prevCanonical, lUnit);
  }

  String? _deltaTextFor(
    MeasurementField field,
    WeightUnit wUnit,
    MeasurementUnit lUnit,
  ) {
    final current = _parseField(field);
    final prev = _previousDisplayValue(field, wUnit, lUnit);
    if (current == null || prev == null) return null;
    return formatSignedDelta(current - prev, decimals: 1);
  }
}

class _MeasurementRow extends StatelessWidget {
  const _MeasurementRow({
    super.key,
    required this.label,
    required this.unitLabel,
    required this.controller,
    required this.focusNode,
    required this.previousDisplay,
    required this.deltaText,
  });

  final String label;
  final String unitLabel;
  final TextEditingController controller;
  final FocusNode focusNode;
  final double? previousDisplay;
  final String? deltaText;

  @override
  Widget build(BuildContext context) {
    final hint = previousDisplay == null
        ? '— $unitLabel'
        : '${formatCompactNumber(previousDisplay!, decimals: 1)} $unitLabel';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: GymColors.tarjeta,
        borderRadius: BorderRadius.circular(16),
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
                    color: GymColors.textoTenue,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                TextField(
                  controller: controller,
                  focusNode: focusNode,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: GymColors.texto,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 4),
                    border: InputBorder.none,
                    hintText: hint,
                    hintStyle: const TextStyle(
                      color: GymColors.textoTenue,
                      fontWeight: FontWeight.w500,
                    ),
                    suffixText: controller.text.trim().isEmpty
                        ? null
                        : unitLabel,
                    suffixStyle: const TextStyle(
                      color: GymColors.textoTenue,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (deltaText != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: GymColors.tarjeta2,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                deltaText!,
                style: TextStyle(
                  color: deltaText == '0'
                      ? GymColors.textoTenue
                      : GymColors.acento,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
