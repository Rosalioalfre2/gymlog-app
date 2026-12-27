import 'package:flutter/material.dart';

import '../../data/database.dart';
import '../../l10n/l10n.dart';
import '../../theme.dart';
import '../catalog/catalog_data.dart';
import '../catalog/catalog_screen.dart' show ExerciseThumb;
import 'sets.dart';
import 'widgets.dart';
import 'workout_scope.dart';

/// Crea o edita una rutina. Se cierra con el id guardado, o null si se canceló
/// o se eliminó.
class RoutineScreen extends StatefulWidget {
  const RoutineScreen({
    super.key,
    this.id,
    this.name = '',
    this.exercises = const [],
  });

  final int? id;
  final String name;
  final List<Exercise> exercises;

  @override
  State<RoutineScreen> createState() => _RoutineScreenState();
}

class _RoutineScreenState extends State<RoutineScreen> {
  late final _name = TextEditingController(text: widget.name);
  late final List<Exercise> _exercises = [...widget.exercises];
  bool _busy = false; // evita dobles toques

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _once(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _add() => _once(() async {
    final ex = await WorkoutScope.of(context).pickExercise(context);
    if (ex != null && mounted) setState(() => _exercises.add(ex));
  });

  Future<void> _save() => _once(() async {
    final store = WorkoutScope.of(context).store;
    final name = _name.text.trim();
    final taken = (await store.routines()).any(
      (r) => r.routine.id != widget.id && fold(r.routine.name) == fold(name),
    );
    if (!mounted) return;
    if (taken) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10nOf(context).routineNameTaken)));
      return;
    }
    final id = await store.saveRoutine(name, [
      for (final e in _exercises) e.id,
    ], id: widget.id);
    if (mounted) Navigator.of(context).pop(id);
  });

  Future<void> _delete() => _once(() async {
    final l10n = l10nOf(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l10n.deleteRoutineTitle(widget.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await WorkoutScope.of(context).store.deleteRoutine(widget.id!);
    if (mounted) Navigator.of(context).pop();
  });

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = langOf(context);
    final ready = _name.text.trim().isNotEmpty && _exercises.isNotEmpty;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: GymColors.fondo,
        title: Text(widget.id == null ? l10n.newRoutine : l10n.editRoutine),
        actions: [
          if (widget.id != null)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: l10n.deleteRoutine,
              onPressed: _delete,
            ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            children: [
              TextField(
                controller: _name,
                textCapitalization: TextCapitalization.sentences,
                maxLength: 40,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: l10n.routineNameLabel,
                  counterText: '',
                  filled: true,
                  fillColor: GymColors.tarjeta,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ReorderableListView.builder(
                  buildDefaultDragHandles: false,
                  itemCount: _exercises.length,
                  onReorderItem: (from, to) => setState(
                    () => _exercises.insert(to, _exercises.removeAt(from)),
                  ),
                  itemBuilder: (_, i) => _tile(i, l10n, lang),
                ),
              ),
              const SizedBox(height: 12),
              OutlineAccentButton(
                l10n.addExerciseButton,
                onPressed: _busy ? null : _add,
              ),
              const SizedBox(height: 12),
              PrimaryButton(
                l10n.saveRoutine,
                onPressed: ready && !_busy ? _save : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tile(int i, AppLocalizations l10n, String lang) {
    final ex = _exercises[i];
    final name = exerciseDisplayName(ex, lang: lang);
    return Padding(
      key: ObjectKey((i, ex.id)),
      padding: const EdgeInsets.only(bottom: 8),
      child: GymCard(
        padding: const EdgeInsets.fromLTRB(8, 8, 0, 8),
        child: Row(
          children: [
            ExcludeSemantics(child: ExerciseThumb(ex, size: 48)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: GymColors.texto,
                    ),
                  ),
                  Text(
                    exerciseLine(ex, lang: lang),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: GymColors.textoTenue,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, color: GymColors.textoTenue),
              tooltip: l10n.removeFromRoutine(name),
              onPressed: () => setState(() => _exercises.removeAt(i)),
            ),
            ReorderableDragStartListener(
              index: i,
              child: Semantics(
                label: l10n.reorderExerciseSemantic(name),
                child: const SizedBox(
                  width: 48,
                  height: 48,
                  child: Icon(Icons.drag_handle, color: GymColors.textoTenue),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
