import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/repositories.dart';
import '../../l10n/l10n.dart';
import '../../theme.dart';
import 'app_scope.dart';
import 'profile_avatar.dart';
import 'profile_photo.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, this.pickPhoto = pickAndStorePhoto});
  final PhotoPicker pickPhoto;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _name = TextEditingController();
  String? _photo;
  String? _original; // foto guardada al abrir
  String? _newCopy; // copia hecha en esta sesión, huérfana si no se guarda
  bool _loaded = false;
  bool _saved = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    ProfileRepository(AppScope.of(context).db).get().then((p) {
      if (!mounted) return;
      setState(() {
        _name.text = p?.name ?? '';
        _photo = _original = p?.photoPath;
      });
    });
  }

  @override
  void dispose() {
    if (!_saved) _deleteFile(_newCopy);
    _name.dispose();
    super.dispose();
  }

  void _deleteFile(String? path) {
    if (path == null) return;
    try {
      File(path).deleteSync();
    } on FileSystemException {
      // ya no existe
    }
  }

  Future<void> _pick(ImageSource source) async {
    final path = await widget.pickPhoto(source);
    if (path == null || !mounted) return;
    if (_newCopy != null) _deleteFile(_newCopy);
    setState(() => _photo = _newCopy = path);
  }

  Future<void> _save() async {
    await ProfileRepository(AppScope.of(context).db)
        .save(_name.text.trim(), photoPath: _photo);
    _saved = true;
    if (_original != null && _original != _photo) _deleteFile(_original);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.yourProfile,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: ListenableBuilder(
                  listenable: _name,
                  builder: (_, _) => ProfileAvatar(
                    name: _name.text,
                    photoPath: _photo,
                    size: 132,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 12,
                children: [
                  _chip(l10n.camera, () => _pick(ImageSource.camera)),
                  _chip(l10n.gallery, () => _pick(ImageSource.gallery)),
                  if (_photo != null)
                    _chip(l10n.removePhoto, () => setState(() => _photo = null)),
                ],
              ),
              const SizedBox(height: 28),
              Text(
                l10n.howShouldWeCallYou,
                style: const TextStyle(
                  color: GymColors.textoTenue,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _name,
                maxLength: 40,
                maxLengthEnforcement: MaxLengthEnforcement.enforced,
                decoration: InputDecoration(
                  counterText: '',
                  filled: true,
                  fillColor: GymColors.tarjeta,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                      color: GymColors.acento,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.profilePrivacyHint,
                style: const TextStyle(color: GymColors.textoTenue, fontSize: 13),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton(
                  onPressed: _save,
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: Text(
                    l10n.save,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String label, VoidCallback onTap) => ActionChip(
    label: Text(label),
    onPressed: onTap,
    tooltip: label,
    backgroundColor: GymColors.tarjeta2,
    side: BorderSide.none,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    materialTapTargetSize: MaterialTapTargetSize.padded,
    labelPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
  );
}
