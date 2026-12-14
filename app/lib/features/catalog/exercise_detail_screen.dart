import 'package:flutter/material.dart';

import '../../data/database.dart';
import '../../theme.dart';
import 'catalog_data.dart';
import 'catalog_screen.dart';
import 'create_exercise_screen.dart';

class ExerciseDetailScreen extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final primary = splitMuscles(exercise.primaryMuscles);
    final secondary = splitMuscles(exercise.secondaryMuscles);
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Stack(
            children: [
              Container(
                height: 300,
                width: double.infinity,
                color: GymColors.tarjeta2,
                alignment: Alignment.center,
                child: ExerciseThumb(exercise, size: 300),
              ),
              SafeArea(
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Volver',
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
                    if (exercise.source == ExerciseSource.custom)
                      IconButton(
                        tooltip: 'Editar ejercicio',
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        icon: const Icon(Icons.edit, color: GymColors.texto),
                        onPressed: () async {
                          final changed = await Navigator.of(context)
                              .push<bool>(
                                MaterialPageRoute(
                                  builder: (_) => CreateExerciseScreen(
                                    db: db,
                                    exercise: exercise,
                                  ),
                                ),
                              );
                          if (changed == true && context.mounted) {
                            Navigator.of(context).pop();
                          }
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  exercise.name,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  kindLabels[exercise.kind]!,
                  style: const TextStyle(color: GymColors.textoTenue),
                ),
                if (primary.isNotEmpty || secondary.isNotEmpty) ...[
                  const _Label('Músculos'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final m in primary)
                        _Chip(muscleLabel(m), primary: true),
                      for (final m in secondary) _Chip(muscleLabel(m)),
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
                        const _Label('Cómo hacerlo'),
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
                  future: lastRecord(db, exercise.id),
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
                            'Último registro · ${r.cuando}',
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
                if (selecting)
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
                        child: const Text(
                          'Agregar al entrenamiento',
                          style: TextStyle(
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
