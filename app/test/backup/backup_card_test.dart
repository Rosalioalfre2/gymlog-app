import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymlog/data/database.dart';
import 'package:gymlog/features/backup/backup_card.dart';
import 'package:gymlog/features/backup/backup_service.dart';
import 'package:gymlog/features/backup/drive_gateway.dart';
import 'package:gymlog/theme.dart';

import 'fake_drive_gateway.dart';

void main() {
  late Directory tmp;
  late AppDatabase db;
  late BackupService service;
  late FakeDriveGateway gateway;
  var restored = 0;

  setUp(() async {
    // Directorio y base real: createBackup/restore usan E/S y hilos reales.
    tmp = Directory.systemTemp.createTempSync('gymlog_card_');
    final dbFile = File('${tmp.path}/gymlog.sqlite');
    db = AppDatabase(NativeDatabase(dbFile));
    service = BackupService(
      db: db,
      dbFile: dbFile,
      photosDir: Directory('${tmp.path}/photos'),
      workDir: Directory('${tmp.path}/work'),
      reopenDatabase: (_) async => db = AppDatabase(NativeDatabase(dbFile)),
    );
    gateway = FakeDriveGateway();
    restored = 0;
  });

  tearDown(() async {
    await db.close();
    tmp.deleteSync(recursive: true);
  });

  Future<void> pump(WidgetTester t) async {
    await t.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: BackupCard(
              service: service,
              gateway: gateway,
              onRestored: () => restored++,
            ),
          ),
        ),
      ),
    );
    // Deja terminar la lectura inicial del "último respaldo" (E/S real).
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await t.pump();
  }

  testWidgets('muestra texto y botones; sin respaldo previo', (t) async {
    await pump(t);
    expect(find.text('Respaldo en Google Drive'), findsOneWidget);
    expect(find.text('Aún no has respaldado'), findsOneWidget);
    expect(find.text('Respaldar ahora'), findsOneWidget);
    expect(find.text('Restaurar desde Drive'), findsOneWidget);
    expect(
      t.getSize(find.byType(FilledButton).first).height,
      greaterThanOrEqualTo(48),
    );
  });

  testWidgets('Respaldar ahora sube el zip y actualiza el último respaldo', (
    t,
  ) async {
    await pump(t);
    await t.runAsync(() async {
      await t.tap(find.text('Respaldar ahora'));
      for (var i = 0; i < 50 && gateway.uploaded.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await t.pump();
    expect(gateway.uploaded.single, startsWith('gymlog-backup-'));
    expect(find.text('Respaldo completado'), findsOneWidget);
    expect(find.textContaining('Último respaldo:'), findsOneWidget);
  });

  testWidgets('Falta configurar Google Drive', (t) async {
    gateway.error = const DriveNotConfigured();
    await pump(t);
    await t.runAsync(() async {
      await t.tap(find.text('Respaldar ahora'));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await t.pump();
    expect(find.text('Falta configurar Google Drive'), findsOneWidget);
  });

  testWidgets('Restaurar: lista, confirmación con advertencia y restauración', (
    t,
  ) async {
    // Respaldo real subido al falso.
    late File zip;
    await t.runAsync(() async {
      zip = await service.createBackup();
      gateway.blobs['b1'] = await zip.readAsBytes();
    });
    gateway.backups.add(
      DriveBackup(
        id: 'b1',
        name: zip.uri.pathSegments.last,
        modified: DateTime(2026, 12, 10, 20, 42),
        size: 20480,
      ),
    );
    await pump(t);

    await t.runAsync(() async {
      await t.tap(find.text('Restaurar desde Drive'));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await t.pumpAndSettle();
    expect(find.text('10 dic 2026, 8:42 pm'), findsOneWidget);
    expect(find.text('20 KB'), findsOneWidget);

    await t.tap(find.text('10 dic 2026, 8:42 pm'));
    await t.pumpAndSettle();
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await t.pumpAndSettle();
    await t.pumpAndSettle();
    expect(
      find.textContaining('reemplazarán todos los datos actuales'),
      findsOneWidget,
    );

    await t.tap(find.text('Cancelar'));
    await t.pumpAndSettle();
    expect(restored, 0);

    await t.runAsync(() async {
      await t.tap(find.text('Restaurar desde Drive'));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await t.pumpAndSettle();
    await t.tap(find.text('10 dic 2026, 8:42 pm'));
    await t.pumpAndSettle();
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await t.pumpAndSettle();
    await t.runAsync(() async {
      await t.tap(find.text('Restaurar'));
      for (var i = 0; i < 50 && restored == 0; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });
    await t.pump();
    expect(restored, 1);
    expect(find.text('Datos restaurados'), findsOneWidget);
  });

  testWidgets('Restaurar sin respaldos en Drive', (t) async {
    await pump(t);
    await t.runAsync(() async {
      await t.tap(find.text('Restaurar desde Drive'));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await t.pump();
    expect(find.text('No hay respaldos en tu Drive.'), findsOneWidget);
  });
}
