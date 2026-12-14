import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../theme.dart';
import 'share_card.dart';

/// gymlog-progreso-YYYYMMDD-HHmmss (sin extensión).
String shareFileName(DateTime t) {
  String d(int n, [int w = 2]) => n.toString().padLeft(w, '0');
  return 'gymlog-progreso-${d(t.year, 4)}${d(t.month)}${d(t.day)}'
      '-${d(t.hour)}${d(t.minute)}${d(t.second)}';
}

/// PNG opaco de [boundary] con [shareImageWidth] px de ancho, sobre el
/// fondo de la app (las esquinas redondeadas de la tarjeta no quedan
/// transparentes).
Future<Uint8List> renderPng(RenderRepaintBoundary boundary) async {
  final image = await boundary.toImage(
    pixelRatio: shareImageWidth / boundary.size.width,
  );
  try {
    final rec = ui.PictureRecorder();
    final w = image.width.toDouble(), h = image.height.toDouble();
    final canvas = Canvas(rec, Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()..color = GymColors.fondo,
    );
    canvas.drawImage(image, Offset.zero, Paint());
    final flat = await rec.endRecording().toImage(image.width, image.height);
    try {
      final bytes = await flat.toByteData(format: ui.ImageByteFormat.png);
      return bytes!.buffer.asUint8List();
    } finally {
      flat.dispose();
    }
  } finally {
    image.dispose();
  }
}

/// Abre la hoja de compartir con un PNG temporal que borra al terminar.
Future<void> sharePng(Uint8List png) async {
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/${shareFileName(DateTime.now())}.png');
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
  await Gal.putImageBytes(png, name: shareFileName(DateTime.now()));
  return true;
}
