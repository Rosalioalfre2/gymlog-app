import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymlog/data/database.dart';
import 'package:gymlog/data/repositories.dart';
import 'package:gymlog/features/backup/backup_service.dart';
import 'package:gymlog/units.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqlite3/sqlite3.dart' as sql;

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
      reopenDatabase: (_) async => db = openDb(),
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

  Uint8List sqliteOf(File zip) => ZipDecoder()
      .decodeBytes(zip.readAsBytesSync())
      .firstWhere((f) => f.name == 'gymlog.sqlite')
      .content;

  group('recoverInterruptedRestore', () {
    test('sin base y con .bak: recupera la base anterior', () async {
      await db
          .into(db.gyms)
          .insert(GymsCompanion.insert(name: 'A', unit: WeightUnit.kg));
      await db.close();
      dbFile.renameSync('${dbFile.path}.bak');
      File('${dbFile.path}.new').writeAsBytesSync([1]);
      await recoverInterruptedRestore(tmp);
      expect(dbFile.existsSync(), isTrue);
      expect(File('${dbFile.path}.bak').existsSync(), isFalse);
      expect(File('${dbFile.path}.new').existsSync(), isFalse);
      db = openDb();
      expect(await gymNames(), ['A']);
    });

    test('sin base y solo .new: lo usa', () async {
      await gymNames();
      await db.close();
      dbFile.renameSync('${dbFile.path}.new');
      await recoverInterruptedRestore(tmp);
      expect(dbFile.existsSync(), isTrue);
      db = openDb();
    });

    test('con base: no toca nada', () async {
      await db
          .into(db.gyms)
          .insert(GymsCompanion.insert(name: 'A', unit: WeightUnit.kg));
      File('${dbFile.path}.bak').writeAsBytesSync([7]);
      await recoverInterruptedRestore(tmp);
      expect(File('${dbFile.path}.bak').existsSync(), isTrue);
      expect(await gymNames(), ['A']);
    });

    test('.bak previo no se borra si la base actual no abre', () async {
      final zip = await goodBackup();
      File('${dbFile.path}.bak').writeAsBytesSync([7, 7]);
      dbFile.writeAsBytesSync(List.filled(2048, 1));
      await expectLater(
        service.restoreBackup(zip),
        throwsA(
          isA<BackupException>().having(
            (e) => e.message,
            'm',
            contains('pendiente'),
          ),
        ),
      );
      expect(File('${dbFile.path}.bak').readAsBytesSync(), [7, 7]);
    });
  });

  test('si reopen falla: revierte al .bak, reabre y avisa', () async {
    final zip = await goodBackup();
    await db
        .into(db.gyms)
        .insert(GymsCompanion.insert(name: 'Posterior', unit: WeightUnit.kg));
    final msgs = <String>[];
    var calls = 0;
    service = BackupService(
      db: db,
      dbFile: dbFile,
      photosDir: Directory('${tmp.path}/photos'),
      workDir: Directory('${tmp.path}/work'),
      reopenDatabase: (m) async {
        msgs.add(m);
        if (calls++ == 0) throw StateError('migración rota');
        db = openDb();
      },
    );
    await expectLater(
      service.restoreBackup(zip),
      throwsA(isA<BackupException>()),
    );
    expect(msgs, ['Datos restaurados', contains('conservaron')]);
    expect(await gymNames(), ['Smart Fit', 'Posterior']);
    expect(File('${dbFile.path}.bak').existsSync(), isFalse);
  });

  test('suspendUi se llama antes de cerrar la base', () async {
    final zip = await goodBackup();
    var suspended = false;
    service = BackupService(
      db: db,
      dbFile: dbFile,
      photosDir: Directory('${tmp.path}/photos'),
      workDir: Directory('${tmp.path}/work'),
      suspendUi: () async => suspended = true,
      reopenDatabase: (_) async {
        expect(suspended, isTrue);
        db = openDb();
      },
    );
    await service.restoreBackup(zip);
    expect(suspended, isTrue);
  });

  test('prefs: unidad, compartir y gimnasio activo por nombre', () async {
    SharedPreferences.setMockInitialValues({
      'preferred_unit': 'lb',
      'share.perfil': false,
      'share.period': 2,
      'otra_cosa': 'x',
    });
    final sp = await SharedPreferences.getInstance();
    await db
        .into(db.gyms)
        .insert(GymsCompanion.insert(name: 'Otro', unit: WeightUnit.kg));
    final id = await db
        .into(db.gyms)
        .insert(GymsCompanion.insert(name: 'Smart Fit', unit: WeightUnit.lb));
    await sp.setInt('active_gym_id', id);
    service = BackupService(
      db: db,
      dbFile: dbFile,
      photosDir: Directory('${tmp.path}/photos'),
      workDir: Directory('${tmp.path}/work'),
      prefs: sp,
      reopenDatabase: (_) async => db = openDb(),
    );
    final zip = await service.createBackup();
    final names = ZipDecoder()
        .decodeBytes(zip.readAsBytesSync())
        .map((f) => f.name);
    expect(names, contains('prefs.json'));

    // Otro dispositivo: ids distintos y preferencias distintas.
    await db.delete(db.gyms).go();
    await db
        .into(db.gyms)
        .insert(GymsCompanion.insert(name: 'Relleno', unit: WeightUnit.kg));
    await sp.setString('preferred_unit', 'kg');
    await sp.setBool('share.perfil', true);
    await sp.setInt('active_gym_id', 1);
    await service.restoreBackup(zip);

    expect(sp.getString('preferred_unit'), 'lb');
    expect(sp.getBool('share.perfil'), false);
    expect(sp.getInt('share.period'), 2);
    final gym = await (db.select(
      db.gyms,
    )..where((g) => g.name.equals('Smart Fit'))).getSingle();
    expect(sp.getInt('active_gym_id'), gym.id);
  });

  test('foto que ya no existe se omite sin fallar', () async {
    await db
        .into(db.profiles)
        .insert(
          ProfilesCompanion.insert(
            id: const Value(1),
            name: 'C',
            photoPath: Value('${tmp.path}/no_existe.jpg'),
          ),
        );
    final zip = await service.createBackup();
    final names = ZipDecoder()
        .decodeBytes(zip.readAsBytesSync())
        .map((f) => f.name);
    expect(names.where((n) => n.startsWith('photos/')), isEmpty);
  });

  test('base con datos inconsistentes (foreign_key_check) rechazada', () async {
    final src = sqliteOf(await goodBackup());
    final f = File('${tmp.path}/fk.sqlite')..writeAsBytesSync(src);
    final d = sql.sqlite3.open(f.path);
    d.execute('PRAGMA foreign_keys = OFF');
    d.execute(
      "INSERT INTO workout (date, time_slot, gym_id) VALUES (1, 'tarde', 999)",
    );
    d.close();
    final zip = zipOf({
      'gymlog.sqlite': f.readAsBytesSync(),
    }, schema: db.schemaVersion);
    await expectLater(
      service.restoreBackup(zip),
      throwsA(
        isA<BackupException>().having(
          (e) => e.message,
          'm',
          contains('inconsistentes'),
        ),
      ),
    );
    expect(await gymNames(), ['Smart Fit']);
  });

  test('base sin las 6 tablas rechazada', () async {
    final f = File('${tmp.path}/min.sqlite');
    final d = sql.sqlite3.open(f.path);
    d.execute('CREATE TABLE gym (id INTEGER PRIMARY KEY)');
    d.execute('PRAGMA user_version = 1');
    d.close();
    final zip = zipOf({'gymlog.sqlite': f.readAsBytesSync()}, schema: 1);
    await expectLater(
      service.restoreBackup(zip),
      throwsA(
        isA<BackupException>().having(
          (e) => e.message,
          'm',
          contains('faltan tablas'),
        ),
      ),
    );
  });

  test('límites: demasiadas entradas o demasiado grande', () async {
    final sqlite = sqliteOf(await goodBackup());
    BackupService limited({
      int entries = 2000,
      int bytes = 500 * 1024 * 1024,
    }) => BackupService(
      db: db,
      dbFile: dbFile,
      photosDir: Directory('${tmp.path}/photos'),
      workDir: Directory('${tmp.path}/work'),
      maxEntries: entries,
      maxUncompressedBytes: bytes,
    );
    final many = zipOf({
      'gymlog.sqlite': sqlite,
      for (var i = 0; i < 5; i++) 'photos/$i.jpg': [i],
    });
    await expectLater(
      limited(entries: 4).restoreBackup(many),
      throwsA(
        isA<BackupException>().having(
          (e) => e.message,
          'm',
          contains('demasiados'),
        ),
      ),
    );
    final big = zipOf({'gymlog.sqlite': sqlite}, name: 'big.zip');
    await expectLater(
      limited(bytes: 1000).restoreBackup(big),
      throwsA(
        isA<BackupException>().having(
          (e) => e.message,
          'm',
          contains('grande'),
        ),
      ),
    );
    expect(await gymNames(), ['Smart Fit']);
  });

  test('fotos por encima del límite: error claro al respaldar', () async {
    final photo = File('${tmp.path}/g.jpg')
      ..writeAsBytesSync(List.filled(100, 1));
    await db
        .into(db.profiles)
        .insert(
          ProfilesCompanion.insert(
            id: const Value(1),
            name: 'C',
            photoPath: Value(photo.path),
          ),
        );
    final small = BackupService(
      db: db,
      dbFile: dbFile,
      photosDir: Directory('${tmp.path}/photos'),
      workDir: Directory('${tmp.path}/work'),
      maxPhotosBytes: 10,
    );
    await expectLater(small.createBackup(), throwsA(isA<BackupException>()));
  });

  test(
    'ida y vuelta con ejercicio de 2 fotos: ambas se respaldan y restauran',
    () async {
      final f1 = File('${tmp.path}/orig/ex_1.jpg')
        ..createSync(recursive: true)
        ..writeAsBytesSync([10, 20, 30]);
      final f2 = File('${tmp.path}/orig/ex_2.jpg')
        ..writeAsBytesSync([40, 50, 60, 70]);
      final exId = await db
          .into(db.exercises)
          .insert(
            ExercisesCompanion.insert(
              name: 'Máquina del gym',
              kind: ExerciseKind.machine,
              source: ExerciseSource.custom,
            ),
          );
      await ExercisePhotoRepository(db).saveAll(exId, [f1.path, f2.path]);

      final zip = await service.createBackup();
      final names = ZipDecoder()
          .decodeBytes(zip.readAsBytesSync())
          .map((f) => f.name)
          .toList();
      expect(names.where((n) => n.startsWith('photos/')), hasLength(2));

      // Borra originales y datos actuales antes de restaurar.
      f1.deleteSync();
      f2.deleteSync();
      await db.delete(db.exercises).go();

      await service.restoreBackup(zip);

      final restoredEx = await (db.select(
        db.exercises,
      )..where((e) => e.name.equals('Máquina del gym'))).getSingle();
      final restoredPhotos = await ExercisePhotoRepository(
        db,
      ).of(restoredEx.id);
      expect(restoredPhotos, hasLength(2));
      expect(restoredEx.image, restoredPhotos.first.path);
      expect(restoredPhotos[0].path, startsWith('${tmp.path}/photos/'));
      expect(restoredPhotos[1].path, startsWith('${tmp.path}/photos/'));
      expect(File(restoredPhotos[0].path).readAsBytesSync(), [10, 20, 30]);
      expect(File(restoredPhotos[1].path).readAsBytesSync(), [40, 50, 60, 70]);
    },
  );

  test('manifest con foto apuntando fuera de photos/ es rechazado', () async {
    final sqlite = sqliteOf(await goodBackup());
    final a = Archive()
      ..add(ArchiveFile.bytes('gymlog.sqlite', sqlite))
      ..add(
        ArchiveFile.string(
          'manifest.json',
          jsonEncode({
            'app': 'gymlog',
            'schemaVersion': db.schemaVersion,
            'createdAt': '2026-01-01T00:00:00Z',
            'files': [
              {
                'path': 'gymlog.sqlite',
                'sha256': sha256.convert(sqlite).toString(),
                'size': sqlite.length,
              },
            ],
            'photos': {'gymlog.sqlite': '/orig/a.jpg'},
          }),
        ),
      );
    final bad = File('${tmp.path}/bad_photo_key.zip')
      ..writeAsBytesSync(ZipEncoder().encodeBytes(a));
    await expectLater(
      service.restoreBackup(bad),
      throwsA(isA<BackupException>()),
    );
  });

  test('ida y vuelta conserva activity_logs con todos sus campos', () async {
    final repo = ActivityLogRepository(db);
    await repo.add(
      day: DateTime(2026, 12, 14),
      activityId: 'swim',
      durationSec: 2700,
      distanceM: 1500,
      laps: 30,
      caloriesKcal: 380,
      createdAt: DateTime(2026, 12, 14, 10),
    );
    await repo.add(
      day: DateTime(2026, 12, 15),
      activityId: 'walk',
      durationSec: 1800,
      distanceM: 2500,
      steps: 3200,
      caloriesKcal: 120,
      createdAt: DateTime(2026, 12, 15, 8),
    );

    final zip = await service.createBackup();
    // Borrar los registros actuales y restaurar desde el respaldo.
    await db.delete(db.activityLogs).go();
    expect(await ActivityLogRepository(db).recent(), isEmpty);

    await service.restoreBackup(zip);

    final restored = await ActivityLogRepository(db).recent();
    expect(restored, hasLength(2));
    expect(restored[0].activityId, 'walk');
    expect(restored[0].durationSec, 1800);
    expect(restored[0].distanceM, 2500);
    expect(restored[0].steps, 3200);
    expect(restored[0].caloriesKcal, 120);
    expect(restored[1].activityId, 'swim');
    expect(restored[1].durationSec, 2700);
    expect(restored[1].distanceM, 1500);
    expect(restored[1].laps, 30);
    expect(restored[1].caloriesKcal, 380);
  });

  test(
    'ida y vuelta conserva body_measurements y preferencia measurement_unit',
    () async {
      SharedPreferences.setMockInitialValues({'measurement_unit': 'in'});
      final sp = await SharedPreferences.getInstance();
      final svcWithPrefs = BackupService(
        db: db,
        dbFile: dbFile,
        photosDir: Directory('${tmp.path}/photos'),
        workDir: Directory('${tmp.path}/work'),
        prefs: sp,
        reopenDatabase: (_) async => db = openDb(),
      );

      final repo = BodyMeasurementRepository(db);
      await repo.add(
        day: DateTime(2026, 10, 12),
        weight: const EnteredWeight(82, WeightUnit.kg),
        waist: const EnteredLength(96, MeasurementUnit.cm),
        chest: const EnteredLength(104, MeasurementUnit.cm),
        arm: const EnteredLength(35, MeasurementUnit.cm),
      );
      await repo.add(
        day: DateTime(2026, 12, 15),
        weight: const EnteredWeight(172.8, WeightUnit.lb),
        waist: const EnteredLength(33, MeasurementUnit.inch),
        hip: const EnteredLength(38.5, MeasurementUnit.inch),
        thigh: const EnteredLength(22.5, MeasurementUnit.inch),
        calf: const EnteredLength(15, MeasurementUnit.inch),
      );

      final zip = await svcWithPrefs.createBackup();
      await db.delete(db.bodyMeasurements).go();
      await sp.setString('measurement_unit', 'cm');
      expect(await BodyMeasurementRepository(db).allAscending(), isEmpty);

      await svcWithPrefs.restoreBackup(zip);

      final restored = await BodyMeasurementRepository(db).allAscending();
      expect(restored, hasLength(2));
      expect(restored[0].day, DateTime(2026, 10, 12));
      expect(restored[0].weightKg, 82);
      expect(restored[0].waistCm, 96);
      expect(restored[0].chestCm, 104);
      expect(restored[0].armCm, 35);
      expect(restored[0].enteredLengthUnit, MeasurementUnit.cm);

      expect(restored[1].day, DateTime(2026, 12, 15));
      expect(restored[1].weightKg, closeTo(172.8 * kgPerLb, 1e-9));
      expect(restored[1].enteredWeight, 172.8);
      expect(restored[1].enteredWeightUnit, WeightUnit.lb);
      expect(restored[1].waistCm, closeTo(33 * cmPerInch, 1e-9));
      expect(restored[1].enteredWaist, 33);
      expect(restored[1].hipCm, closeTo(38.5 * cmPerInch, 1e-9));
      expect(restored[1].thighCm, closeTo(22.5 * cmPerInch, 1e-9));
      expect(restored[1].calfCm, closeTo(15 * cmPerInch, 1e-9));
      expect(restored[1].enteredLengthUnit, MeasurementUnit.inch);

      expect(sp.getString('measurement_unit'), 'in');
    },
  );
}
