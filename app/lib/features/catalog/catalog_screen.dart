import 'dart:io';

import 'package:flutter/material.dart';

import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../l10n/l10n.dart';
import '../../theme.dart';
import 'cardio_activities.dart';
import 'catalog_data.dart';
import 'create_exercise_screen.dart';
import 'exercise_detail_screen.dart';
import 'exercise_figure.dart';
import 'log_activity_screen.dart';

enum CatalogTab { strength, cardio, flexibility, custom }

/// Abre el catálogo en modo selección; devuelve el ejercicio elegido o null.
Future<Exercise?> pickExercise(BuildContext context, AppDatabase db) =>
    Navigator.of(context, rootNavigator: true).push<Exercise>(
      MaterialPageRoute(builder: (_) => CatalogScreen(db: db, selecting: true)),
    );

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key, required this.db, this.selecting = false});
  final AppDatabase db;
  final bool selecting;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  List<Exercise> _all = const [];
  Map<String, String> _namesEs = const {};
  String _query = '';
  CatalogTab _tab = CatalogTab.strength;
  ExerciseKind? _kind;
  String? _group;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final all = await ExerciseRepository(widget.db).search('');
    final namesEs = await loadExerciseNamesEs();
    if (mounted) {
      setState(() {
        _all = all;
        _namesEs = namesEs;
      });
    }
  }

  Future<void> _open(Exercise e) async {
    final picked = await Navigator.of(context, rootNavigator: true)
        .push<Exercise>(
          MaterialPageRoute(
            builder: (_) => ExerciseDetailScreen(
              db: widget.db,
              exercise: e,
              selecting: widget.selecting,
            ),
          ),
        );
    if (!mounted) return;
    if (picked != null) {
      Navigator.of(context).pop(picked);
    } else {
      _load(); // el detalle pudo editar o borrar el ejercicio
    }
  }

  Future<void> _create() async {
    final created = await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute(builder: (_) => CreateExerciseScreen(db: widget.db)),
    );
    if (created == true) _load();
  }

  Future<void> _openCardio(CardioActivity activity) async {
    await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute(
        builder: (_) => LogActivityScreen(db: widget.db, activity: activity),
      ),
    );
  }

  void _filters() {
    final l10n = l10nOf(context);
    final lang = langOf(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: GymColors.tarjeta,
      builder: (_) => StatefulBuilder(
        builder: (context, setSheet) {
          void set(VoidCallback f) {
            setState(f);
            setSheet(() {});
          }

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SheetLabel(l10n.filterType),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      OptionChip(
                        l10n.filterAll,
                        _kind == null,
                        () => set(() => _kind = null),
                      ),
                      for (final k in ExerciseKind.values)
                        OptionChip(
                          k == ExerciseKind.freeWeight
                              ? l10n.filterFreeWeightShort
                              : kindLabel(k, lang: lang),
                          _kind == k,
                          () => set(() => _kind = k),
                        ),
                    ],
                  ),
                  _SheetLabel(l10n.filterMuscle),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final g in muscleGroups)
                        OptionChip(
                          muscleGroupLabel(g, lang: lang),
                          _group == g,
                          () => set(() => _group = _group == g ? null : g),
                          outlined: true,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => set(() {
                        _kind = null;
                        _group = null;
                      }),
                      child: Text(l10n.clearFilters),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = langOf(context);
    final tabs = [
      CatalogTab.strength,
      if (!widget.selecting) CatalogTab.cardio,
      CatalogTab.flexibility,
      CatalogTab.custom,
    ];
    final isCardio = _tab == CatalogTab.cardio && !widget.selecting;
    final byTab = [
      for (final e in _all)
        if (_tab == CatalogTab.custom
            ? e.source == ExerciseSource.custom
            : _tab == CatalogTab.flexibility
            ? isFlexibilityExercise(e)
            : !isFlexibilityExercise(e))
          e,
    ];
    final shown = filterExercises(
      byTab,
      query: _query,
      kind: _kind,
      group: _group,
      lang: lang,
      namesEs: _namesEs,
    );
    final cardioShown = isCardio ? filterCardioActivities(_query) : const [];
    final active = (_kind != null ? 1 : 0) + (_group != null ? 1 : 0);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 6, 16, 0),
              child: Row(
                children: [
                  if (widget.selecting)
                    IconButton(
                      tooltip: l10n.back,
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      icon: const Icon(
                        Icons.arrow_back,
                        color: GymColors.texto,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  Expanded(
                    child: Text(
                      widget.selecting
                          ? l10n.chooseExerciseTitle
                          : l10n.catalogTitle,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 16, 4),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      onChanged: (v) => setState(() => _query = v),
                      decoration: InputDecoration(
                        hintText: widget.selecting
                            ? l10n.searchExerciseHint
                            : l10n.searchExerciseOrActivityHint,
                        prefixIcon: const Icon(Icons.search),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 10,
                          horizontal: 12,
                        ),
                        filled: true,
                        fillColor: GymColors.tarjeta,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  if (!isCardio)
                    IconButton(
                      tooltip: active == 0
                          ? l10n.filtersTooltip
                          : l10n.filtersActiveTooltip(active),
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      icon: Badge(
                        isLabelVisible: active > 0,
                        label: Text('$active'),
                        child: const Icon(Icons.tune, color: GymColors.texto),
                      ),
                      onPressed: _filters,
                    ),
                  IconButton(
                    tooltip: l10n.createCustomExerciseTooltip,
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: const Icon(Icons.add, color: GymColors.acento),
                    onPressed: _create,
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 48,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  children: [
                    for (var i = 0; i < tabs.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      OptionChip(
                        switch (tabs[i]) {
                          CatalogTab.strength => l10n.catalogTabStrength,
                          CatalogTab.cardio => l10n.catalogTabCardio,
                          CatalogTab.flexibility => l10n.catalogTabFlexibility,
                          CatalogTab.custom => l10n.catalogTabCustom,
                        },
                        _tab == tabs[i],
                        () => setState(() => _tab = tabs[i]),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 4),
            Expanded(
              child: isCardio
                  ? (cardioShown.isEmpty
                        ? Center(
                            child: Text(
                              l10n.noResults,
                              style: const TextStyle(
                                color: GymColors.textoTenue,
                              ),
                            ),
                          )
                        : ListView(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: 4,
                                  bottom: 10,
                                ),
                                child: Text(
                                  l10n.cardioActivitiesTitle,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: GymColors.textoTenue,
                                  ),
                                ),
                              ),
                              for (final a in cardioShown)
                                _CardioActivityTile(
                                  a,
                                  lang: lang,
                                  onTap: () => _openCardio(a),
                                ),
                            ],
                          ))
                  : shown.isEmpty
                  ? Center(
                      child: Text(
                        _tab == CatalogTab.custom && _query.isEmpty
                            ? l10n.cardioEmptyCustom
                            : l10n.noResults,
                        style: const TextStyle(color: GymColors.textoTenue),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      itemCount: shown.length,
                      itemBuilder: (_, i) => ExerciseTile(
                        shown[i],
                        lang: lang,
                        namesEs: _namesEs,
                        onTap: () => _open(shown[i]),
                        onAdd: widget.selecting
                            ? () => Navigator.of(context).pop(shown[i])
                            : null,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetLabel extends StatelessWidget {
  const _SheetLabel(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 4),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: GymColors.textoTenue,
      ),
    ),
  );
}

/// Cuadro de 68x68: foto propia si existe, si no el icono del grupo muscular.
class ExerciseThumb extends StatelessWidget {
  const ExerciseThumb(this.exercise, {super.key, this.size = 68});
  final Exercise exercise;
  final double size;

  @override
  Widget build(BuildContext context) {
    final photo = exercise.image;
    final group = exercise.groups.firstOrNull;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: size,
        height: size,
        color: GymColors.tarjeta2,
        child: photo != null
            ? Image.file(
                File(photo),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _icon(group),
              )
            : _figure(group),
      ),
    );
  }

  Widget _figure(String? group) => FutureBuilder<String?>(
    future: catalogIdFor(exercise.name),
    builder: (_, snap) => snap.data == null
        ? _icon(group)
        : ExerciseFigure(
            exerciseId: snap.data!,
            size: size,
            fallback: _icon(group),
          ),
  );

  Widget _icon(String? group) => Icon(
    groupIcons[group] ?? Icons.fitness_center,
    size: size * 0.5,
    color: GymColors.textoTenue,
  );
}

class ExerciseTile extends StatelessWidget {
  const ExerciseTile(
    this.exercise, {
    super.key,
    required this.onTap,
    this.onAdd,
    this.lang,
    this.namesEs,
  });
  final Exercise exercise;
  final VoidCallback onTap;

  /// Solo en modo selección: agrega el ejercicio sin abrir el detalle.
  final VoidCallback? onAdd;
  final String? lang;
  final Map<String, String>? namesEs;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final activeLang = lang ?? langOf(context);
    final displayName = exerciseDisplayName(
      exercise,
      lang: activeLang,
      namesEs: namesEs,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: GymColors.tarjeta,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Row(
              children: [
                ExcludeSemantics(child: ExerciseThumb(exercise, size: 56)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        exercise.subtitleFor(activeLang),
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
                if (onAdd != null)
                  IconButton(
                    tooltip: l10n.addExerciseTooltip(displayName),
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: const Icon(Icons.add_circle, color: GymColors.acento),
                    onPressed: onAdd,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Chip de 48 px de alto mínimo; relleno acento si está activo.
class OptionChip extends StatelessWidget {
  const OptionChip(
    this.label,
    this.selected,
    this.onTap, {
    super.key,
    this.outlined = false,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool outlined;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    child: ExcludeSemantics(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Center(
            widthFactor: 1,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(
                color: selected && !outlined
                    ? GymColors.acento
                    : GymColors.tarjeta,
                borderRadius: BorderRadius.circular(20),
                border: selected && outlined
                    ? Border.all(color: GymColors.acento, width: 1.5)
                    : null,
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? (outlined ? GymColors.acento : GymColors.sobreAcento)
                      : GymColors.texto,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _CardioActivityTile extends StatelessWidget {
  const _CardioActivityTile(
    this.activity, {
    required this.lang,
    required this.onTap,
  });

  final CardioActivity activity;
  final String lang;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final name = activity.nameFor(lang);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: GymColors.tarjeta,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 56,
                      height: 56,
                      color: GymColors.tarjeta2,
                      child: CardioFigure(activity: activity, size: 56),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        activity.metricsSubtitle(lang),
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
                  tooltip: l10n.logActivityTooltip(name),
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  icon: const Icon(Icons.add_circle, color: GymColors.acento),
                  onPressed: onTap,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
