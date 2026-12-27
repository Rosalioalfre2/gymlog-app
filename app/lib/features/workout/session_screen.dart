import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/database.dart';
import '../../l10n/l10n.dart';
import '../../theme.dart';
import '../../units.dart';
import '../catalog/catalog_data.dart';
import 'change_exercise_flow.dart';
import 'rest_timer.dart';
import 'routine_screen.dart';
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
    final l10n = l10nOf(context);
    final empty = _items.isEmpty;
    final sets = _items.fold<int>(0, (a, i) => a + i.sets.length);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l10n.finishWorkoutDialogTitle),
        content: Text(
          empty
              ? l10n.finishWorkoutEmptyBody
              : l10n.finishWorkoutSummaryBody(
                  l10n.exerciseCount(_items.length),
                  l10n.setCount(sets),
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(empty ? l10n.discard : l10n.finish),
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

  Future<void> _openMenu(SessionItem i, WeightUnit unit) async {
    final action = await showExerciseMenuSheet(context, i);
    if (action == null || !mounted) return;
    switch (action) {
      case ExerciseMenuAction.change:
        final changed = await runChangeExerciseFlow(
          context,
          store: _store,
          workoutId: widget.workoutId,
          item: i,
          unit: unit,
          pickExercise: WorkoutScope.of(context).pickExercise,
        );
        if (changed != null && mounted) await _refresh();
      case ExerciseMenuAction.note:
        final saved = await showExerciseNoteDialog(
          context,
          store: _store,
          item: i,
        );
        if (saved && mounted) await _refresh();
      case ExerciseMenuAction.remove:
        await _remove(i);
    }
  }

  Future<void> _remove(SessionItem i) async {
    final l10n = l10nOf(context);
    final displayName = exerciseDisplayName(i.exercise, lang: langOf(context));
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l10n.removeExerciseTitle(displayName)),
        content: Text(l10n.removeExerciseBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(l10n.remove),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _store.removeExercise(widget.workoutId, i.entry.id);
    _refresh();
  }

  Widget _header(AppLocalizations l10n, String lang) {
    final w = _workout;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.workoutTitle, style: titleStyle),
        if (w != null)
          Text(
            '${relativeDay(w.date, DateTime.now(), lang: lang)} · '
            '${slotLabelFor(w.timeSlot, lang: lang).$1} · ${_gym?.name ?? ''}',
            style: mutedStyle,
          ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _empty(AppLocalizations l10n) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Text(
      l10n.addFirstExercise,
      textAlign: TextAlign.center,
      style: mutedStyle,
    ),
  );

  Widget _buttons(AppLocalizations l10n) => Column(
    children: [
      OutlineAccentButton(
        l10n.addExerciseButton,
        onPressed: _adding ? null : _add,
      ),
      const SizedBox(height: 16),
      PrimaryButton(l10n.finishWorkoutButton, onPressed: _finish),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = langOf(context);
    final unit = _gym?.unit ?? WeightUnit.kg;
    // En horizontal los botones fijos taparían la lista: pasan al scroll.
    final compact = MediaQuery.sizeOf(context).height < 500;
    final list = ReorderableListView.builder(
      buildDefaultDragHandles: false,
      itemCount: _items.length,
      onReorderItem: _reorder,
      header: compact ? _header(l10n, lang) : null,
      footer: compact
          ? Column(
              children: [
                if (_items.isEmpty) _empty(l10n),
                const SizedBox(height: 12),
                _buttons(l10n),
              ],
            )
          : (_items.isEmpty ? _empty(l10n) : null),
      itemBuilder: (c, idx) => _tile(_items[idx], idx, unit, l10n, lang),
    );
    return Scaffold(
      appBar: AppBar(
        backgroundColor: GymColors.fondo,
        leading: BackButton(onPressed: () => context.go('/inicio')),
        actions: [
          if (_items.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.bookmark_add_outlined),
              tooltip: l10n.saveAsRoutine,
              onPressed: () => Navigator.of(context, rootNavigator: true).push(
                MaterialPageRoute<void>(
                  builder: (_) => RoutineScreen(
                    exercises: [for (final i in _items) i.exercise],
                  ),
                ),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.timer_outlined),
            tooltip: l10n.restTimerTitle,
            onPressed: () => showRestTimer(context),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: compact
              ? list
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _header(l10n, lang),
                    Expanded(child: list),
                    const SizedBox(height: 12),
                    _buttons(l10n),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _tile(
    SessionItem i,
    int idx,
    WeightUnit unit,
    AppLocalizations l10n,
    String lang,
  ) {
    final ex = i.exercise;
    final displayName = exerciseDisplayName(ex, lang: lang);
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
                        displayName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: GymColors.texto,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        exerciseLine(ex, lang: lang),
                        style: const TextStyle(
                          fontSize: 12,
                          color: GymColors.textoTenue,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        summarizeSets(i.sets, unit, lang: lang),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: GymColors.acento,
                        ),
                      ),
                      if (i.entry.notes != null &&
                          i.entry.notes!.trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          i.entry.notes!.trim(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: GymColors.textoTenue,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Column(
                  children: [
                    IconButton(
                      tooltip: l10n.exerciseMenuTooltip(displayName),
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      icon: const Icon(
                        Icons.more_vert,
                        color: GymColors.textoTenue,
                      ),
                      onPressed: () => _openMenu(i, unit),
                    ),
                  ],
                ),
                ReorderableDragStartListener(
                  index: idx,
                  child: Semantics(
                    label: l10n.reorderExerciseSemantic(displayName),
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
