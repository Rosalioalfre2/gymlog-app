import 'dart:io';

import 'package:flutter/material.dart';

import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../l10n/l10n.dart';
import '../../theme.dart';
import 'catalog_data.dart';
import 'catalog_screen.dart';
import 'create_exercise_screen.dart';
import 'exercise_figure.dart';

class ExerciseDetailScreen extends StatefulWidget {
  const ExerciseDetailScreen({
    super.key,
    required this.db,
    required this.exercise,
    this.selecting = false,
  });
  final AppDatabase db;
  final Exercise exercise;
  final bool selecting;

  @override
  State<ExerciseDetailScreen> createState() => _ExerciseDetailScreenState();
}

class _ExerciseDetailScreenState extends State<ExerciseDetailScreen> {
  final _pageController = PageController();
  late List<String> _photos;
  var _currentPage = 0;
  Map<String, String> _namesEs = const {};

  @override
  void initState() {
    super.initState();
    final cover = widget.exercise.image;
    _photos = [if (cover != null && cover.isNotEmpty) cover];
    _loadPhotos();
    loadExerciseNamesEs().then((m) {
      if (mounted) setState(() => _namesEs = m);
    });
  }

  Future<void> _loadPhotos() async {
    final rows = await ExercisePhotoRepository(
      widget.db,
    ).of(widget.exercise.id);
    if (!mounted) return;
    if (rows.isNotEmpty) {
      setState(() {
        _photos = [for (final r in rows) r.path];
        if (_currentPage >= _photos.length) _currentPage = 0;
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _openEdit() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            CreateExerciseScreen(db: widget.db, exercise: widget.exercise),
      ),
    );
    if (changed == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  void _selectPhoto(int index) {
    setState(() => _currentPage = index);
    if (_pageController.hasClients) {
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = langOf(context);
    final exercise = widget.exercise;
    final displayName = exerciseDisplayName(
      exercise,
      lang: lang,
      namesEs: _namesEs,
    );
    final primary = splitMuscles(exercise.primaryMuscles);
    final secondary = splitMuscles(exercise.secondaryMuscles);
    final hasPhotos = _photos.isNotEmpty;
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          SizedBox(
            height: 300,
            width: double.infinity,
            child: Stack(
              children: [
                Container(
                  height: 300,
                  width: double.infinity,
                  color: GymColors.tarjeta2,
                  alignment: Alignment.center,
                  child: hasPhotos
                      ? PageView.builder(
                          controller: _pageController,
                          itemCount: _photos.length,
                          onPageChanged: (i) =>
                              setState(() => _currentPage = i),
                          itemBuilder: (_, i) => Image.file(
                            File(_photos[i]),
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: 300,
                            errorBuilder: (_, _, _) =>
                                ExerciseThumb(exercise, size: 300),
                          ),
                        )
                      : FutureBuilder<String?>(
                          future: catalogIdFor(exercise.name),
                          builder: (_, snap) => snap.data == null
                              ? ExerciseThumb(exercise, size: 300)
                              : ExerciseFigure(
                                  exerciseId: snap.data!,
                                  size: 300,
                                  animate: true,
                                  fallback: ExerciseThumb(exercise, size: 300),
                                ),
                        ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      children: [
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
                        const Spacer(),
                        if (hasPhotos)
                          Container(
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              '${_currentPage + 1} / ${_photos.length}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        if (exercise.source == ExerciseSource.custom)
                          IconButton(
                            tooltip: l10n.editExerciseTooltip,
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            icon: const Icon(
                              Icons.edit,
                              color: GymColors.texto,
                            ),
                            onPressed: _openEdit,
                          ),
                      ],
                    ),
                  ),
                ),
                if (hasPhotos)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 12,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < _photos.length; i++)
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: i == _currentPage
                                  ? GymColors.acento
                                  : Colors.white.withValues(alpha: 0.45),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  kindLabel(exercise.kind, lang: lang),
                  style: const TextStyle(color: GymColors.textoTenue),
                ),
                if (hasPhotos) ...[
                  _Label(l10n.photosLabel),
                  SizedBox(
                    height: 72,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (var i = 0; i < _photos.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(right: 10),
                            child: Semantics(
                              button: true,
                              selected: i == _currentPage,
                              label: l10n.photoIndexOfTotal(
                                i + 1,
                                _photos.length,
                              ),
                              child: GestureDetector(
                                onTap: () => _selectPhoto(i),
                                child: Container(
                                  width: 72,
                                  height: 72,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: i == _currentPage
                                          ? GymColors.acento
                                          : GymColors.tarjeta2,
                                      width: i == _currentPage ? 2 : 1,
                                    ),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: Image.file(
                                    File(_photos[i]),
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => const ColoredBox(
                                      color: GymColors.tarjeta2,
                                      child: Icon(
                                        Icons.image_outlined,
                                        color: GymColors.textoTenue,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        if (exercise.source == ExerciseSource.custom &&
                            _photos.length < maxExercisePhotos)
                          Semantics(
                            button: true,
                            label: l10n.addPhotosSemantic,
                            child: GestureDetector(
                              onTap: _openEdit,
                              child: Container(
                                width: 72,
                                height: 72,
                                decoration: BoxDecoration(
                                  color: GymColors.tarjeta,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: GymColors.tarjeta2),
                                ),
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.add,
                                  color: GymColors.acento,
                                  size: 28,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                if (primary.isNotEmpty || secondary.isNotEmpty) ...[
                  _Label(l10n.musclesLabel),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final m in primary)
                        _Chip(muscleLabel(m, lang: lang), primary: true),
                      for (final m in secondary)
                        _Chip(muscleLabel(m, lang: lang)),
                    ],
                  ),
                ],
                FutureBuilder<List<String>>(
                  future: instructionsFor(exercise.name),
                  builder: (_, snap) {
                    final steps = snap.data ?? const [];
                    if (exercise.source != ExerciseSource.catalog ||
                        steps.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Label(l10n.howToDoIt),
                        for (final s in steps)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              s,
                              style: const TextStyle(fontSize: 15, height: 1.4),
                            ),
                          ),
                      ],
                    );
                  },
                ),
                FutureBuilder(
                  future: lastRecord(widget.db, exercise.id, lang: lang),
                  builder: (_, snap) {
                    final r = snap.data;
                    if (r == null) return const SizedBox.shrink();
                    return Container(
                      margin: const EdgeInsets.only(top: 16),
                      padding: const EdgeInsets.all(16),
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: GymColors.tarjeta,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.lastRecordHeader(r.cuando),
                            style: const TextStyle(
                              fontSize: 12,
                              color: GymColors.textoTenue,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            r.resumen,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: GymColors.acento,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                if (widget.selecting)
                  Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: SizedBox(
                      width: double.infinity,
                      height: 64,
                      child: FilledButton(
                        onPressed: () => Navigator.of(context).pop(exercise),
                        style: FilledButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        child: Text(
                          l10n.addToWorkout,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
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

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 8),
    child: Text(
      text,
      style: const TextStyle(
        fontWeight: FontWeight.w700,
        color: GymColors.textoTenue,
      ),
    ),
  );
}

class _Chip extends StatelessWidget {
  const _Chip(this.label, {this.primary = false});
  final String label;
  final bool primary;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    decoration: BoxDecoration(
      color: primary ? GymColors.acento : GymColors.tarjeta,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontWeight: FontWeight.w700,
        color: primary ? GymColors.sobreAcento : GymColors.texto,
      ),
    ),
  );
}
