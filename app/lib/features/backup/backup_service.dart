import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
const _prefsEntry = 'prefs.json';
const _photosDir = 'photos/';
const _tables = {
  'gym',
  'exercise',
  'workout',
  'workout_exercise',
  'set_entry',
  'profile',
};
const _mb = 1024 * 1024;

/// Nombre del zip: gymlog-backup-YYYYMMDD-HHmm.zip
String backupFileName(DateTime t) {
  String p(int n) => n.toString().padLeft(2, '0');
  return 'gymlog-backup-${t.year}${p(t.month)}${p(t.day)}-${p(t.hour)}${p(t.minute)}.zip';
}

/// Si una restauración murió a mitad del reemplazo (sin `gymlog.sqlite` pero
/// con `.bak`), devuelve la base anterior. Llamar antes de abrir la base.
Future<void> recoverInterruptedRestore(Directory dir) async {
  final db = File('${dir.path}/gymlog.sqlite');
  final bak = File('${db.path}.bak');
  final fresh = File('${db.path}.new');
  if (!await db.exists()) {
    if (await bak.exists()) {
      await bak.rename(db.path);
    } else if (await fresh.exists()) {
      await fresh.rename(db.path);
    }
  }
  if (await db.exists() && await fresh.exists()) await fresh.delete();
}

/// Respaldo y restauración locales (sin red).
class BackupService {
  BackupService({
    required this.db,
    required this.dbFile,
    required this.photosDir,
    required this.workDir,
    this.reopenDatabase,
    this.suspendUi,
    this.prefs,
    this.maxEntries = 2000,
    this.maxUncompressedBytes = 500 * _mb,
    this.maxPhotosBytes = 200 * _mb,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  /// Base en uso. Se cierra durante [restoreBackup].
  final AppDatabase db;
  final File dbFile;

  /// Carpeta donde se dejan las fotos restauradas.
  final Directory photosDir;

  /// Carpeta temporal para zips y archivos de trabajo.
  final Directory workDir;

  /// Reabre la base tras el reemplazo (o su reversión), con el mensaje que la
  /// app debe mostrar al usuario. Si lanza, se revierte al `.bak`.
  final Future<void> Function(String message)? reopenDatabase;

  /// Se llama justo antes de cerrar [db]: la app debe desmontar las pantallas
  /// que la usan.
  final Future<void> Function()? suspendUi;

  /// Preferencias (unidad, gimnasio activo, opciones de compartir) a incluir.
  final SharedPreferences? prefs;
  final int maxEntries;
  final int maxUncompressedBytes;
  final int maxPhotosBytes;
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
      // Rutas y gimnasio activo salen del snapshot, no de la base viva.
      final (photoPaths, activeGymName) = _readSnapshot(snapshot.path);
      final photos = <String, String>{};
      var i = 0;
      var photoBytes = 0;
      for (final path in photoPaths) {
        final f = File(path);
        if (!await f.exists()) continue;
        photoBytes += await f.length();
        if (photoBytes > maxPhotosBytes) {
          throw BackupException(
            'Las fotos ocupan demasiado (más de ${maxPhotosBytes ~/ _mb} MB) para un respaldo.',
          );
        }
        final name = '$_photosDir${i++}_${_basename(path)}';
        add(name, await f.readAsBytes());
        photos[name] = path;
      }
      final prefsJson = _prefsJson(activeGymName);
      if (prefsJson != null) add(_prefsEntry, utf8.encode(prefsJson));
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

  (Set<String>, String?) _readSnapshot(String path) {
    final d = sql.sqlite3.open(path, mode: sql.OpenMode.readOnly);
    try {
      final hasExercisePhotos = d
          .select(
            "SELECT 1 FROM sqlite_master WHERE type='table' AND name='exercise_photos'",
          )
          .isNotEmpty;
      final photosQuery = hasExercisePhotos
          ? "SELECT image AS p FROM exercise WHERE source = 'custom' AND image IS NOT NULL "
                'UNION SELECT ep.path AS p FROM exercise_photos ep '
                'JOIN exercise e ON e.id = ep.exercise_id '
                "WHERE e.source = 'custom' "
                'UNION SELECT photo_path AS p FROM profile WHERE photo_path IS NOT NULL'
          : "SELECT image AS p FROM exercise WHERE source = 'custom' AND image IS NOT NULL "
                'UNION SELECT photo_path AS p FROM profile WHERE photo_path IS NOT NULL';
      final rows = d.select(photosQuery);
      final id = prefs?.getInt('active_gym_id');
      String? gym;
      if (id != null) {
        final r = d.select('SELECT name FROM gym WHERE id = ?', [id]);
        if (r.isNotEmpty) gym = r.first['name'] as String;
      }
      return ({for (final r in rows) r['p'] as String}, gym);
    } finally {
      d.close();
    }
  }

  String? _prefsJson(String? activeGymName) {
    final p = prefs;
    if (p == null) return null;
    final m = <String, Object>{};
    for (final k in p.getKeys()) {
      if (k == 'preferred_unit' ||
          k == 'measurement_unit' ||
          k == 'language' ||
          k.startsWith('share.')) {
        final v = p.get(k);
        if (v != null) m[k] = v;
      }
    }
    if (activeGymName != null) m['active_gym_name'] = activeGymName;
    return jsonEncode(m);
  }

  /// Valida el zip y, solo si todo está bien, reemplaza la base actual.
  /// Si algo falla antes del reemplazo, la base actual queda intacta; si falla
  /// después, se recupera el `.bak`.
  Future<void> restoreBackup(File zip) async {
    final v = await _validate(zip);
    final stamp = _now().microsecondsSinceEpoch;
    final newDb = File('${dbFile.path}.new');
    final restoredPhotos = Directory('${photosDir.path}/restored-$stamp');
    var swapped = false;
    try {
      await newDb.writeAsBytes(v.bytes[_dbEntry]!);
      _checkDatabase(newDb.path, db.schemaVersion);
      final photoMap = <String, String>{};
      if (v.photos.isNotEmpty) {
        await restoredPhotos.create(recursive: true);
        final canonicalPhotosDir = await restoredPhotos.resolveSymbolicLinks();
        for (final entry in v.photos.entries) {
          final fileName = _basename(entry.key);
          if (fileName.isEmpty ||
              fileName == '.' ||
              fileName == '..' ||
              fileName.contains('/') ||
              fileName.contains('\\')) {
            throw BackupException('El respaldo contiene rutas no permitidas.');
          }
          final destFile = File('$canonicalPhotosDir/$fileName');
          if (destFile.parent.path != canonicalPhotosDir) {
            throw BackupException('El respaldo contiene rutas no permitidas.');
          }
          await destFile.writeAsBytes(v.bytes[entry.key]!);
          photoMap[entry.value] = destFile.path;
        }
      }
      // Las rutas de fotos apuntan a la carpeta de esta instalación.
      final gymId = _rewrite(newDb.path, photoMap, v.prefs['active_gym_name']);
      // Comprobar que la base actual abre antes de tocar un `.bak` previo.
      final bak = File('${dbFile.path}.bak');
      if (await bak.exists()) {
        try {
          _checkDatabase(dbFile.path, db.schemaVersion);
        } on BackupException {
          throw BackupException(
            'Hay una copia anterior pendiente y la base actual no es válida. No se restauró nada.',
          );
        }
      }
      await _swap(newDb);
      swapped = true;
      await _applyPrefs(v.prefs, gymId);
    } catch (_) {
      if (!swapped && await restoredPhotos.exists()) {
        await restoredPhotos.delete(recursive: true);
      }
      rethrow;
    } finally {
      if (await newDb.exists()) await newDb.delete();
    }
  }

  Future<void> _applyPrefs(Map<String, Object?> m, int? gymId) async {
    final p = prefs;
    if (p == null) return;
    for (final e in m.entries) {
      final k = e.key, val = e.value;
      if (k != 'preferred_unit' &&
          k != 'measurement_unit' &&
          k != 'language' &&
          !k.startsWith('share.')) {
        continue;
      }
      if (val is String) await p.setString(k, val);
      if (val is bool) await p.setBool(k, val);
      if (val is int) await p.setInt(k, val);
      if (val is double) await p.setDouble(k, val);
    }
    if (gymId != null) {
      await p.setInt('active_gym_id', gymId);
    } else {
      await p.remove('active_gym_id');
    }
  }

  Future<void> _swap(File newDb) async {
    final bak = File('${dbFile.path}.bak');
    await suspendUi?.call();
    await db.close();
    Future<void> rollback() async {
      if (await dbFile.exists()) await dbFile.delete();
      if (await bak.exists()) await bak.rename(dbFile.path);
    }

    try {
      if (await bak.exists()) await bak.delete();
      if (await dbFile.exists()) await dbFile.rename(bak.path);
      for (final ext in ['-wal', '-shm', '-journal']) {
        final side = File('${dbFile.path}$ext');
        if (await side.exists()) await side.delete();
      }
      await newDb.rename(dbFile.path);
      _checkDatabase(dbFile.path, db.schemaVersion);
    } catch (e) {
      await rollback();
      await reopenDatabase?.call(
        'No se pudo restaurar. Se conservaron tus datos anteriores.',
      );
      throw BackupException(
        e is BackupException
            ? 'La base restaurada no abrió. Se conservaron tus datos anteriores.'
            : 'No se pudo reemplazar la base. Se conservaron tus datos anteriores.',
      );
    }
    try {
      await reopenDatabase?.call('Datos restaurados');
    } catch (_) {
      await rollback();
      try {
        await reopenDatabase?.call(
          'No se pudo abrir la base restaurada. Se conservaron tus datos anteriores.',
        );
      } catch (_) {
        throw BackupException(
          'No se pudo abrir la base. Cierra y vuelve a abrir GymLog.',
        );
      }
      throw BackupException(
        'La base restaurada no se pudo abrir. Se conservaron tus datos anteriores.',
      );
    }
    if (await bak.exists()) await bak.delete();
  }

  Future<_Validated> _validate(File zip) async {
    if (await zip.length() > maxUncompressedBytes) {
      throw BackupException('El respaldo es demasiado grande.');
    }
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(await zip.readAsBytes());
    } catch (_) {
      throw BackupException(
        'El archivo no es un respaldo válido (zip ilegible).',
      );
    }
    // Tamaños declarados: se revisan antes de descomprimir nada (zip bomb).
    var total = 0;
    var count = 0;
    for (final f in archive) {
      if (++count > maxEntries) {
        throw BackupException('El respaldo tiene demasiados archivos.');
      }
      total += f.size;
      if (total > maxUncompressedBytes) {
        throw BackupException('El respaldo es demasiado grande.');
      }
    }
    final bytes = <String, Uint8List>{};
    for (final f in archive) {
      if (!f.isFile) continue;
      if (!_safeName(f.name)) {
        throw BackupException('El respaldo contiene rutas no permitidas.');
      }
      final data = f.content;
      if (data.length != f.size) {
        throw BackupException('El archivo ${f.name} está dañado.');
      }
      bytes[f.name] = data;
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
    var photoBytes = 0;
    if (rawPhotos is Map) {
      for (final e in rawPhotos.entries) {
        final key = e.key;
        final value = e.value;
        if (key is! String ||
            value is! String ||
            !key.startsWith(_photosDir) ||
            !_safeName(key) ||
            !listed.contains(key)) {
          throw BackupException('El manifest del respaldo está dañado.');
        }
        photoBytes += bytes[key]!.length;
        if (photoBytes > maxPhotosBytes) {
          throw BackupException(
            'Las fotos del respaldo superan el límite permitido.',
          );
        }
        photos[key] = value;
      }
    }
    var prefsMap = <String, Object?>{};
    final rawPrefs = bytes[_prefsEntry];
    if (rawPrefs != null) {
      try {
        prefsMap = Map<String, Object?>.from(
          jsonDecode(utf8.decode(rawPrefs)) as Map,
        );
      } catch (_) {
        throw BackupException('Las preferencias del respaldo están dañadas.');
      }
    }
    return _Validated(bytes, photos, prefsMap);
  }

  /// Solo se aceptan `manifest.json`, `gymlog.sqlite`, `prefs.json` y
  /// `photos/<archivo>`; rechaza `..`, rutas absolutas y separadores raros
  /// (zip-slip).
  bool _safeName(String name) {
    if (name.contains('\\') ||
        name.startsWith('/') ||
        name.contains(':') ||
        name.contains('\x00')) {
      return false;
    }
    final parts = name.split('/');
    if (parts.any((p) => p.isEmpty || p == '.' || p == '..')) return false;
    if (name == _manifestEntry || name == _dbEntry || name == _prefsEntry) {
      return true;
    }
    return parts.length == 2 && parts.first == 'photos';
  }

  String _basename(String path) => path.split(RegExp(r'[/\\]')).last;
}

class _Validated {
  _Validated(this.bytes, this.photos, this.prefs);
  final Map<String, Uint8List> bytes;

  /// nombre en zip -> ruta original
  final Map<String, String> photos;
  final Map<String, Object?> prefs;
}

/// Reescribe rutas de fotos y devuelve el id del gimnasio activo (por nombre).
int? _rewrite(String dbPath, Map<String, String> map, Object? gymName) {
  final d = _open(dbPath);
  try {
    final hasExercisePhotos = d
        .select(
          "SELECT 1 FROM sqlite_master WHERE type='table' AND name='exercise_photos'",
        )
        .isNotEmpty;
    for (final e in map.entries) {
      d.execute('UPDATE exercise SET image = ? WHERE image = ?', [
        e.value,
        e.key,
      ]);
      if (hasExercisePhotos) {
        d.execute('UPDATE exercise_photos SET path = ? WHERE path = ?', [
          e.value,
          e.key,
        ]);
      }
      d.execute('UPDATE profile SET photo_path = ? WHERE photo_path = ?', [
        e.value,
        e.key,
      ]);
    }
    if (gymName is! String) return null;
    final r = d.select('SELECT id FROM gym WHERE name = ? ORDER BY id', [
      gymName,
    ]);
    return r.isEmpty ? null : r.first['id'] as int;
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
    if (d.select('PRAGMA foreign_key_check').isNotEmpty) {
      throw BackupException('La base del respaldo tiene datos inconsistentes.');
    }
    final version = d.select('PRAGMA user_version').first.values.first as int;
    if (version < 1 || version > maxVersion) {
      throw BackupException(
        'La base del respaldo tiene una versión no compatible.',
      );
    }
    final have = {
      for (final r in d.select(
        "SELECT name FROM sqlite_master WHERE type='table'",
      ))
        r['name'] as String,
    };
    final requiredTables = {
      ..._tables,
      if (version >= 3) 'exercise_photos',
      if (version >= 4) 'activity_logs',
      if (version >= 5) 'body_measurements',
      if (version >= 7) ...['routine', 'routine_exercise'],
    };
    if (!have.containsAll(requiredTables)) {
      throw BackupException('A la base del respaldo le faltan tablas.');
    }
  } on sql.SqliteException {
    throw BackupException('La base del respaldo está dañada.');
  } finally {
    d.close();
  }
}
