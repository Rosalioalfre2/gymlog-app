import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Elige una foto y la copia a la carpeta de documentos de la app.
/// Devuelve la ruta permanente (nunca la temporal del selector) o null si se canceló.
typedef PhotoPicker = Future<String?> Function(ImageSource source);

Future<String?> pickAndStorePhoto(ImageSource source) async {
  final picked = await ImagePicker().pickImage(
    source: source,
    maxWidth: 1024,
    imageQuality: 85,
  );
  if (picked == null) return null;
  final dir = Directory(
    '${(await getApplicationDocumentsDirectory()).path}/profile',
  );
  await dir.create(recursive: true);
  final dest = '${dir.path}/photo_${DateTime.now().millisecondsSinceEpoch}.jpg';
  await File(picked.path).copy(dest);
  return dest;
}
