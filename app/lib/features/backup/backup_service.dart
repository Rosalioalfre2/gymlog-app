import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:sqlite3/sqlite3.dart' as sql;

import '../../data/database.dart';

/// Error con mensaje legible en español para mostrar en la UI.
class BackupException implements Exception {
  BackupException(this.message);
  final String message;
  @override
  String toString() => message;
}

const _dbEntry = 'gymlog.sqlite';
const _manifestEntry = 'manifest.json';
const _photosDir = 'photos/';

/// Nombre del zip: gymlog-backup-YYYYMMDD-HHmm.zip
String backupFileName(DateTime t) {
  String p(int n) => n.toString().padLeft(2, '0');
  return 'gymlog-backup-${t.year}${p(t.month)}${p(t.day)}-${p(t.hour)}${p(t.minute)}.zip';
}

/// Respaldo y restauración locales (sin red).
class BackupService {
  BackupService({
    required this.db,
    required this.dbFile,
    required this.photosDir,
    required this.workDir,
    this.reopenDatabase,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  /// Base en uso. Se cierra durante [restoreBackup].
  final AppDatabase db;
  final File dbFile;

  /// Carpeta donde se dejan las fotos restauradas.
  final Directory photosDir;

  /// Carpeta temporal para zips y archivos de trabajo.
  final Directory workDir;

  /// Se llama tras el reemplazo (o su reversión), cuando [db] ya está cerrada,
  /// para que la app reabra la base.
  final Future<void> Function()? reopenDatabase;
  final DateTime Function() _now;

  File get _lastFile => File('${dbFile.parent.path}/last_backup.txt');

  Future<DateTime?> lastBackup() async {
    if (!await _lastFile.exists()) return null;
    return DateTime.tryParse((await _lastFile.readAsString()).trim());
  }

  Future<void> markBackedUp() =>
      _lastFile.writeAsString(_now().toIso8601String());

  /// Crea el zip con una copia consistente de la base y las fotos propias.
  Future<File> createBackup() async {
    await workDir.create(recursive: true);
    final snapshot = File(
      '${workDir.path}/snapshot-${_now().microsecondsSinceEpoch}.sqlite',
    );
    if (await snapshot.exists()) await snapshot.delete();
    try {
      // VACUUM INTO da una copia consistente aunque la base esté en uso.
      await db.customStatement('VACUUM INTO ?', [snapshot.path]);
      final archive = Archive();
      final files = <Map<String, Object>>[];
      void add(String name, Uint8List bytes) {
        archive.add(ArchiveFile.bytes(name, bytes));
        files.add({
          'path': name,
          'sha256': sha256.convert(bytes).toString(),
          'size': bytes.length,
        });
      }

      add(_dbEntry, await snapshot.readAsBytes());
      final photos = <String, String>{};
      var i = 0;
      for (final path in await _photoPaths()) {
        final f = File(path);
        if (!await f.exists()) continue;
        final name = '$_photosDir${i++}_${_basename(path)}';
        add(name, await f.readAsBytes());
        photos[name] = path;
      }
      final manifest = {
        'app': 'gymlog',
        'schemaVersion': db.schemaVersion,
        'createdAt': _now().toUtc().toIso8601String(),
        'files': files,
        'photos': photos,
      };
      archive.add(ArchiveFile.string(_manifestEntry, jsonEncode(manifest)));
      final out = File('${workDir.path}/${backupFileName(_now())}');
      await out.writeAsBytes(ZipEncoder().encodeBytes(archive));
      return out;
    } finally {
      if (await snapshot.exists()) await snapshot.delete();
    }
  }

  Future<Set<String>> _photoPaths() async {
    final rows = await db
        .customSelect(
          "SELECT image AS p FROM exercise WHERE source = 'custom' AND image IS NOT NULL "
          'UNION SELECT photo_path FROM profile WHERE photo_path IS NOT NULL',
        )
        .get();
    return {for (final r in rows) r.read<String>('p')};
  }

  /// Valida el zip y, solo si todo está bien, reemplaza la base actual.
  /// Si algo falla antes del reemplazo, la base actual queda intacta; si falla
  /// después, se recupera el `.bak`.
  Future<void> restoreBackup(File zip) async {
    final v = await _validate(zip);
    final stamp = _now().microsecondsSinceEpoch;
    final stage = Directory('${workDir.path}/restore-$stamp');
    final newDb = File('${dbFile.path}.new');
    final restoredPhotos = Directory('${photosDir.path}/restored-$stamp');
    try {
      await stage.create(recursive: true);
      await newDb.writeAsBytes(v.bytes[_dbEntry]!);
      // Las rutas de fotos apuntan a la carpeta de esta instalación.
      final photoMap = <String, String>{};
      for (final entry in v.photos.entries) {
        await restoredPhotos.create(recursive: true);
        final dest = '${restoredPhotos.path}/${_basename(entry.key)}';
        await File(dest).writeAsBytes(v.bytes[entry.key]!);
        photoMap[entry.value] = dest;
      }
      _checkDatabase(newDb.path, db.schemaVersion);
      _rewritePhotoPaths(newDb.path, photoMap);
      await _swap(newDb);
    } catch (_) {
      if (await restoredPhotos.exists()) {
        await restoredPhotos.delete(recursive: true);
      }
      rethrow;
    } finally {
      if (await newDb.exists()) await newDb.delete();
      if (await stage.exists()) await stage.delete(recursive: true);
    }
  }

  Future<void> _swap(File newDb) async {
    final bak = File('${dbFile.path}.bak');
    await db.close();
    try {
      if (await bak.exists()) await bak.delete();
      if (await dbFile.exists()) await dbFile.rename(bak.path);
      for (final ext in ['-wal', '-shm', '-journal']) {
        final side = File('${dbFile.path}$ext');
        if (await side.exists()) await side.delete();
      }
      await newDb.rename(dbFile.path);
      try {
        _checkDatabase(dbFile.path, db.schemaVersion);
      } catch (_) {
        if (await dbFile.exists()) await dbFile.delete();
        if (await bak.exists()) await bak.rename(dbFile.path);
        throw BackupException(
          'La base restaurada no abrió. Se conservaron tus datos anteriores.',
        );
      }
      if (await bak.exists()) await bak.delete();
    } on BackupException {
      rethrow;
    } on FileSystemException {
      if (!await dbFile.exists() && await bak.exists()) {
        await bak.rename(dbFile.path);
      }
      throw BackupException(
        'No se pudo reemplazar la base. Se conservaron tus datos anteriores.',
      );
    } finally {
      await reopenDatabase?.call();
    }
  }

  Future<_Validated> _validate(File zip) async {
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(await zip.readAsBytes());
    } catch (_) {
      throw BackupException(
        'El archivo no es un respaldo válido (zip ilegible).',
      );
    }
    final bytes = <String, Uint8List>{};
    for (final f in archive) {
      if (!f.isFile) continue;
      if (!_safeName(f.name)) {
        throw BackupException('El respaldo contiene rutas no permitidas.');
      }
      bytes[f.name] = f.content;
    }
    final raw = bytes[_manifestEntry];
    if (raw == null) {
      throw BackupException('Al respaldo le falta manifest.json.');
    }
    final Map<String, dynamic> manifest;
    try {
      manifest = jsonDecode(utf8.decode(raw)) as Map<String, dynamic>;
    } catch (_) {
      throw BackupException('El manifest del respaldo está dañado.');
    }
    final version = manifest['schemaVersion'];
    if (manifest['app'] != 'gymlog' || version is! int) {
      throw BackupException('El archivo no es un respaldo de GymLog.');
    }
    if (version > db.schemaVersion) {
      throw BackupException(
        'El respaldo es de una versión más nueva de GymLog. Actualiza la app para restaurarlo.',
      );
    }
    final listed = <String>{};
    for (final f in (manifest['files'] as List? ?? const [])) {
      final path = f is Map ? f['path'] : null;
      if (path is! String || !_safeName(path)) {
        throw BackupException('El respaldo contiene rutas no permitidas.');
      }
      final data = bytes[path];
      if (data == null) {
        throw BackupException('Falta el archivo $path en el respaldo.');
      }
      if (sha256.convert(data).toString() != f['sha256']) {
        throw BackupException('El archivo $path está alterado o dañado.');
      }
      listed.add(path);
    }
    if (!listed.contains(_dbEntry)) {
      throw BackupException('El respaldo no incluye la base de datos.');
    }
    if (bytes.keys.any((k) => k != _manifestEntry && !listed.contains(k))) {
      throw BackupException('El respaldo contiene archivos no declarados.');
    }
    final photos = <String, String>{};
    final rawPhotos = manifest['photos'];
    if (rawPhotos is Map) {
      for (final e in rawPhotos.entries) {
        if (e.key is! String || e.value is! String || !listed.contains(e.key)) {
          throw BackupException('El manifest del respaldo está dañado.');
        }
        photos[e.key as String] = e.value as String;
      }
    }
    return _Validated(bytes, photos);
  }

  /// Solo se aceptan `manifest.json`, `gymlog.sqlite` y `photos/<archivo>`;
  /// rechaza `..`, rutas absolutas y separadores raros (zip-slip).
  bool _safeName(String name) {
    if (name.contains('\\') || name.startsWith('/') || name.contains(':')) {
      return false;
    }
    final parts = name.split('/');
    if (parts.any((p) => p.isEmpty || p == '.' || p == '..')) return false;
    if (name == _manifestEntry || name == _dbEntry) return true;
    return parts.length == 2 && parts.first == 'photos';
  }

  String _basename(String path) => path.split(RegExp(r'[/\\]')).last;
}

class _Validated {
  _Validated(this.bytes, this.photos);
  final Map<String, Uint8List> bytes;

  /// nombre en zip -> ruta original
  final Map<String, String> photos;
}

void _rewritePhotoPaths(String dbPath, Map<String, String> map) {
  if (map.isEmpty) return;
  final d = _open(dbPath);
  try {
    for (final e in map.entries) {
      d.execute('UPDATE exercise SET image = ? WHERE image = ?', [
        e.value,
        e.key,
      ]);
      d.execute('UPDATE profile SET photo_path = ? WHERE photo_path = ?', [
        e.value,
        e.key,
      ]);
    }
  } on sql.SqliteException {
    throw BackupException('La base del respaldo está dañada.');
  } finally {
    d.close();
  }
}

sql.Database _open(String path) {
  try {
    return sql.sqlite3.open(path);
  } on sql.SqliteException {
    throw BackupException('La base del respaldo está dañada.');
  }
}

void _checkDatabase(String path, int maxVersion) {
  final d = _open(path);
  try {
    final check = d.select('PRAGMA integrity_check');
    if (check.length != 1 || check.first.values.first != 'ok') {
      throw BackupException(
        'La base del respaldo no pasó la verificación de integridad.',
      );
    }
    final version = d.select('PRAGMA user_version').first.values.first as int;
    if (version < 1 || version > maxVersion) {
      throw BackupException(
        'La base del respaldo tiene una versión no compatible.',
      );
    }
  } on sql.SqliteException {
    throw BackupException('La base del respaldo está dañada.');
  } finally {
    d.close();
  }
}
