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

  void _filters() => showModalBottomSheet<void>(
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
                const _SheetLabel('Tipo'),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    OptionChip(
                      'Todos',
                      _kind == null,
                      () => set(() => _kind = null),
                    ),
                    for (final k in ExerciseKind.values)
                      OptionChip(
                        k == ExerciseKind.freeWeight
                            ? 'Mancuerna/barra'
                            : kindLabels[k]!,
                        _kind == k,
                        () => set(() => _kind = k),
                      ),
                  ],
                ),
                const _SheetLabel('Músculo'),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final g in muscleGroups)
                      OptionChip(
                        g,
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
                    child: const Text('Limpiar filtros'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    final shown = filterExercises(
      _all,
      query: _query,
      kind: _kind,
      group: _group,
    );
    final active = (_kind != null ? 1 : 0) + (_group != null ? 1 : 0);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 16, 0),
              child: Row(
                children: [
                  if (widget.selecting)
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
                  Expanded(
                    child: Text(
                      widget.selecting ? 'Elegir ejercicio' : 'Catálogo',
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
              padding: const EdgeInsets.fromLTRB(24, 4, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      onChanged: (v) => setState(() => _query = v),
                      decoration: InputDecoration(
                        hintText: 'Buscar ejercicio, músculo o máquina',
                        prefixIcon: const Icon(Icons.search),
                        filled: true,
                        fillColor: GymColors.tarjeta,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: active == 0
                        ? 'Filtros'
                        : 'Filtros ($active activos)',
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
                    tooltip: 'Crear ejercicio propio',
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
                      itemBuilder: (_, i) => ExerciseTile(
                        shown[i],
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
  const ExerciseTile(
    this.exercise, {
    super.key,
    required this.onTap,
    this.onAdd,
  });
  final Exercise exercise;
  final VoidCallback onTap;

  /// Solo en modo selección: agrega el ejercicio sin abrir el detalle.
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) => Padding(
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
                  tooltip: 'Agregar ${exercise.name}',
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
