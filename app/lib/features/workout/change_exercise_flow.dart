import 'package:flutter/material.dart';

import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../l10n/l10n.dart';
import '../../theme.dart';
import '../../units.dart';
import '../catalog/catalog_data.dart';
import '../catalog/catalog_screen.dart' show ExerciseThumb;
import 'sets.dart';
import 'widgets.dart';
import 'workout_store.dart';

/// Acciones disponibles en el menú del ejercicio de una sesión activa.
enum ExerciseMenuAction { change, note, remove }

/// Muestra la hoja de opciones del ejercicio (pantalla 26):
/// "Cambiar ejercicio", "Agregar nota" y "Quitar ejercicio y sus series".
Future<ExerciseMenuAction?> showExerciseMenuSheet(
  BuildContext context,
  SessionItem item,
) {
  final l10n = l10nOf(context);
  final lang = langOf(context);
  final displayName = exerciseDisplayName(item.exercise, lang: lang);
  final note = item.entry.notes?.trim();
  final hasNote = note != null && note.isNotEmpty;
  final errorColor = Theme.of(context).colorScheme.error;

  return showModalBottomSheet<ExerciseMenuAction>(
    context: context,
    backgroundColor: GymColors.tarjeta,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: GymColors.textoTenue.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              displayName,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: GymColors.texto,
              ),
            ),
            const SizedBox(height: 16),
            _MenuOptionTile(
              icon: Icons.swap_horiz,
              iconColor: GymColors.acento,
              title: l10n.changeExerciseAction,
              subtitle: l10n.changeExerciseKeepSetsSubtitle(item.sets.length),
              onTap: () => Navigator.pop(c, ExerciseMenuAction.change),
            ),
            const SizedBox(height: 10),
            _MenuOptionTile(
              icon: Icons.edit_note,
              iconColor: GymColors.texto,
              title: hasNote
                  ? l10n.editExerciseNoteAction
                  : l10n.addExerciseNoteAction,
              subtitle: hasNote ? note : null,
              onTap: () => Navigator.pop(c, ExerciseMenuAction.note),
            ),
            const SizedBox(height: 10),
            _MenuOptionTile(
              icon: Icons.delete_outline,
              iconColor: errorColor,
              titleColor: errorColor,
              title: l10n.removeExerciseAndSetsAction,
              onTap: () => Navigator.pop(c, ExerciseMenuAction.remove),
            ),
          ],
        ),
      ),
    ),
  );
}

class _MenuOptionTile extends StatelessWidget {
  const _MenuOptionTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    this.subtitle,
    this.titleColor = GymColors.texto,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final Color titleColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: GymColors.tarjeta2,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: iconColor),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: titleColor,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: mutedStyle,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Diálogo para agregar o editar la nota de un ejercicio en la sesión.
/// Devuelve `true` si se guardó.
Future<bool> showExerciseNoteDialog(
  BuildContext context, {
  required WorkoutStore store,
  required SessionItem item,
}) async {
  final text = await showDialog<String>(
    context: context,
    builder: (_) => _ExerciseNoteDialog(initial: item.entry.notes ?? ''),
  );
  if (text == null) return false;
  await store.setExerciseNote(item.entry.id, text);
  return true;
}

class _ExerciseNoteDialog extends StatefulWidget {
  const _ExerciseNoteDialog({required this.initial});
  final String initial;

  @override
  State<_ExerciseNoteDialog> createState() => _ExerciseNoteDialogState();
}

class _ExerciseNoteDialogState extends State<_ExerciseNoteDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    return AlertDialog(
      title: Text(l10n.exerciseNoteDialogTitle),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLines: 3,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          hintText: l10n.exerciseNoteHint,
          filled: true,
          fillColor: GymColors.tarjeta2,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

/// Inicia el flujo completo para cambiar de ejercicio (pantallas 27 y 28).
/// Devuelve el id del `workout_exercise` resultante si se confirmó el cambio,
/// o null si el usuario canceló.
Future<int?> runChangeExerciseFlow(
  BuildContext context, {
  required WorkoutStore store,
  required int workoutId,
  required SessionItem item,
  required WeightUnit unit,
  required ExercisePicker pickExercise,
}) => Navigator.of(context, rootNavigator: true).push<int>(
  MaterialPageRoute(
    builder: (_) => ChooseEquivalentExerciseScreen(
      store: store,
      workoutId: workoutId,
      item: item,
      unit: unit,
      pickExercise: pickExercise,
    ),
  ),
);

/// Pantalla 27: recomienda reemplazos del mismo músculo (etiqueta "Equivalente"
/// si además es el mismo movimiento) y ofrece "Buscar en todo el catálogo".
class ChooseEquivalentExerciseScreen extends StatefulWidget {
  const ChooseEquivalentExerciseScreen({
    super.key,
    required this.store,
    required this.workoutId,
    required this.item,
    required this.unit,
    required this.pickExercise,
  });

  final WorkoutStore store;
  final int workoutId;
  final SessionItem item;
  final WeightUnit unit;
  final ExercisePicker pickExercise;

  @override
  State<ChooseEquivalentExerciseScreen> createState() =>
      _ChooseEquivalentExerciseScreenState();
}

class _ChooseEquivalentExerciseScreenState
    extends State<ChooseEquivalentExerciseScreen> {
  List<Exercise> _equivalents = const [];
  Map<String, String> _namesEs = const {};
  bool _loading = true;
  bool _picking = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loading) _load();
  }

  Future<void> _load() async {
    final lang = langOf(context);
    final all = await ExerciseRepository(widget.store.db).search('');
    final namesEs = await loadExerciseNamesEs();
    final eq = equivalentExercises(
      widget.item.exercise,
      all,
      lang: lang,
      namesEs: namesEs,
    );
    if (!mounted) return;
    setState(() {
      _namesEs = namesEs;
      _equivalents = eq;
      _loading = false;
    });
  }

  Future<void> _confirmTarget(Exercise target) async {
    final l10n = l10nOf(context);
    if (target.id == widget.item.exercise.id) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.sameExerciseSelectedMessage)));
      return;
    }
    final resultId = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        builder: (_) => ConfirmChangeExerciseScreen(
          store: widget.store,
          workoutId: widget.workoutId,
          item: widget.item,
          target: target,
          unit: widget.unit,
          namesEs: _namesEs,
        ),
      ),
    );
    if (resultId != null && mounted) {
      Navigator.of(context).pop(resultId);
    }
  }

  Future<void> _searchCatalog() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final picked = await widget.pickExercise(context);
      if (picked != null && mounted) {
        await _confirmTarget(picked);
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = langOf(context);
    final currentName = exerciseDisplayName(
      widget.item.exercise,
      lang: lang,
      namesEs: _namesEs,
    );

    return Scaffold(
      appBar: AppBar(
        backgroundColor: GymColors.fondo,
        title: Text(l10n.changeExerciseTitle),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          children: [
            GymCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.changeExerciseNowLabel, style: mutedStyle),
                  const SizedBox(height: 4),
                  Text(
                    '$currentName · ${l10n.setCount(widget.item.sets.length)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: GymColors.texto,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    exerciseLine(widget.item.exercise, lang: lang),
                    style: mutedStyle,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              l10n.changeExerciseEquivalentsTitle,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: GymColors.textoTenue,
              ),
            ),
            const SizedBox(height: 10),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_equivalents.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  l10n.changeExerciseNoEquivalents,
                  style: mutedStyle,
                ),
              )
            else
              for (final ex in _equivalents)
                _EquivalentExerciseCard(
                  exercise: ex,
                  lang: lang,
                  namesEs: _namesEs,
                  badgeLabel: isEquivalentExercise(widget.item.exercise, ex)
                      ? l10n.equivalentBadge
                      : null,
                  onTap: () => _confirmTarget(ex),
                ),
            const SizedBox(height: 20),
            Text(
              l10n.changeExerciseOthersTitle,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: GymColors.textoTenue,
              ),
            ),
            const SizedBox(height: 10),
            OutlineAccentButton(
              l10n.searchFullCatalogButton,
              onPressed: _picking ? null : _searchCatalog,
            ),
            const SizedBox(height: 14),
            GymCard(
              color: GymColors.tarjeta2,
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.info_outline,
                    size: 18,
                    color: GymColors.textoTenue,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(l10n.nonEquivalentHint, style: mutedStyle),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EquivalentExerciseCard extends StatelessWidget {
  const _EquivalentExerciseCard({
    required this.exercise,
    required this.lang,
    required this.namesEs,
    required this.badgeLabel,
    required this.onTap,
  });

  final Exercise exercise;
  final String lang;
  final Map<String, String> namesEs;
  final String? badgeLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final displayName = exerciseDisplayName(
      exercise,
      lang: lang,
      namesEs: namesEs,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: GymColors.tarjeta,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                ExcludeSemantics(child: ExerciseThumb(exercise, size: 52)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: GymColors.texto,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        exerciseLine(exercise, lang: lang),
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
                if (badgeLabel != null) ...[
                  const SizedBox(width: 8),
                  _EquivalentBadge(badgeLabel!),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EquivalentBadge extends StatelessWidget {
  const _EquivalentBadge(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: GymColors.acento.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: GymColors.acento.withValues(alpha: 0.5)),
    ),
    child: Text(
      label,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: GymColors.acento,
      ),
    ),
  );
}

/// Pantalla 28: muestra De/A, aviso si no es equivalente o si fusiona,
/// lista de series que se pasan, interruptor "Conservar peso y repeticiones"
/// y confirmación atómica.
class ConfirmChangeExerciseScreen extends StatefulWidget {
  const ConfirmChangeExerciseScreen({
    super.key,
    required this.store,
    required this.workoutId,
    required this.item,
    required this.target,
    required this.unit,
    this.namesEs = const {},
  });

  final WorkoutStore store;
  final int workoutId;
  final SessionItem item;
  final Exercise target;
  final WeightUnit unit;
  final Map<String, String> namesEs;

  @override
  State<ConfirmChangeExerciseScreen> createState() =>
      _ConfirmChangeExerciseScreenState();
}

class _ConfirmChangeExerciseScreenState
    extends State<ConfirmChangeExerciseScreen> {
  bool _keepValues = true;
  bool _alreadyInSession = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _checkExisting();
  }

  Future<void> _checkExisting() async {
    final existing = await widget.store.workouts.exercisesOf(widget.workoutId);
    final found = existing.any(
      (e) => e.exerciseId == widget.target.id && e.id != widget.item.entry.id,
    );
    if (mounted && found != _alreadyInSession) {
      setState(() => _alreadyInSession = found);
    }
  }

  Future<void> _confirm() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final resultId = await widget.store.changeExercise(
        workoutId: widget.workoutId,
        workoutExerciseId: widget.item.entry.id,
        newExerciseId: widget.target.id,
        keepValues: _keepValues,
      );
      if (mounted) Navigator.of(context).pop(resultId);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10nOf(context).actionFailed)));
    }
  }

  String _setSummary(SetEntry s, AppLocalizations l10n) {
    if (!_keepValues || (s.reps <= 0 && s.weightKg == null)) {
      return l10n.setValuesToFillLabel;
    }
    final w = shownWeight(s, widget.unit);
    final repsStr = s.reps <= 0 ? '—' : '${s.reps}';
    if (w == null) return '$repsStr reps';
    return '${numText(w)} ${widget.unit.name} × $repsStr';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = langOf(context);
    final from = widget.item.exercise;
    final to = widget.target;
    final fromName = exerciseDisplayName(
      from,
      lang: lang,
      namesEs: widget.namesEs,
    );
    final toName = exerciseDisplayName(to, lang: lang, namesEs: widget.namesEs);
    final equivalent = isEquivalentExercise(from, to);
    final muscleKept = sameMuscle(from, to);
    final fromMuscleRaw = primaryMuscleOf(from);
    final toMuscleRaw = primaryMuscleOf(to);
    final fromMuscle = fromMuscleRaw == null
        ? '—'
        : muscleLabel(fromMuscleRaw, lang: lang);
    final toMuscle = toMuscleRaw == null
        ? '—'
        : muscleLabel(toMuscleRaw, lang: lang);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: GymColors.fondo,
        title: Text(l10n.confirmChangeTitle),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  children: [
                    GymCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.changeFromLabel, style: mutedStyle),
                          const SizedBox(height: 2),
                          Text(
                            fromName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: GymColors.texto,
                            ),
                          ),
                          Text(
                            exerciseLine(from, lang: lang),
                            style: const TextStyle(
                              fontSize: 12,
                              color: GymColors.textoTenue,
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Divider(
                              height: 1,
                              color: GymColors.tarjeta2,
                            ),
                          ),
                          Row(
                            children: [
                              Text(l10n.changeToLabel, style: mutedStyle),
                              if (equivalent) ...[
                                const SizedBox(width: 8),
                                _EquivalentBadge(l10n.equivalentBadge),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            toName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: GymColors.acento,
                            ),
                          ),
                          Text(
                            exerciseLine(to, lang: lang),
                            style: const TextStyle(
                              fontSize: 12,
                              color: GymColors.textoTenue,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!muscleKept || from.kind != to.kind) ...[
                      const SizedBox(height: 12),
                      GymCard(
                        color: const Color(0xFF2B2212),
                        border: Border.all(
                          color: const Color(0xFFF5B749).withValues(alpha: 0.6),
                        ),
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              color: Color(0xFFF5B749),
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                muscleKept
                                    ? l10n.nonEquivalentKindWarning(
                                        kindLabel(from.kind, lang: lang),
                                        kindLabel(to.kind, lang: lang),
                                      )
                                    : l10n.nonEquivalentMuscleWarning(
                                        fromMuscle,
                                        toMuscle,
                                      ),
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: GymColors.texto,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (_alreadyInSession) ...[
                      const SizedBox(height: 12),
                      GymCard(
                        color: GymColors.tarjeta2,
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.merge_type,
                              color: GymColors.acento,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                l10n.mergeIntoExistingNotice(toName),
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: GymColors.texto,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    Text(
                      l10n.setsToTransferTitle,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: GymColors.textoTenue,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (widget.item.sets.isEmpty)
                      GymCard(
                        padding: const EdgeInsets.all(14),
                        child: Text(
                          l10n.noSetsToTransferLabel,
                          style: mutedStyle,
                        ),
                      )
                    else
                      for (var i = 0; i < widget.item.sets.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: GymCard(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Text(
                                  l10n.setNumberLabel(i + 1),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: GymColors.textoTenue,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    _setSummary(widget.item.sets[i], l10n),
                                    textAlign: TextAlign.end,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: _keepValues
                                          ? GymColors.texto
                                          : GymColors.textoTenue,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Icon(
                                  _keepValues
                                      ? Icons.check_circle
                                      : Icons.radio_button_unchecked,
                                  size: 18,
                                  color: _keepValues
                                      ? GymColors.acento
                                      : GymColors.textoTenue,
                                ),
                              ],
                            ),
                          ),
                        ),
                    const SizedBox(height: 12),
                    GymCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.keepWeightAndRepsLabel,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: GymColors.texto,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _keepValues
                                      ? l10n.keepWeightAndRepsHint
                                      : l10n.clearWeightAndRepsHint,
                                  style: mutedStyle,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Switch(
                            value: _keepValues,
                            activeThumbColor: GymColors.sobreAcento,
                            activeTrackColor: GymColors.acento,
                            onChanged: (v) => setState(() => _keepValues = v),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      l10n.progressPerExerciseNotice(toName, fromName),
                      style: mutedStyle,
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
              PrimaryButton(
                l10n.confirmChangeButton,
                onPressed: _saving ? null : _confirm,
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: TextButton(
                  onPressed: _saving ? null : () => Navigator.of(context).pop(),
                  child: Text(
                    l10n.cancel,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: GymColors.textoTenue,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
