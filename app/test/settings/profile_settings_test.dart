import 'package:gymlog/features/settings/backup_section.dart';

import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gymlog/data/database.dart';
import 'package:gymlog/data/repositories.dart';
import 'package:gymlog/features/settings/app_prefs.dart';
import 'package:gymlog/features/settings/app_scope.dart';
import 'package:gymlog/features/settings/edit_profile_screen.dart';
import 'package:gymlog/features/settings/settings_screen.dart';
import 'package:gymlog/theme.dart';
import 'package:gymlog/units.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase db;
  late AppPrefs prefs;
  late Directory tmp;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
    prefs = await AppPrefs.load();
    tmp = Directory.systemTemp.createTempSync('gymlog_test');
  });
  tearDown(() async {
    await db.close();
    tmp.deleteSync(recursive: true);
  });

  Widget app(Widget home) => AppScope(
    db: db,
    prefs: prefs,
    child: MaterialApp(theme: buildTheme(), home: home),
  );
  Future<void> settle(WidgetTester t) async {
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
    await t.pump();
  }

  // Se abre empujada sobre otra ruta para que `Navigator.pop` tras guardar sea real.
  Future<void> open(WidgetTester t, Widget screen) async {
    await t.pumpWidget(
      app(
        Builder(
          builder: (c) => TextButton(
            onPressed: () => Navigator.push(
              c,
              MaterialPageRoute<void>(builder: (_) => screen),
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await t.tap(find.text('abrir'));
    await t.pumpAndSettle();
    await settle(t);
  }

  testWidgets(
    'perfil: sin foto muestra inicial; nombre máx. 40; guardar persiste',
    (t) async {
      await open(t, const EditProfileScreen());
      await t.enterText(find.byType(TextField), 'carlos${'x' * 60}');
      await t.pump();
      expect(find.text('C'), findsOneWidget); // inicial en mayúscula
      expect(find.text('Quitar foto'), findsNothing);

      await t.tap(find.text('Guardar'));
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
      final p = await t.runAsync(() => ProfileRepository(db).get());
      expect(p!.name.length, 40);
      expect(p.photoPath, isNull);
    },
  );

  testWidgets('perfil: nombre vacío permitido', (t) async {
    await open(t, const EditProfileScreen());
    await t.tap(find.text('Guardar'));
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
    expect((await t.runAsync(() => ProfileRepository(db).get()))!.name, '');
  });

  testWidgets('perfil: foto de galería se guarda; quitar foto la borra', (
    t,
  ) async {
    final photo = File('${tmp.path}/foto.jpg')..writeAsBytesSync([1, 2, 3]);
    await open(t, EditProfileScreen(pickPhoto: (_) async => photo.path));
    await t.tap(find.text('Galería'));
    await t.pump();
    expect(find.text('Quitar foto'), findsOneWidget);
    await t.tap(find.text('Guardar'));
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
    expect(
      (await t.runAsync(() => ProfileRepository(db).get()))!.photoPath,
      photo.path,
    );

    // Reabrir y quitar
    await settle(t);
    await open(t, EditProfileScreen(pickPhoto: (_) async => null));
    await t.tap(find.text('Quitar foto'));
    await t.pump();
    await t.tap(find.text('Guardar'));
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
    expect(
      (await t.runAsync(() => ProfileRepository(db).get()))!.photoPath,
      isNull,
    );
    expect(photo.existsSync(), isFalse);
  });

  testWidgets(
    'ajustes: perfil, unidad preferida, medidas, gimnasios y hueco de respaldo',
    (t) async {
      t.view.physicalSize = const Size(800, 1800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);

      await t.runAsync(() async {
        await ProfileRepository(db).save('Carlos');
        await GymRepository(db).add('A', WeightUnit.kg);
        await GymRepository(db).add('B', WeightUnit.lb);
      });
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(body: SettingsScreen()),
          ),
          GoRoute(
            path: '/gimnasios',
            builder: (_, _) => const Text('PANTALLA GIMNASIOS'),
          ),
        ],
      );
      await t.pumpWidget(
        AppScope(
          db: db,
          prefs: prefs,
          child: MaterialApp.router(theme: buildTheme(), routerConfig: router),
        ),
      );
      await settle(t);
      expect(find.text('Carlos'), findsOneWidget);
      expect(find.text('Editar nombre y foto'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.byType(BackupSection), findsOneWidget);

      await t.tap(find.text('Libras (lb)'));
      await t.pump();
      expect(prefs.preferredUnit, WeightUnit.lb);

      await t.tap(find.text('Pulgadas (in)'));
      await t.pump();
      expect(prefs.measurementUnit, MeasurementUnit.inch);

      await t.tap(find.text('Mis gimnasios'));
      await t.pumpAndSettle();
      expect(find.text('PANTALLA GIMNASIOS'), findsOneWidget);
    },
  );
}
