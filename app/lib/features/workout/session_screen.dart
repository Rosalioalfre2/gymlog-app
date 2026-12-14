import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/database.dart';
import '../../theme.dart';
import '../../units.dart';
import 'sets.dart';
import 'widgets.dart';
import 'workout_scope.dart';
import 'workout_store.dart';

class SessionScreen extends StatefulWidget {
  const SessionScreen({super.key, required this.workoutId});
  final int workoutId;

  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  Workout? _workout;
  Gym? _gym;
  List<SessionItem> _items = [];

  WorkoutStore get _store => WorkoutScope.of(context).store;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_workout == null) _load();
  }

  Future<void> _load() async {
    final w = await _store.workout(widget.workoutId);
    if (w == null) return;
    final g = await _store.gyms.byId(w.gymId);
    final items = await _store.items(w.id);
    if (mounted) {
      setState(() {
        _workout = w;
        _gym = g;
        _items = items;
      });
    }
  }

  Future<void> _refresh() async {
    final items = await _store.items(widget.workoutId);
    if (mounted) setState(() => _items = items);
  }

  bool _adding = false; // evita el doble toque en "+ Agregar ejercicio"

  Future<void> _add() async {
    if (_adding) return;
    setState(() => _adding = true);
    try {
      final ex = await WorkoutScope.of(context).pickExercise(context);
      if (ex == null || !mounted) return;
      final weId = await _store.addExercise(widget.workoutId, ex.id);
      if (!mounted) return;
      await context.push('/entreno/${widget.workoutId}/series/$weId');
      _refresh();
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  Future<void> _finish() async {
    final empty = _items.isEmpty;
    final sets = _items.fold<int>(0, (a, i) => a + i.sets.length);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('¿Terminar entrenamiento?'),
        content: Text(
          empty
              ? 'No tiene ejercicios: se descartará.'
              : 'Se guardará con ${_items.length} '
                    '${_items.length == 1 ? 'ejercicio' : 'ejercicios'} y '
                    '$sets ${sets == 1 ? 'serie' : 'series'}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(empty ? 'Descartar' : 'Terminar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _store.finish(widget.workoutId);
    if (mounted) context.go('/inicio');
  }

  Future<void> _reorder(int from, int to) async {
    final ids = [for (final i in _items) i.entry.id];
    ids.insert(to, ids.removeAt(from));
    await _store.reorder(ids);
    _refresh();
  }

  Future<void> _remove(SessionItem i) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('¿Quitar ${i.exercise.name}?'),
        content: const Text('Se borrarán sus series.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Quitar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _store.removeExercise(widget.workoutId, i.entry.id);
    _refresh();
  }

  Widget _header() {
    final w = _workout;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Entrenamiento', style: titleStyle),
        if (w != null)
          Text(
            '${relativeDay(w.date, DateTime.now())} · '
            '${slotLabels[w.timeSlot]!.$1} · ${_gym?.name ?? ''}',
            style: mutedStyle,
          ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _empty() => const Padding(
    padding: EdgeInsets.symmetric(vertical: 24),
    child: Text(
      'Agrega tu primer ejercicio',
      textAlign: TextAlign.center,
      style: mutedStyle,
    ),
  );

  Widget _buttons() => Column(
    children: [
      OutlineAccentButton(
        '+ Agregar ejercicio',
        onPressed: _adding ? null : _add,
      ),
      const SizedBox(height: 16),
      PrimaryButton('Terminar entrenamiento', onPressed: _finish),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final unit = _gym?.unit ?? WeightUnit.kg;
    // En horizontal los botones fijos taparían la lista: pasan al scroll.
    final compact = MediaQuery.sizeOf(context).height < 500;
    final list = ReorderableListView.builder(
      buildDefaultDragHandles: false,
      itemCount: _items.length,
      onReorderItem: _reorder,
      header: compact ? _header() : null,
      footer: compact
          ? Column(
              children: [
                if (_items.isEmpty) _empty(),
                const SizedBox(height: 12),
                _buttons(),
              ],
            )
          : (_items.isEmpty ? _empty() : null),
      itemBuilder: (c, idx) => _tile(_items[idx], idx, unit),
    );
    return Scaffold(
      appBar: AppBar(
        backgroundColor: GymColors.fondo,
        leading: BackButton(onPressed: () => context.go('/inicio')),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: compact
              ? list
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _header(),
                    Expanded(child: list),
                    const SizedBox(height: 12),
                    _buttons(),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _tile(SessionItem i, int idx, WeightUnit unit) {
    final ex = i.exercise;
    return Padding(
      key: ValueKey(i.entry.id),
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: GymColors.tarjeta,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () async {
            await context.push(
              '/entreno/${widget.workoutId}/series/${i.entry.id}',
            );
            _refresh();
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ex.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: GymColors.texto,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        exerciseLine(ex),
                        style: const TextStyle(
                          fontSize: 12,
                          color: GymColors.textoTenue,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        summarizeSets(i.sets, unit),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: GymColors.acento,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  children: [
                    IconButton(
                      tooltip: 'Quitar ${ex.name}',
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      icon: const Icon(
                        Icons.delete_outline,
                        color: GymColors.textoTenue,
                      ),
                      onPressed: () => _remove(i),
                    ),
                  ],
                ),
                ReorderableDragStartListener(
                  index: idx,
                  child: Semantics(
                    label: 'Reordenar ${ex.name}',
                    child: const SizedBox(
                      width: 48,
                      height: 48,
                      child: Icon(
                        Icons.drag_handle,
                        color: GymColors.textoTenue,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
