import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../data/database.dart';
import '../../theme.dart';
import '../../units.dart';
import 'sets.dart';
import 'widgets.dart';
import 'workout_scope.dart';
import 'workout_store.dart';

/// Fila editable; [id] es la serie ya guardada en SQLite.
class _Row {
  _Row(this.id, String reps, String weight, this.kept)
    : reps = TextEditingController(text: reps),
      weight = TextEditingController(text: weight),
      keptText = weight;
  int? id; // null = aún sin guardar (fila precargada)
  final TextEditingController reps;
  final TextEditingController weight;

  /// Peso original sin tocar: se conserva tal cual para no derivar al
  /// convertir entre unidades.
  EnteredWeight? kept;
  String keptText;
  bool error = false;
}

class SeriesScreen extends StatefulWidget {
  const SeriesScreen({
    super.key,
    required this.workoutId,
    required this.workoutExerciseId,
  });
  final int workoutId;
  final int workoutExerciseId;

  @override
  State<SeriesScreen> createState() => _SeriesScreenState();
}

class _SeriesScreenState extends State<SeriesScreen> {
  SessionItem? _item;
  WeightUnit _unit = WeightUnit.kg;
  bool _loaded = false;
  bool _same = false; // modo "Igual para todas"
  final _rows = <_Row>[];
  final _n = TextEditingController();
  final _reps = TextEditingController();
  final _weight = TextEditingController();
  String _defaultWeight = ''; // sin historial: el usuario debe indicarlo

  WorkoutStore get _store => WorkoutScope.of(context).store;
  bool get _hasWeight => _item!.exercise.kind != ExerciseKind.bodyweight;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      _load();
    }
  }

  @override
  void dispose() {
    for (final r in _rows) {
      r.reps.dispose();
      r.weight.dispose();
    }
    _n.dispose();
    _reps.dispose();
    _weight.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final w = (await _store.workout(widget.workoutId))!;
    _unit = (await _store.gyms.byId(w.gymId))!.unit;
    final item = (await _store.items(widget.workoutId))
        .firstWhere((i) => i.entry.id == widget.workoutExerciseId);
    // Último peso usado en otro entrenamiento, convertido a esta unidad.
    final last = await _store.lastWeighted(item.exercise.id, w.id);
    final lastW = last == null ? null : shownWeight(last, _unit);
    _defaultWeight = lastW == null ? '' : numText(lastW);
    if (!mounted) return;
    setState(() {
      _item = item;
      final first = item.sets.isEmpty ? null : item.sets.first;
      _n.text = '${item.sets.isEmpty ? 3 : item.sets.length}';
      _reps.text = '${first?.reps ?? 10}';
      _weight.text = first == null
          ? _defaultWeight
          : numText(shownWeight(first, _unit) ?? 0);
      if (item.sets.isEmpty) {
        // Como el diseño 06: 3 filas listas; se guardan al ser válidas.
        for (var k = 0; k < 3; k++) {
          _rows.add(_Row(null, '10', _defaultWeight, null));
        }
      } else {
        _loadRows(item.sets);
      }
    });
  }

  _Row _rowOf(SetEntry s) {
    final sw = shownWeight(s, _unit);
    return _Row(
      s.id,
      '${s.reps}',
      sw == null ? '' : numText(sw),
      s.enteredWeight == null
          ? null
          : EnteredWeight(s.enteredWeight!, s.enteredUnit!),
    );
  }

  void _loadRows(List<SetEntry> sets) {
    for (final r in _rows) {
      r.reps.dispose();
      r.weight.dispose();
    }
    _rows
      ..clear()
      ..addAll(sets.map(_rowOf));
  }

  /// Cambia de modo sin perder series: de "Igual" a filas genera las N
  /// filas; de filas a "Igual" toma cantidad y valores de la primera.
  Future<void> _setMode(bool same) async {
    if (same == _same) return;
    if (same) {
      setState(() {
        if (_rows.isNotEmpty) {
          _n.text = '${_rows.length}';
          _reps.text = _rows.first.reps.text;
          _weight.text = _rows.first.weight.text;
        }
        _same = true;
      });
      return;
    }
    final n = _nVal, reps = parseReps(_reps.text);
    final w = parseWeight(_weight.text, _unit);
    if (n == null || reps == null || (_hasWeight && w == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Revisa los valores: $_limitsText')),
      );
      return;
    }
    await _store.replaceSets(
      widget.workoutExerciseId,
      n,
      reps,
      _hasWeight ? EnteredWeight(w!, _unit) : null,
    );
    final sets = await _store.sets.of(widget.workoutExerciseId);
    if (!mounted) return;
    setState(() {
      _loadRows(sets);
      _same = false;
    });
  }

  EnteredWeight? _weightFor(_Row r) {
    if (!_hasWeight) return null;
    if (r.kept != null && r.weight.text == r.keptText) return r.kept;
    final v = parseWeight(r.weight.text, _unit);
    return v == null ? null : EnteredWeight(v, _unit);
  }

  /// Guarda la fila al instante si es válida; si no, la marca en rojo.
  Future<void> _saveRow(_Row r) async {
    final reps = parseReps(r.reps.text);
    final w = _weightFor(r);
    final ok = reps != null && (!_hasWeight || w != null);
    // Fila precargada incompleta: se marca recién al guardar el ejercicio.
    if (!ok && r.id == null) return;
    if (ok) {
      r.kept = w;
      r.keptText = r.weight.text;
      if (r.id == null) {
        await _persistNew(r, reps, w);
      } else {
        await _store.updateSet(r.id!, reps, w);
      }
    }
    if (r.error == ok && mounted) setState(() => r.error = !ok);
  }

  /// Guarda una fila precargada en su posición visual.
  Future<void> _persistNew(_Row r, int reps, EnteredWeight? w) async {
    final idx = _rows
        .takeWhile((x) => x != r)
        .where((x) => x.id != null)
        .length;
    r.id = -1; // reserva: evita un 2.º insert mientras se guarda
    r.id = await _store.insertSetAt(widget.workoutExerciseId, idx, reps, w);
  }

  /// Agrega una serie copiando los valores VÁLIDOS de la anterior (o los de
  /// "Igual para todas" si es la primera). Nunca inventa reps ni peso: si lo
  /// que se copiaría no es válido, marca esa fila y no guarda nada.
  bool _addingRow = false; // evita el doble toque en "+ Agregar serie"

  Future<void> _addRow() async {
    if (_addingRow) return;
    setState(() => _addingRow = true);
    try {
      await _addRowUnguarded();
    } finally {
      if (mounted) setState(() => _addingRow = false);
    }
  }

  Future<void> _addRowUnguarded() async {
    final prev = _rows.isEmpty ? null : _rows.last;
    final reps = parseReps(prev?.reps.text ?? _reps.text);
    final EnteredWeight? w;
    if (!_hasWeight) {
      w = null;
    } else if (prev != null) {
      w = _weightFor(prev);
    } else {
      final v = parseWeight(_weight.text, _unit);
      w = v == null ? null : EnteredWeight(v, _unit);
    }
    if (reps == null || (_hasWeight && w == null)) {
      if (prev != null) setState(() => prev.error = true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            prev == null
                ? 'Revisa repeticiones y peso antes de agregar la serie'
                : 'Corrige la serie ${_rows.length} antes de agregar otra',
          ),
        ),
      );
      return;
    }
    final id = await _store.insertSetAt(
      widget.workoutExerciseId,
      _rows.where((x) => x.id != null).length,
      reps,
      w,
    );
    if (!mounted) return;
    setState(
      () => _rows.add(_Row(id, '$reps', w == null ? '' : numText(w.value), w)),
    );
  }

  Future<void> _removeRow(_Row r) async {
    if (r.id != null) await _store.deleteSet(widget.workoutExerciseId, r.id!);
    if (!mounted) return;
    setState(() => _rows.remove(r));
  }

  void _step(TextEditingController c, num delta, {num min = 0, num? max}) {
    final cur = num.tryParse(c.text.replaceAll(',', '.')) ?? 0;
    final v = (cur + delta).clamp(min, max ?? double.infinity);
    setState(() => c.text = numText(v.toDouble()));
  }

  /// Límites de entrada, con el máximo de peso en la unidad del gimnasio.
  String get _limitsText =>
      'series y repeticiones entre 1 y $maxReps, peso mayor que 0 y hasta '
      '${numText(fromKg(maxWeightKg, _unit).floorToDouble())} ${_unit.name}.';

  int? get _nVal {
    final v = int.tryParse(_n.text.trim());
    return v != null && v >= 1 && v <= maxReps ? v : null;
  }

  Future<void> _save() async {
    if (_same) {
      final n = _nVal, reps = parseReps(_reps.text);
      final w = parseWeight(_weight.text, _unit);
      if (n == null || reps == null || (_hasWeight && w == null)) {
        setState(() {});
        return;
      }
      await _store.replaceSets(
        widget.workoutExerciseId,
        n,
        reps,
        _hasWeight ? EnteredWeight(w!, _unit) : null,
      );
    } else {
      // Filas precargadas aún sin guardar: se guardan o se marcan en rojo.
      for (final r in _rows.where((r) => r.id == null)) {
        await _saveRow(r);
      }
      if (_rows.any((r) => r.error)) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Revisa las series en rojo: $_limitsText')),
        );
        return;
      }
    }
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final item = _item;
    if (item == null) return const Scaffold();
    final ex = item.exercise;
    return Scaffold(
      appBar: AppBar(backgroundColor: GymColors.fondo),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(ex.name, style: titleStyle.copyWith(fontSize: 26)),
              Text(exerciseLine(ex), style: mutedStyle),
              const SizedBox(height: 16),
              _modeToggle(),
              const SizedBox(height: 20),
              Expanded(child: _same ? _sameMode() : _perSetMode()),
              PrimaryButton('Guardar ejercicio', onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }

  Widget _modeToggle() => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: GymColors.tarjeta,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(
      children: [
        for (final (label, same) in [
          ('Serie por serie', false),
          ('Igual para todas', true),
        ])
          Expanded(
            child: Semantics(
              button: true,
              selected: _same == same,
              excludeSemantics: true,
              label: label,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => _setMode(same),
                child: Container(
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _same == same
                        ? GymColors.acento
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _same == same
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
  );

  Widget _perSetMode() => ListView(
    children: [
      Row(
        children: [
          const SizedBox(width: 52, child: Text('Serie', style: mutedStyle)),
          const SizedBox(width: 8),
          const Expanded(child: Text('Reps', style: mutedStyle)),
          if (_hasWeight) ...[
            const SizedBox(width: 8),
            Expanded(child: Text('Peso (${_unit.name})', style: mutedStyle)),
          ],
          const SizedBox(width: 48),
        ],
      ),
      const SizedBox(height: 8),
      for (var i = 0; i < _rows.length; i++) _rowTile(i, _rows[i]),
      if (_rows.any((r) => r.error))
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            'Revisa las series en rojo: $_limitsText',
            style: const TextStyle(color: Colors.redAccent, fontSize: 14),
          ),
        ),
      const SizedBox(height: 12),
      OutlineAccentButton(
        '+ Agregar serie',
        onPressed: _addingRow ? null : _addRow,
      ),
      const SizedBox(height: 16),
      const Text(
        'Tip: usa "Igual para todas" para llenar todas las series con '
        'las mismas reps y peso en un paso.',
        style: mutedStyle,
      ),
    ],
  );

  Widget _rowTile(int i, _Row r) => Padding(
    key: ObjectKey(r),
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Container(
          width: 52,
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: GymColors.tarjeta,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            '${i + 1}',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: GymColors.acento,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _field(
            r.reps,
            'Repeticiones de la serie ${i + 1}',
            r.error,
            false,
            () => _saveRow(r),
          ),
        ),
        if (_hasWeight) ...[
          const SizedBox(width: 8),
          Expanded(
            child: _field(
              r.weight,
              'Peso de la serie ${i + 1}',
              r.error,
              true,
              () => _saveRow(r),
            ),
          ),
        ],
        IconButton(
          tooltip: 'Quitar serie ${i + 1}',
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          icon: const Icon(Icons.close, color: GymColors.textoTenue),
          onPressed: () => _removeRow(r),
        ),
      ],
    ),
  );

  static OutlineInputBorder _border(Color c) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: c, width: 2),
  );

  Widget _field(
    TextEditingController c,
    String label,
    bool error,
    bool decimal,
    VoidCallback onChanged,
  ) => TextField(
    controller: c,
    textAlign: TextAlign.center,
    keyboardType: TextInputType.numberWithOptions(decimal: decimal),
    inputFormatters: [
      decimal
          ? const DecimalInputFormatter()
          : FilteringTextInputFormatter.digitsOnly,
    ],
    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
    onTap: () => selectAll(c),
    onChanged: (_) => onChanged(),
    decoration: InputDecoration(
      semanticCounterText: label,
      hintText: label,
      hintStyle: const TextStyle(fontSize: 0),
      filled: true,
      fillColor: error ? const Color(0xFF3A1A1A) : GymColors.tarjeta2,
      errorText: error ? '' : null,
      errorStyle: const TextStyle(height: 0, fontSize: 0),
      contentPadding: const EdgeInsets.symmetric(vertical: 16),
      border: _border(Colors.transparent),
      enabledBorder: _border(error ? Colors.redAccent : Colors.transparent),
      focusedBorder: _border(error ? Colors.redAccent : GymColors.acento),
      errorBorder: _border(Colors.redAccent),
      focusedErrorBorder: _border(Colors.redAccent),
    ),
  );

  Widget _sameMode() {
    final n = _nVal, reps = parseReps(_reps.text);
    final w = parseWeight(_weight.text, _unit);
    final valid = n != null && reps != null && (!_hasWeight || w != null);
    final summary = !valid
        ? 'Revisa los valores: $_limitsText'
        : 'Se registrarán $n ${n == 1 ? 'serie' : 'series'} de $reps '
              '${reps == 1 ? 'repetición' : 'repeticiones'}'
              '${_hasWeight ? ' con ${numText(w!)} ${_unit.name}' : ''}. '
              'Después puedes editar cada serie.';
    return ListView(
      children: [
        _stepper('Series', _n, 1, 1, maxReps, n == null),
        const SizedBox(height: 12),
        _stepper('Repeticiones', _reps, 1, 1, maxReps, reps == null),
        if (_hasWeight) ...[
          const SizedBox(height: 12),
          _stepper(
            'Peso (${_unit.name})',
            _weight,
            2.5,
            0,
            fromKg(maxWeightKg, _unit),
            w == null,
          ),
        ],
        const SizedBox(height: 16),
        Text(summary, style: mutedStyle),
      ],
    );
  }

  Widget _stepper(
    String label,
    TextEditingController c,
    num step,
    num min,
    num max,
    bool error,
  ) => GymCard(
    padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: GymColors.texto,
            ),
          ),
        ),
        _roundButton(
          Icons.remove,
          'Menos $label',
          GymColors.tarjeta2,
          GymColors.texto,
          () => _step(c, -step, min: min, max: max),
        ),
        SizedBox(
          width: 84,
          child: TextField(
            controller: c,
            textAlign: TextAlign.center,
            keyboardType: TextInputType.numberWithOptions(
              decimal: step is double,
            ),
            inputFormatters: [
              step is double
                  ? const DecimalInputFormatter()
                  : FilteringTextInputFormatter.digitsOnly,
            ],
            onTap: () => selectAll(c),
            onChanged: (_) => setState(() {}),
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: error ? Colors.redAccent : GymColors.texto,
            ),
            decoration: InputDecoration(
              hintText: label,
              hintStyle: const TextStyle(fontSize: 0),
              border: InputBorder.none,
            ),
          ),
        ),
        _roundButton(
          Icons.add,
          'Más $label',
          GymColors.acento,
          GymColors.sobreAcento,
          () => _step(c, step, min: min, max: max),
        ),
      ],
    ),
  );

  Widget _roundButton(
    IconData icon,
    String label,
    Color bg,
    Color fg,
    VoidCallback onTap,
  ) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: Material(
      color: bg,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(width: 48, height: 48, child: Icon(icon, color: fg)),
      ),
    ),
  );
}
