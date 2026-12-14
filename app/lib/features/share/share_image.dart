import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'share_card.dart';

/// PNG de [boundary] con [shareImageWidth] px de ancho.
Future<Uint8List> renderPng(RenderRepaintBoundary boundary) async {
  final image = await boundary.toImage(
    pixelRatio: shareImageWidth / boundary.size.width,
  );
  try {
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    return bytes!.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}

/// Abre la hoja de compartir con un PNG temporal que borra al terminar.
Future<void> sharePng(Uint8List png) async {
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/gymlog-progreso.png');
  await file.writeAsBytes(png);
  try {
    await SharePlus.instance.share(ShareParams(files: [XFile(file.path)]));
  } finally {
    if (await file.exists()) await file.delete();
  }
}

/// Guarda en la galería. Devuelve false si el usuario niega el permiso.
/// El permiso solo se pide aquí (Android 10+ no lo necesita).
Future<bool> savePng(Uint8List png) async {
  if (!await Gal.hasPermission() && !await Gal.requestPermission()) {
    return false;
  }
  await Gal.putImageBytes(png, name: 'gymlog-progreso');
  return true;
}
