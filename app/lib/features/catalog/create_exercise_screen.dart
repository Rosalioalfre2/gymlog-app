import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../l10n/l10n.dart';
import '../../theme.dart';
import 'catalog_data.dart';
import 'catalog_screen.dart' show OptionChip;

var _photoCopySeq = 0;

/// Copia la foto elegida a la carpeta de documentos con nombre propio
/// (la ruta del selector es temporal y puede borrarse).
Future<String> copyPhotoToDocuments(String src) async {
  final dir = await getApplicationDocumentsDirectory();
  final ext = src.contains('.') ? src.substring(src.lastIndexOf('.')) : '.jpg';
  final dest =
      '${dir.path}/ejercicio_${DateTime.now().microsecondsSinceEpoch}_${_photoCopySeq++}$ext';
  await File(src).copy(dest);
  return dest;
}

class CreateExerciseScreen extends StatefulWidget {
  const CreateExerciseScreen({
    super.key,
    required this.db,
    this.exercise,
    this.pickPhoto,
    this.pickMultiPhotos,
    this.savePhoto,
  });
  final AppDatabase db;

  /// Si viene, la pantalla edita ese ejercicio propio en vez de crear.
  final Exercise? exercise;

  /// Inyectables para pruebas; por defecto cámara/galería y copia a documentos.
  final Future<String?> Function(ImageSource)? pickPhoto;
  final Future<List<String>> Function()? pickMultiPhotos;
  final Future<String> Function(String)? savePhoto;

  @override
  State<CreateExerciseScreen> createState() => _CreateExerciseScreenState();
}

class _PhotoItem {
  _PhotoItem(this.path, {required this.key, required this.saved});
  final String path;
  final Key key;
  final bool saved;
}

class _CreateExerciseScreenState extends State<CreateExerciseScreen> {
  final _name = TextEditingController();
  ExerciseKind _kind = ExerciseKind.machine;
  final _groups = <String>{};
  final _photos = <_PhotoItem>[];
  final _initialSavedPaths = <String>{};
  var _nextPhotoKey = 0;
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
      _loadExistingPhotos(e);
    }
  }

  Future<void> _loadExistingPhotos(Exercise e) async {
    final rows = await ExercisePhotoRepository(widget.db).of(e.id);
    final paths = rows.isNotEmpty
        ? [for (final r in rows) r.path]
        : [if (e.image != null && e.image!.isNotEmpty) e.image!];
    if (!mounted) return;
    setState(() {
      _initialSavedPaths
        ..clear()
        ..addAll(paths);
      _photos
        ..clear()
        ..addAll([
          for (final p in paths.take(maxExercisePhotos))
            _PhotoItem(p, key: ValueKey(_nextPhotoKey++), saved: true),
        ]);
    });
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _addPhotos(List<String> paths) {
    final remaining = maxExercisePhotos - _photos.length;
    if (remaining <= 0) return;
    for (final p in paths.take(remaining)) {
      _photos.add(_PhotoItem(p, key: ValueKey(_nextPhotoKey++), saved: false));
    }
  }

  Future<void> _pickFromCamera() async {
    if (_photos.length >= maxExercisePhotos) return;
    final path = widget.pickPhoto != null
        ? await widget.pickPhoto!(ImageSource.camera)
        : (await ImagePicker().pickImage(
            source: ImageSource.camera,
            maxWidth: 1600,
          ))?.path;
    if (path != null && mounted) {
      setState(() => _addPhotos([path]));
    }
  }

  Future<void> _pickFromGallery() async {
    final remaining = maxExercisePhotos - _photos.length;
    if (remaining <= 0) return;
    final List<String> paths;
    if (widget.pickMultiPhotos != null) {
      paths = await widget.pickMultiPhotos!();
    } else if (widget.pickPhoto != null) {
      final p = await widget.pickPhoto!(ImageSource.gallery);
      paths = p == null ? const [] : [p];
    } else if (remaining == 1) {
      final f = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
      );
      paths = f == null ? const [] : [f.path];
    } else {
      final files = await ImagePicker().pickMultiImage(
        maxWidth: 1600,
        limit: remaining,
      );
      paths = [for (final f in files) f.path];
    }
    if (paths.isNotEmpty && mounted) {
      setState(() => _addPhotos(paths));
    }
  }

  void _onReorder(int oldIndex, int newIndex) {
    setState(() {
      final item = _photos.removeAt(oldIndex);
      _photos.insert(newIndex, item);
    });
  }

  void _removePhoto(int index) {
    setState(() => _photos.removeAt(index));
  }

  Future<void> _save() async {
    if (_saving) return;
    final l10n = l10nOf(context);
    final lang = langOf(context);
    setState(() => _saving = true);
    try {
      final repo = ExerciseRepository(widget.db);
      final photoRepo = ExercisePhotoRepository(widget.db);
      final existing = (await repo.search(''))
          .where((e) => e.id != widget.exercise?.id)
          .map((e) => e.name);
      final error = validateExerciseName(_name.text, existing, lang: lang);
      final groupsError = _groups.isEmpty ? l10n.chooseAtLeastOneMuscle : null;
      if (error != null || groupsError != null) {
        setState(() {
          _error = error;
          _groupsError = groupsError;
          _saving = false;
        });
        return;
      }
      final saveFn = widget.savePhoto ?? copyPhotoToDocuments;
      final savedPaths = <String>[];
      for (final item in _photos.take(maxExercisePhotos)) {
        savedPaths.add(item.saved ? item.path : await saveFn(item.path));
      }
      final cover = savedPaths.isEmpty ? null : savedPaths.first;
      final int exerciseId;
      if (_editing) {
        exerciseId = widget.exercise!.id;
        await (widget.db.update(
          widget.db.exercises,
        )..where((x) => x.id.equals(exerciseId))).write(
          ExercisesCompanion(
            name: Value(_name.text.trim()),
            kind: Value(_kind),
            primaryMuscles: Value(_groups.join(',')),
            image: Value(cover),
          ),
        );
      } else {
        exerciseId = await repo.add(
          ExercisesCompanion.insert(
            name: _name.text.trim(),
            kind: _kind,
            primaryMuscles: Value(_groups.join(',')),
            image: Value(cover),
            source: ExerciseSource.custom,
          ),
        );
      }
      await photoRepo.saveAll(exerciseId, savedPaths);
      // Limpia en disco las fotos guardadas previamente que el usuario quitó.
      for (final oldPath in _initialSavedPaths) {
        if (!savedPaths.contains(oldPath)) {
          try {
            await File(oldPath).delete();
          } catch (_) {} // foto vieja ya ausente: nada que limpiar
        }
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) setState(() => _saving = false);
      rethrow;
    }
  }

  Future<void> _delete() async {
    final l10n = l10nOf(context);
    final e = widget.exercise!;
    if (await exerciseHasSets(widget.db, e.id)) {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(l10n.cannotDeleteTitle),
          content: Text(l10n.cannotDeleteExerciseBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: Text(l10n.understood),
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
        title: Text(l10n.deleteExerciseDialogTitle),
        content: Text(l10n.deleteExerciseDialogBody(e.name)),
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
    if (ok != true) return;
    final photoPaths = {
      if (e.image != null) e.image!,
      for (final p in await ExercisePhotoRepository(widget.db).of(e.id)) p.path,
    };
    if (await deleteCustomExercise(widget.db, e.id)) {
      for (final p in photoPaths) {
        try {
          await File(p).delete();
        } catch (_) {}
      }
      if (mounted) Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = langOf(context);
    final canAddMore = _photos.length < maxExercisePhotos;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: GymColors.fondo,
        title: Text(
          _editing ? l10n.editExerciseTitle : l10n.customExerciseTitle,
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
        ),
        toolbarHeight: 72,
        iconTheme: const IconThemeData(color: GymColors.texto),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        children: [
          _Heading(l10n.name),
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
          Padding(
            padding: const EdgeInsets.only(top: 20, bottom: 8),
            child: Row(
              children: [
                Text(
                  l10n.photosLabel,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: GymColors.textoTenue,
                  ),
                ),
                const Spacer(),
                Text(
                  l10n.photosCountOfMax(_photos.length, maxExercisePhotos),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: GymColors.textoTenue,
                  ),
                ),
              ],
            ),
          ),
          if (_photos.isNotEmpty) ...[
            SizedBox(
              height: 112,
              child: ReorderableListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _photos.length,
                onReorderItem: _onReorder,
                proxyDecorator: (child, index, animation) =>
                    Material(color: Colors.transparent, child: child),
                itemBuilder: (context, i) {
                  final item = _photos[i];
                  return Padding(
                    key: item.key,
                    padding: EdgeInsets.only(
                      right: i == _photos.length - 1 ? 0 : 8,
                    ),
                    child: _PhotoCard(
                      path: item.path,
                      isCover: i == 0,
                      onRemove: () => _removePhoto(i),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              Expanded(
                child: _PhotoSourceButton(
                  icon: Icons.photo_camera,
                  label: l10n.camera,
                  onTap: canAddMore ? _pickFromCamera : null,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _PhotoSourceButton(
                  icon: Icons.photo_library,
                  label: l10n.gallery,
                  onTap: canAddMore ? _pickFromGallery : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            l10n.photosHelpHint,
            style: const TextStyle(
              fontSize: 12,
              color: GymColors.textoTenue,
              height: 1.4,
            ),
          ),
          _Heading(l10n.filterType),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final k in ExerciseKind.values)
                OptionChip(
                  k == ExerciseKind.bodyweight
                      ? l10n.bodyweightNoWeight
                      : kindLabel(k, lang: lang),
                  _kind == k,
                  () => setState(() => _kind = k),
                ),
            ],
          ),
          _Heading(l10n.musclesWorked),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final g in muscleGroups)
                OptionChip(
                  muscleGroupLabel(g, lang: lang),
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
              child: Text(
                l10n.saveExercise,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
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
                  child: Text(l10n.deleteExercise),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PhotoCard extends StatelessWidget {
  const _PhotoCard({
    required this.path,
    required this.isCover,
    required this.onRemove,
  });
  final String path;
  final bool isCover;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 108,
    height: 108,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            color: GymColors.tarjeta2,
            child: Image.file(
              File(path),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const Center(
                child: Icon(
                  Icons.image_outlined,
                  color: GymColors.textoTenue,
                  size: 32,
                ),
              ),
            ),
          ),
          if (isCover)
            Positioned(
              left: 6,
              top: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: GymColors.acento,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  l10nOf(context).coverBadge,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: GymColors.sobreAcento,
                  ),
                ),
              ),
            ),
          Positioned(
            right: 4,
            top: 4,
            child: Semantics(
              button: true,
              label: l10nOf(context).removePhoto,
              child: GestureDetector(
                onTap: onRemove,
                behavior: HitTestBehavior.opaque,
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.7),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    '×',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      height: 1,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _PhotoSourceButton extends StatelessWidget {
  const _PhotoSourceButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 56,
    child: OutlinedButton.icon(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        backgroundColor: GymColors.tarjeta,
        foregroundColor: GymColors.texto,
        disabledForegroundColor: GymColors.textoTenue,
        side: const BorderSide(color: GymColors.tarjeta2, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      icon: Icon(
        icon,
        color: onTap == null ? GymColors.textoTenue : GymColors.acento,
      ),
      label: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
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
