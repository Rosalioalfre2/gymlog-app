import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../theme.dart';
import 'catalog_data.dart';
import 'catalog_screen.dart' show OptionChip;

/// Copia la foto elegida a la carpeta de documentos con nombre propio
/// (la ruta del selector es temporal y puede borrarse).
Future<String> copyPhotoToDocuments(String src) async {
  final dir = await getApplicationDocumentsDirectory();
  final ext = src.contains('.') ? src.substring(src.lastIndexOf('.')) : '.jpg';
  final dest =
      '${dir.path}/ejercicio_${DateTime.now().microsecondsSinceEpoch}$ext';
  await File(src).copy(dest);
  return dest;
}

class CreateExerciseScreen extends StatefulWidget {
  const CreateExerciseScreen({
    super.key,
    required this.db,
    this.exercise,
    this.pickPhoto,
    this.savePhoto,
  });
  final AppDatabase db;

  /// Si viene, la pantalla edita ese ejercicio propio en vez de crear.
  final Exercise? exercise;

  /// Inyectables para pruebas; por defecto cámara/galería y copia a documentos.
  final Future<String?> Function(ImageSource)? pickPhoto;
  final Future<String> Function(String)? savePhoto;

  @override
  State<CreateExerciseScreen> createState() => _CreateExerciseScreenState();
}

class _CreateExerciseScreenState extends State<CreateExerciseScreen> {
  final _name = TextEditingController();
  ExerciseKind _kind = ExerciseKind.machine;
  final _groups = <String>{};
  String? _photo; // ruta temporal elegida; se copia al guardar
  String? _savedImage; // foto ya guardada del ejercicio que se edita
  String? _error;
  String? _groupsError;
  bool _saving = false;

  bool get _editing => widget.exercise != null;

  @override
  void initState() {
    super.initState();
    final e = widget.exercise;
    if (e != null) {
      _name.text = e.name;
      _kind = e.kind;
      _groups.addAll(splitMuscles(e.primaryMuscles));
      _savedImage = e.image;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Cámara'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Galería'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    final path = widget.pickPhoto != null
        ? await widget.pickPhoto!(source)
        : (await ImagePicker().pickImage(source: source, maxWidth: 1600))?.path;
    if (path != null && mounted) setState(() => _photo = path);
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final repo = ExerciseRepository(widget.db);
      final existing = (await repo.search(''))
          .where((e) => e.id != widget.exercise?.id)
          .map((e) => e.name);
      final error = validateExerciseName(_name.text, existing);
      final groupsError = _groups.isEmpty ? 'Elige al menos un músculo' : null;
      if (error != null || groupsError != null) {
        setState(() {
          _error = error;
          _groupsError = groupsError;
          _saving = false;
        });
        return;
      }
      final image = _photo == null
          ? _savedImage
          : await (widget.savePhoto ?? copyPhotoToDocuments)(_photo!);
      if (_editing) {
        await (widget.db.update(
          widget.db.exercises,
        )..where((x) => x.id.equals(widget.exercise!.id))).write(
          ExercisesCompanion(
            name: Value(_name.text.trim()),
            kind: Value(_kind),
            primaryMuscles: Value(_groups.join(',')),
            image: Value(image),
          ),
        );
        if (_photo != null && _savedImage != null) {
          try {
            await File(_savedImage!).delete();
          } catch (_) {} // foto vieja ya ausente: nada que limpiar
        }
      } else {
        await repo.add(
          ExercisesCompanion.insert(
            name: _name.text.trim(),
            kind: _kind,
            primaryMuscles: Value(_groups.join(',')),
            image: Value(image),
            source: ExerciseSource.custom,
          ),
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) setState(() => _saving = false);
      rethrow;
    }
  }

  Future<void> _delete() async {
    final e = widget.exercise!;
    if (await exerciseHasSets(widget.db, e.id)) {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('No se puede borrar'),
          content: const Text(
            'Este ejercicio ya tiene series registradas en tus entrenamientos. '
            'Borrarlo dejaría esos entrenamientos incompletos.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Entendido'),
            ),
          ],
        ),
      );
      return;
    }
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('¿Borrar ejercicio?'),
        content: Text('Se borrará "${e.name}".'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Borrar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    if (await deleteCustomExercise(widget.db, e.id)) {
      if (e.image != null) {
        try {
          await File(e.image!).delete();
        } catch (_) {}
      }
      if (mounted) Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: GymColors.fondo,
      title: Text(
        _editing ? 'Editar ejercicio' : 'Ejercicio propio',
        style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
      ),
      toolbarHeight: 72,
      iconTheme: const IconThemeData(color: GymColors.texto),
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      children: [
        Semantics(
          button: true,
          label: 'Agregar foto desde cámara o galería',
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: _pick,
            child: Container(
              height: 180,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: GymColors.tarjeta,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: GymColors.tarjeta2, width: 2),
              ),
              child: (_photo ?? _savedImage) != null
                  ? Image.file(
                      File((_photo ?? _savedImage)!),
                      fit: BoxFit.cover,
                      width: double.infinity,
                    )
                  : const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add, color: GymColors.acento, size: 36),
                        SizedBox(height: 8),
                        Text(
                          'Agregar foto (cámara o galería)',
                          style: TextStyle(color: GymColors.textoTenue),
                        ),
                      ],
                    ),
            ),
          ),
        ),
        const _Heading('Nombre'),
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) => setState(() => _error = null),
          decoration: InputDecoration(
            errorText: _error,
            filled: true,
            fillColor: GymColors.tarjeta,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const _Heading('Tipo'),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final k in ExerciseKind.values)
              OptionChip(
                k == ExerciseKind.bodyweight
                    ? 'Peso corporal (sin peso)'
                    : kindLabels[k]!,
                _kind == k,
                () => setState(() => _kind = k),
              ),
          ],
        ),
        const _Heading('Músculos trabajados'),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final g in muscleGroups)
              OptionChip(
                g,
                _groups.contains(g),
                () => setState(() {
                  _groupsError = null;
                  _groups.contains(g) ? _groups.remove(g) : _groups.add(g);
                }),
                outlined: true,
              ),
          ],
        ),
        if (_groupsError != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _groupsError!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        const SizedBox(height: 32),
        SizedBox(
          height: 64,
          child: FilledButton(
            onPressed: _saving ? null : _save,
            style: FilledButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            child: const Text(
              'Guardar ejercicio',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
          ),
        ),
        if (_editing)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: SizedBox(
              height: 56,
              child: OutlinedButton(
                onPressed: _delete,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: const Text('Borrar ejercicio'),
              ),
            ),
          ),
      ],
    ),
  );
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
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
