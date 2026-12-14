import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymlog/data/database.dart';
import 'package:gymlog/features/backup/backup_service.dart';
import 'package:gymlog/units.dart';

void main() {
  late Directory tmp;
  late File dbFile;
  late AppDatabase db;
  late BackupService service;

  AppDatabase openDb() => AppDatabase(NativeDatabase(dbFile));

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('gymlog_backup_');
    dbFile = File('${tmp.path}/gymlog.sqlite');
    db = openDb();
    service = BackupService(
      db: db,
      dbFile: dbFile,
      photosDir: Directory('${tmp.path}/photos'),
      workDir: Directory('${tmp.path}/work'),
      reopenDatabase: () async => db = openDb(),
    );
  });

  tearDown(() async {
    await db.close();
    await tmp.delete(recursive: true);
  });

  Future<List<String>> gymNames() async => [
    for (final g in await db.select(db.gyms).get()) g.name,
  ];

  /// Zip con manifest válido para los archivos dados (hashes correctos).
  File zipOf(
    Map<String, List<int>> files, {
    int schema = 1,
    String name = 'x.zip',
  }) {
    final a = Archive();
    for (final e in files.entries) {
      a.add(ArchiveFile.bytes(e.key, e.value));
    }
    a.add(
      ArchiveFile.string(
        'manifest.json',
        jsonEncode({
          'app': 'gymlog',
          'schemaVersion': schema,
          'createdAt': '2026-01-01T00:00:00Z',
          'files': [
            for (final e in files.entries)
              {
                'path': e.key,
                'sha256': sha256.convert(e.value).toString(),
                'size': e.value.length,
              },
          ],
          'photos': <String, String>{},
        }),
      ),
    );
    return File('${tmp.path}/$name')
      ..writeAsBytesSync(ZipEncoder().encodeBytes(a));
  }

  Future<File> goodBackup() async {
    await db
        .into(db.gyms)
        .insert(GymsCompanion.insert(name: 'Smart Fit', unit: WeightUnit.kg));
    return service.createBackup();
  }

  test(
    'ida y vuelta: datos y fotos vuelven; rutas de fotos reescritas',
    () async {
      final photo = File('${tmp.path}/orig/perfil.jpg')
        ..createSync(recursive: true)
        ..writeAsBytesSync([1, 2, 3]);
      final exPhoto = File('${tmp.path}/orig/press.jpg')
        ..writeAsBytesSync([9, 9]);
      await db
          .into(db.gyms)
          .insert(GymsCompanion.insert(name: 'Smart Fit', unit: WeightUnit.kg));
      await db
          .into(db.profiles)
          .insert(
            ProfilesCompanion.insert(
              id: const Value(1),
              name: 'Carlos',
              photoPath: Value(photo.path),
            ),
          );
      await db
          .into(db.exercises)
          .insert(
            ExercisesCompanion.insert(
              name: 'Press propio',
              kind: ExerciseKind.machine,
              source: ExerciseSource.custom,
              image: Value(exPhoto.path),
            ),
          );
      // Foto de catálogo: no debe incluirse.
      await db
          .into(db.exercises)
          .insert(
            ExercisesCompanion.insert(
              name: 'Catálogo',
              kind: ExerciseKind.machine,
              source: ExerciseSource.catalog,
              image: const Value('catalogo/img.jpg'),
            ),
          );

      final zip = await service.createBackup();
      expect(
        zip.uri.pathSegments.last,
        matches(RegExp(r'^gymlog-backup-\d{8}-\d{4}\.zip$')),
      );
      final names = ZipDecoder()
          .decodeBytes(zip.readAsBytesSync())
          .map((f) => f.name)
          .toList();
      expect(names, containsAll(['manifest.json', 'gymlog.sqlite']));
      expect(names.where((n) => n.startsWith('photos/')), hasLength(2));

      await db
          .into(db.gyms)
          .insert(GymsCompanion.insert(name: 'Posterior', unit: WeightUnit.lb));
      photo.deleteSync();
      await service.restoreBackup(zip);

      expect(await gymNames(), ['Smart Fit']);
      final profile = await db.select(db.profiles).getSingle();
      expect(File(profile.photoPath!).readAsBytesSync(), [1, 2, 3]);
      expect(profile.photoPath, startsWith('${tmp.path}/photos/'));
      final ex = await (db.select(
        db.exercises,
      )..where((e) => e.source.equals('custom'))).getSingle();
      expect(File(ex.image!).readAsBytesSync(), [9, 9]);
      expect(File('${dbFile.path}.bak').existsSync(), isFalse);
    },
  );

  test('zip corrupto: rechazado y base intacta', () async {
    await db
        .into(db.gyms)
        .insert(GymsCompanion.insert(name: 'A', unit: WeightUnit.kg));
    final bad = File('${tmp.path}/bad.zip')
      ..writeAsBytesSync(List.filled(100, 7));
    await expectLater(
      service.restoreBackup(bad),
      throwsA(isA<BackupException>()),
    );
    expect(await gymNames(), ['A']);
  });

  test('hash alterado: rechazado', () async {
    final zip = await goodBackup();
    final a = ZipDecoder().decodeBytes(zip.readAsBytesSync());
    final out = Archive();
    for (final f in a) {
      out.add(
        f.name == 'gymlog.sqlite'
            ? ArchiveFile.bytes(f.name, [...f.content, 0])
            : ArchiveFile.bytes(f.name, f.content),
      );
    }
    final tampered = File('${tmp.path}/t.zip')
      ..writeAsBytesSync(ZipEncoder().encodeBytes(out));
    await expectLater(
      service.restoreBackup(tampered),
      throwsA(
        isA<BackupException>().having(
          (e) => e.message,
          'm',
          contains('alterado'),
        ),
      ),
    );
    expect(await gymNames(), ['Smart Fit']);
  });

  test('zip-slip: rutas con .. o absolutas rechazadas', () async {
    final bytes = await (await goodBackup()).readAsBytes();
    final sqlite = ZipDecoder()
        .decodeBytes(bytes)
        .firstWhere((f) => f.name == 'gymlog.sqlite')
        .content;
    for (final evil in [
      '../evil.txt',
      '/etc/evil.txt',
      'photos/../../evil.txt',
      r'..\evil.txt',
    ]) {
      final zip = zipOf({
        'gymlog.sqlite': sqlite,
        evil: [1],
      });
      await expectLater(
        service.restoreBackup(zip),
        throwsA(
          isA<BackupException>().having(
            (e) => e.message,
            'm',
            contains('rutas'),
          ),
        ),
        reason: evil,
      );
    }
    expect(File('${tmp.path}/../evil.txt').existsSync(), isFalse);
  });

  test('esquema futuro rechazado', () async {
    final sqlite = ZipDecoder()
        .decodeBytes((await (await goodBackup()).readAsBytes()))
        .firstWhere((f) => f.name == 'gymlog.sqlite')
        .content;
    final zip = zipOf({'gymlog.sqlite': sqlite}, schema: db.schemaVersion + 1);
    await expectLater(
      service.restoreBackup(zip),
      throwsA(
        isA<BackupException>().having(
          (e) => e.message,
          'm',
          contains('más nueva'),
        ),
      ),
    );
    expect(await gymNames(), ['Smart Fit']);
  });

  test('base inválida con hashes correctos: restauración falla y deja la base intacta', () async {
    await db
        .into(db.gyms)
        .insert(GymsCompanion.insert(name: 'A', unit: WeightUnit.kg));
    final before = dbFile.readAsBytesSync();
    final zip = zipOf({'gymlog.sqlite': List.filled(4096, 42)});
    await expectLater(
      service.restoreBackup(zip),
      throwsA(isA<BackupException>()),
    );
    expect(await gymNames(), ['A']);
    expect(dbFile.readAsBytesSync(), before);
    expect(File('${dbFile.path}.new').existsSync(), isFalse);
  });

  test('último respaldo se guarda localmente', () async {
    expect(await service.lastBackup(), isNull);
    await service.markBackedUp();
    expect(await service.lastBackup(), isNotNull);
  });
}
