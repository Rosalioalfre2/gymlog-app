import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymlog/data/database.dart';
import 'package:gymlog/data/repositories.dart';
import 'package:gymlog/features/catalog/cardio_activities.dart';
import 'package:gymlog/features/catalog/catalog_screen.dart';
import 'package:gymlog/features/catalog/log_activity_screen.dart';
import 'package:gymlog/features/report/heat_calendar.dart';
import 'package:gymlog/theme.dart';
import 'package:gymlog/units.dart';

AppDatabase _memDb() => AppDatabase(NativeDatabase.memory());

Widget _app(Widget home) => MaterialApp(theme: buildTheme(), home: home);

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 3; i++) {
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await t.pump(const Duration(milliseconds: 200));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('catálogo de cardio tiene las 8 actividades con id estable', () {
    expect(cardioActivities.map((a) => a.id), [
      'walk',
      'run',
      'swim',
      'bike',
      'row',
      'jump_rope',
      'hike',
      'elliptical',
    ]);
    expect(filterCardioActivities('nadar').single.id, 'swim');
    expect(filterCardioActivities('eliptica').single.id, 'elliptical');
    expect(filterCardioActivities('jump').single.id, 'jump_rope');
  });

  test('parseDurationSeconds acepta minutos, mm:ss y h:mm:ss', () {
    expect(parseDurationSeconds('45'), 2700);
    expect(parseDurationSeconds('45:30'), 2730);
    expect(parseDurationSeconds('1:05:00'), 3900);
    expect(parseDurationSeconds('0'), isNull);
    expect(parseDurationSeconds('abc'), isNull);
  });

  testWidgets('catálogo muestra pestañas y permite registrar Nadar', (t) async {
    final db = _memDb();
    addTearDown(db.close);
    t.view.physicalSize = const Size(430, 1200);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    await t.pumpWidget(_app(CatalogScreen(db: db)));
    await _settle(t);

    expect(find.text('Fuerza'), findsOneWidget);
    expect(find.text('Cardio'), findsOneWidget);
    expect(find.text('Flexibilidad'), findsOneWidget);
    expect(find.text('Propios'), findsOneWidget);

    await t.tap(find.text('Cardio'));
    await _settle(t);

    for (final name in [
      'Caminar',
      'Correr',
      'Nadar',
      'Bicicleta',
      'Remo',
      'Saltar la cuerda',
      'Senderismo',
      'Elíptica',
    ]) {
      expect(find.text(name), findsOneWidget);
    }

    await t.tap(find.text('Nadar'));
    await _settle(t);

    expect(find.text('Registro de hoy'), findsOneWidget);
    expect(
      find.text('Cuenta como entreno del día, igual que las series.'),
      findsOneWidget,
    );

    await t.enterText(
      find.descendant(
        of: find.byKey(const Key('field_duration')),
        matching: find.byType(TextField),
      ),
      '45:00',
    );
    await t.enterText(
      find.descendant(
        of: find.byKey(const Key('field_distance')),
        matching: find.byType(TextField),
      ),
      '1.5',
    );
    await t.enterText(
      find.descendant(
        of: find.byKey(const Key('field_laps')),
        matching: find.byType(TextField),
      ),
      '30',
    );
    await t.pump();

    expect(find.text('3:00 /100 m'), findsOneWidget);

    await t.tap(find.text('Guardar actividad'));
    await _settle(t);

    final logs = (await t.runAsync(() => ActivityLogRepository(db).recent()))!;
    expect(logs, hasLength(1));
    expect(logs.single.activityId, 'swim');
    expect(logs.single.durationSec, 2700);
    expect(logs.single.distanceM, closeTo(1500.0, 1e-6));
    expect(logs.single.laps, 30);
  });

  testWidgets('registrar actividad en millas guarda metros exactos', (t) async {
    final db = _memDb();
    addTearDown(db.close);
    t.view.physicalSize = const Size(430, 1200);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    final run = cardioActivityById('run')!;
    await t.pumpWidget(
      _app(
        LogActivityScreen(
          db: db,
          activity: run,
          unit: WeightUnit.lb,
          today: DateTime(2026, 12, 15),
        ),
      ),
    );
    await _settle(t);

    await t.enterText(
      find.descendant(
        of: find.byKey(const Key('field_duration')),
        matching: find.byType(TextField),
      ),
      '8:00',
    );
    await t.enterText(
      find.descendant(
        of: find.byKey(const Key('field_distance')),
        matching: find.byType(TextField),
      ),
      '1',
    );
    await t.pump();

    expect(find.text('8:00 /mi'), findsOneWidget);

    await t.tap(find.text('Guardar actividad'));
    await _settle(t);

    final logs = (await t.runAsync(() => ActivityLogRepository(db).recent()))!;
    expect(logs.single.distanceM, closeTo(1609.344, 1e-6));
  });

  testWidgets('calendario de calor ilumina días con solo cardio', (t) async {
    await t.pumpWidget(
      _app(
        Scaffold(
          body: SingleChildScrollView(
            child: HeatCalendar(
              month: DateTime(2026, 12),
              setsByDay: const {},
              activityDays: {DateTime(2026, 12, 10)},
              today: DateTime(2026, 12, 15),
              onPrev: () {},
              onNext: null,
            ),
          ),
        ),
      ),
    );
    final cell = t.widget<Container>(find.byKey(const Key('day_10')));
    final dec = cell.decoration! as BoxDecoration;
    expect(dec.color, heatColors[1]);
  });
}
