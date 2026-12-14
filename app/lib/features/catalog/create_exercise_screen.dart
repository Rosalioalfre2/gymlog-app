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
    this.pickPhoto,
    this.savePhoto,
  });
  final AppDatabase db;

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
  String? _photo; // ruta temporal; se copia al guardar
  String? _error;
  bool _saving = false;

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
      final existing = (await repo.search('')).map((e) => e.name);
      final error = validateExerciseName(_name.text, existing);
      if (error != null) {
        setState(() {
          _error = error;
          _saving = false;
        });
        return;
      }
      final image = _photo == null
          ? null
          : await (widget.savePhoto ?? copyPhotoToDocuments)(_photo!);
      await repo.add(
        ExercisesCompanion.insert(
          name: _name.text.trim(),
          kind: _kind,
          primaryMuscles: Value(_groups.join(',')),
          image: Value(image),
          source: ExerciseSource.custom,
        ),
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) setState(() => _saving = false);
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: GymColors.fondo,
      title: const Text(
        'Ejercicio propio',
        style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
      ),
      toolbarHeight: 72,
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
              child: _photo != null
                  ? Image.file(
                      File(_photo!),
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
                () => setState(
                  () =>
                      _groups.contains(g) ? _groups.remove(g) : _groups.add(g),
                ),
                outlined: true,
              ),
          ],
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
