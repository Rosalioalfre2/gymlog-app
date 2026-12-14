import 'dart:io';

import 'package:flutter/material.dart';

import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../theme.dart';
import 'catalog_data.dart';
import 'create_exercise_screen.dart';
import 'exercise_detail_screen.dart';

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
  String _query = '';
  ExerciseKind? _kind;
  String? _group;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final all = await ExerciseRepository(widget.db).search('');
    if (mounted) setState(() => _all = all);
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
    if (picked != null && mounted) Navigator.of(context).pop(picked);
  }

  Future<void> _create() async {
    final created = await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute(builder: (_) => CreateExerciseScreen(db: widget.db)),
    );
    if (created == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final shown = filterExercises(
      _all,
      query: _query,
      kind: _kind,
      group: _group,
    );
    return Scaffold(
      appBar: widget.selecting
          ? AppBar(
              backgroundColor: GymColors.fondo,
              title: const Text('Elegir ejercicio'),
            )
          : null,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!widget.selecting)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 16),
                      child: Text(
                        'Catálogo',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  TextField(
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: 'Buscar ejercicio o máquina',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: GymColors.tarjeta,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      OptionChip(
                        'Todos',
                        _kind == null,
                        () => setState(() => _kind = null),
                      ),
                      for (final k in ExerciseKind.values)
                        OptionChip(
                          k == ExerciseKind.freeWeight
                              ? 'Mancuerna/barra'
                              : kindLabels[k]!,
                          _kind == k,
                          () => setState(() => _kind = k),
                        ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final g in muscleGroups)
                        OptionChip(
                          g,
                          _group == g,
                          () => setState(() => _group = _group == g ? null : g),
                          outlined: true,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: shown.isEmpty
                  ? const Center(
                      child: Text(
                        'Sin resultados',
                        style: TextStyle(color: GymColors.textoTenue),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      itemCount: shown.length,
                      itemBuilder: (_, i) =>
                          ExerciseTile(shown[i], onTap: () => _open(shown[i])),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: OutlinedButton(
                  onPressed: _create,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: GymColors.acento,
                    side: const BorderSide(color: GymColors.acento, width: 1.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    '+ Crear ejercicio propio',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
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
            : _icon(group),
      ),
    );
  }

  Widget _icon(String? group) => Icon(
    groupIcons[group] ?? Icons.fitness_center,
    size: size * 0.5,
    color: GymColors.textoTenue,
  );
}

class ExerciseTile extends StatelessWidget {
  const ExerciseTile(this.exercise, {super.key, required this.onTap});
  final Exercise exercise;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Material(
      color: GymColors.tarjeta,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ExcludeSemantics(child: ExerciseThumb(exercise)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exercise.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      exercise.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: GymColors.textoTenue,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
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
