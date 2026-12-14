import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymlog/data/database.dart';
import 'package:gymlog/features/report/heat_calendar.dart';
import 'package:gymlog/features/report/progress_screen.dart';
import 'package:gymlog/features/report/report_screen.dart';
import 'package:gymlog/features/settings/app_prefs.dart';
import 'package:gymlog/features/settings/app_scope.dart';
import 'package:gymlog/theme.dart';
import 'package:gymlog/units.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'synthetic_data.dart';

Color? _color(WidgetTester t, int day) =>
    ((t.widget<Container>(find.byKey(Key('day_$day'))).decoration)
            as BoxDecoration)
        .color;

void main() {
  testWidgets(
    'calendario: niveles, hoy resaltado, futuros apagados, lunes primero',
    (t) async {
      VoidCallback? next;
      await t.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: HeatCalendar(
                month: DateTime(2026, 12),
                today: DateTime(2026, 12, 13),
                setsByDay: {
                  DateTime(2026, 12, 1): 5,
                  DateTime(2026, 12, 3): 25,
                  DateTime(2026, 12, 8): 12,
                  DateTime(2026, 12, 20): 30, // futuro: se ignora
                },
                onPrev: () {},
                onNext: next,
              ),
            ),
          ),
        ),
      );
      expect(find.text('Diciembre 2026'), findsOneWidget);
      expect(_color(t, 2), heatColors[0]);
      expect(_color(t, 1), heatColors[1]);
      expect(_color(t, 8), heatColors[2]);
      expect(_color(t, 3), heatColors[3]);
      expect(_color(t, 20), heatColors[0]);
      final todayBox =
          t.widget<Container>(find.byKey(const Key('day_13'))).decoration
              as BoxDecoration;
      expect(todayBox.border, isNotNull);
      expect(
        (t.widget<Container>(find.byKey(const Key('day_12'))).decoration
                as BoxDecoration)
            .border,
        isNull,
      );
      // 1 dic 2026 es martes: cae en la 2.ª columna (semana desde el lunes).
      final grid = t.getTopLeft(find.byKey(const Key('day_1')));
      final cell = t.getSize(find.byKey(const Key('day_1')));
      expect(grid.dx, greaterThan(cell.width));
      expect(
        t
            .widget<IconButton>(
              find.widgetWithIcon(IconButton, Icons.chevron_right),
            )
            .onPressed,
        isNull,
      );
    },
  );

  group('pantalla de reporte', () {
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
      child: MaterialApp(theme: buildTheme(), home: child),
    );

    // Pantalla alta para que el ListView construya todo.
    void tall(WidgetTester t) {
      t.view.physicalSize = const Size(800, 2400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
    }

    testWidgets('muestra estadísticas, navega meses y bloquea el futuro', (
      t,
    ) async {
      tall(t);
      await t.runAsync(() => seedSynthetic(db, DateTime(2026, 12, 13)));
      await t.pumpWidget(app(ReportScreen(today: DateTime(2026, 12, 13))));
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
      await t.pump();

      expect(find.text('Diciembre 2026'), findsOneWidget);
      expect(find.text('Entrenos'), findsOneWidget);
      expect(find.text('Músculos más trabajados'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'Compartir'), findsOneWidget);
      expect(
        t
            .widget<IconButton>(
              find.widgetWithIcon(IconButton, Icons.chevron_right),
            )
            .onPressed,
        isNull,
      );

      await t.tap(find.byTooltip('Mes anterior'));
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
      await t.pump();
      expect(find.text('Noviembre 2026'), findsOneWidget);
      expect(
        t
            .widget<IconButton>(
              find.widgetWithIcon(IconButton, Icons.chevron_right),
            )
            .onPressed,
        isNotNull,
      );
    });

    testWidgets('mes sin datos muestra estado vacío', (t) async {
      tall(t);
      await t.pumpWidget(app(ReportScreen(today: DateTime(2026, 12, 13))));
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
      await t.pump();
      expect(find.textContaining('Sin series este mes'), findsOneWidget);
    });

    testWidgets(
      'progreso: vacío amable; con datos muestra peso máximo en la unidad elegida',
      (t) async {
        tall(t);
        await t.pumpWidget(app(const ProgressScreen()));
        await t.runAsync(
          () => Future.delayed(const Duration(milliseconds: 300)),
        );
        await t.pump();
        expect(find.textContaining('Aún no hay datos'), findsOneWidget);

        await t.runAsync(
          () => seedSynthetic(db, DateTime(2026, 12, 13), days: 30),
        );
        await prefs.setPreferredUnit(WeightUnit.lb);
        await t.pumpWidget(app(const ProgressScreen(key: Key('otra'))));
        await t.runAsync(
          () => Future.delayed(const Duration(milliseconds: 200)),
        );
        await t.pump();
        expect(find.text('Cambiar'), findsOneWidget);
        expect(find.textContaining(' lb'), findsWidgets);
        expect(find.text('Volumen'), findsOneWidget);
      },
    );
  });
}
