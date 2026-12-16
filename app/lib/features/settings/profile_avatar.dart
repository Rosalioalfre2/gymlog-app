import 'dart:io';

import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../theme.dart';

/// Foto del perfil o, sin foto, la inicial del nombre sobre el acento.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.name,
    this.photoPath,
    this.size = 56,
  });
  final String name;
  final String? photoPath;
  final double size;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final path = photoPath;
    final hasPhoto = path != null && File(path).existsSync();
    final noName = name.trim().isEmpty;
    final initial = noName ? '' : name.trim().characters.first.toUpperCase();
    return Semantics(
      label: hasPhoto
          ? l10n.profilePhotoSemantic
          : noName
          ? l10n.profileNoNameSemantic
          : l10n.profileInitialSemantic(initial),
      excludeSemantics: true,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: GymColors.acento,
          shape: BoxShape.circle,
          image: hasPhoto
              ? DecorationImage(image: FileImage(File(path)), fit: BoxFit.cover)
              : null,
        ),
        child: hasPhoto
            ? null
            : noName
            ? Icon(
                Icons.person,
                color: GymColors.sobreAcento,
                size: size * 0.55,
              )
            : Text(
                initial,
                style: TextStyle(
                  color: GymColors.sobreAcento,
                  fontSize: size * 0.42,
                  fontWeight: FontWeight.w800,
                ),
              ),
      ),
    );
  }
}
