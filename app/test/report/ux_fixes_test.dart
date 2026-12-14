import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymlog/data/database.dart';
import 'package:gymlog/data/repositories.dart';
import 'package:gymlog/features/backup/backup_card.dart';
import 'package:gymlog/features/backup/backup_service.dart';
import 'package:gymlog/features/backup/drive_gateway.dart';
import 'package:gymlog/features/gyms/gyms_screen.dart';
import 'package:gymlog/features/report/heat_calendar.dart';
import 'package:gymlog/features/report/progress_screen.dart';
import 'package:gymlog/features/report/report_screen.dart';
import 'package:gymlog/features/settings/app_prefs.dart';
import 'package:gymlog/features/settings/app_scope.dart';
import 'package:gymlog/features/settings/settings_screen.dart';
import 'package:gymlog/theme.dart';
import 'package:gymlog/units.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../backup/fake_drive_gateway.dart';

double _lum(Color c) {
  double f(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b);
}

double contrast(Color a, Color b) {
  final x = _lum(a), y = _lum(b);
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

void main() {
  late AppDatabase db;
  late AppPrefs prefs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
    prefs = await AppPrefs.load();
  });
  tearDown(() => db.close());

  Widget app(Widget child) => AppScope(
    db: db,
    prefs: prefs,
    child: MaterialApp(
      theme: buildTheme(),
      home: Scaffold(body: child),
    ),
  );
  Future<void> settle(WidgetTester t) async {
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
    await t.pump();
  }

  void tall(WidgetTester t) {
    t.view.physicalSize = const Size(800, 3000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
  }

  testWidgets('1-2 ajustes: un solo título de respaldo y texto de unidades', (
    t,
  ) async {
    tall(t);
    final dir = Directory.systemTemp.createTempSync('gymlog_pp_').path;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => dir,
    );
    addTearDown(() {
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        null,
      );
      Directory(dir).deleteSync(recursive: true);
    });
    await t.pumpWidget(app(const SettingsScreen()));
    await settle(t);
    expect(find.byType(BackupCard), findsOneWidget); // la tarjeta sí cargó
    expect(find.text('Respaldo en Google Drive'), findsOneWidget);
    expect(
      find.text(
        'Se usa para Progreso y Reporte. Cada gimnasio guarda además su propia unidad para registrar.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('2 aviso de gimnasio sin ambigüedad', (t) async {
    await t.runAsync(() async {
      final a = await GymRepository(db).add('A', WeightUnit.kg);
      await GymRepository(db).add('B', WeightUnit.kg);
      await WorkoutRepository(
        db,
      ).add(DateTime(2026, 12, 1), TimeSlot.tarde, a);
    });
    await t.pumpWidget(app(const GymsScreen()));
    await settle(t);
    await t.tap(find.byTooltip('Opciones de A'));
    await t.pumpAndSettle();
    await t.tap(find.text('Borrar'));
    await t.pumpAndSettle();
    expect(
      find.textContaining(
        'Tus registros se conservan y se muestran convertidos a la unidad que uses.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('tus pesos no cambian'), findsNothing);
  });

  Future<void> addSets(DateTime day, double kg) async {
    final gym = (await GymRepository(db).all()).first.id;
    final ex = (await db.select(db.exercises).get()).first.id;
    final w = WorkoutRepository(db);
    final we = await w.addExercise(
      await w.add(day, TimeSlot.tarde, gym),
      ex,
      0,
    );
    await SetRepository(db).add(we, 0, 10, EnteredWeight(kg, WeightUnit.kg));
  }

  Future<void> seedBase() async {
    await GymRepository(db).add('G', WeightUnit.kg);
    await ExerciseRepository(db).add(
      ExercisesCompanion.insert(
        name: 'Prensa',
        kind: ExerciseKind.machine,
        source: ExerciseSource.catalog,
      ),
    );
  }

  testWidgets('3 progreso: un solo punto se muestra en texto', (t) async {
    tall(t);
    await t.runAsync(() async {
      await seedBase();
      await addSets(DateTime(2026, 12, 13, 9), 90);
    });
    await t.pumpWidget(app(const ProgressScreen()));
    await settle(t);
    expect(find.text('Un solo registro: 90 kg el 13 dic'), findsOneWidget);
  });

  testWidgets('3 progreso: ejes con mínimo, medio, máximo y fechas', (t) async {
    tall(t);
    await t.runAsync(() async {
      await seedBase();
      await addSets(DateTime(2026, 12, 1, 9), 60);
      await addSets(DateTime(2026, 12, 13, 9), 100);
    });
    await t.pumpWidget(app(const ProgressScreen()));
    await settle(t);
    for (final s in ['0', '50', '100', '1 dic', '13 dic']) {
      expect(find.text(s), findsWidgets, reason: s);
    }
  });

  testWidgets('4 tarjetas de estadísticas con la misma altura a 1.5x', (
    t,
  ) async {
    tall(t);
    await t.pumpWidget(
      AppScope(
        db: db,
        prefs: prefs,
        child: MaterialApp(
          theme: buildTheme(),
          builder: (c, w) => MediaQuery(
            data: MediaQuery.of(c).copyWith(textScaler: const TextScaler.linear(1.5)),
            child: w!,
          ),
          home: ReportScreen(today: DateTime(2026, 12, 13)),
        ),
      ),
    );
    await settle(t);
    final hs = [
      for (final l in ['Entrenos', 'Racha actual', 'Series'])
        t
            .getSize(
              find.ancestor(of: find.text(l), matching: find.byType(Container)).first,
            )
            .height,
    ];
    expect(hs.toSet().length, 1, reason: '$hs');
  });

  test('5 el color de error tiene contraste ≥ 4.5:1 sobre la tarjeta', () {
    expect(
      contrast(buildTheme().colorScheme.error, GymColors.tarjeta),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets('6 botones del calendario miden al menos 48 dp', (t) async {
    tall(t);
    await t.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: Scaffold(
          body: HeatCalendar(
            month: DateTime(2026, 12),
            today: DateTime(2026, 12, 13),
            setsByDay: const {},
            onPrev: () {},
            onNext: () {},
          ),
        ),
      ),
    );
    for (final b in t.widgetList(find.byType(IconButton))) {
      final s = t.getSize(find.byWidget(b));
      expect(s.width, greaterThanOrEqualTo(48));
      expect(s.height, greaterThanOrEqualTo(48));
    }
  });

  group('7 respaldo: estados en regiones vivas', () {
    late Directory tmp;
    late BackupService service;
    setUp(() {
      tmp = Directory.systemTemp.createTempSync('gymlog_ux_');
      final f = File('${tmp.path}/gymlog.sqlite');
      service = BackupService(
        db: db,
        dbFile: f,
        photosDir: Directory('${tmp.path}/photos'),
        workDir: Directory('${tmp.path}/work'),
        reopenDatabase: (_) async => db,
      );
    });
    tearDown(() => tmp.deleteSync(recursive: true));

    bool live(WidgetTester t, String text) => t
        .getSemantics(find.text(text))
        .getSemanticsData()
        .flagsCollection
        .isLiveRegion;

    testWidgets('ocupado y error son liveRegion', (t) async {
      final handle = t.ensureSemantics();
      final gate = Completer<List<DriveBackup>>();
      final gw = _SlowGateway(gate);
      await t.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: BackupCard(service: service, gateway: gw),
            ),
          ),
        ),
      );
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 200)));
      await t.pump();
      await t.tap(find.text('Restaurar desde Drive'));
      await t.pump();
      expect(live(t, 'Buscando respaldos…'), isTrue);
      gate.completeError(const DriveNotConfigured());
      await t.pump();
      await t.pump();
      expect(live(t, 'Falta configurar Google Drive'), isTrue);
      handle.dispose();
    });
  });
}

class _SlowGateway extends FakeDriveGateway {
  _SlowGateway(this.gate);
  final Completer<List<DriveBackup>> gate;
  @override
  Future<List<DriveBackup>> listBackups() => gate.future;
}
