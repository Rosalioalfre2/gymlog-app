import 'dart:io';

import 'package:flutter/material.dart';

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
    final path = photoPath;
    final hasPhoto = path != null && File(path).existsSync();
    final initial = name.trim().isEmpty
        ? '?'
        : name.trim().characters.first.toUpperCase();
    return Semantics(
      label: hasPhoto ? 'Foto de perfil' : 'Inicial del perfil: $initial',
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
