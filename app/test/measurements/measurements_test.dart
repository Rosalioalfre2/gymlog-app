import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymlog/data/database.dart';
import 'package:gymlog/data/repositories.dart';
import 'package:gymlog/features/measurements/compare_measurements_screen.dart';
import 'package:gymlog/features/measurements/log_measurement_screen.dart';
import 'package:gymlog/features/measurements/measurements_logic.dart';
import 'package:gymlog/features/report/progress_screen.dart';
import 'package:gymlog/features/settings/app_prefs.dart';
import 'package:gymlog/features/settings/app_scope.dart';
import 'package:gymlog/theme.dart';
import 'package:gymlog/units.dart';
import 'package:shared_preferences/shared_preferences.dart';

BodyMeasurement _row({
  required int id,
  required DateTime day,
  double? weightKg,
  double? waistCm,
  double? chestCm,
  double? armCm,
  double? stomachCm,
  double? hipCm,
  double? thighCm,
  double? calfCm,
}) => BodyMeasurement(
  id: id,
  day: day,
  weightKg: weightKg,
  waistCm: waistCm,
  chestCm: chestCm,
  armCm: armCm,
  stomachCm: stomachCm,
  hipCm: hipCm,
  thighCm: thighCm,
  calfCm: calfCm,
);

void main() {
  group('lógica de medidas corporales', () {
    test('rellena campos faltantes con la última medida conocida', () {
      final rows = [
        _row(
          id: 2,
          day: DateTime(2026, 11, 1),
          weightKg: 80.0,
          waistCm: 90.0,
          // pecho y brazo faltantes aquí
        ),
        _row(
          id: 1,
          day: DateTime(2026, 10, 1),
          weightKg: 82.0,
          waistCm: 96.0,
          chestCm: 102.0,
          armCm: 34.0,
        ),
        _row(
          id: 3,
          day: DateTime(2026, 12, 1),
          // solo cadera y brazo nuevos; el resto se rellena con último conocido
          armCm: 35.5,
          hipCm: 98.0,
        ),
      ];

      final filled = fillWithLastKnown(rows);
      expect(filled, hasLength(3));

      expect(filled[0].day, DateTime(2026, 10, 1));
      expect(filled[0].weightKg, 82.0);
      expect(filled[0].chestCm, 102.0);
      expect(filled[0].hipCm, isNull);

      expect(filled[1].day, DateTime(2026, 11, 1));
      expect(filled[1].weightKg, 80.0);
      expect(filled[1].waistCm, 90.0);
      expect(filled[1].chestCm, 102.0); // heredado del 1 oct
      expect(filled[1].armCm, 34.0); // heredado del 1 oct
      expect(filled[1].hipCm, isNull);

      expect(filled[2].day, DateTime(2026, 12, 1));
      expect(filled[2].weightKg, 80.0); // heredado del 1 nov
      expect(filled[2].waistCm, 90.0); // heredado del 1 nov
      expect(filled[2].chestCm, 102.0); // heredado del 1 oct
      expect(filled[2].armCm, 35.5); // actualizado
      expect(filled[2].hipCm, 98.0); // nuevo
    });

    test('interpolación lineal entre fechas (incluye cambio de horario)', () {
      // 2026-10-20 a 2026-11-09 cruza cambio de horario en America/New_York (1 nov).
      final rows = [
        _row(
          id: 1,
          day: DateTime(2026, 10, 20),
          weightKg: 82.0,
          waistCm: 96.0,
          chestCm: 100.0,
        ),
        _row(
          id: 2,
          day: DateTime(2026, 11, 9),
          weightKg: 78.0,
          waistCm: 84.0,
          // chestCm omitido: debe mantenerse en 100.0 por última medida conocida
        ),
      ];

      final start = snapshotAtProgress(rows, 0.0);
      expect(start.day, DateTime(2026, 10, 20));
      expect(start.waistCm, 96.0);
      expect(start.chestCm, 100.0);

      final mid = snapshotAtProgress(rows, 0.5);
      expect(mid.day, DateTime(2026, 10, 30));
      expect(mid.weightKg, closeTo(80.0, 1e-9));
      expect(mid.waistCm, closeTo(90.0, 1e-9));
      expect(mid.chestCm, closeTo(100.0, 1e-9));

      final quarter = snapshotAtProgress(rows, 0.25);
      expect(quarter.day, DateTime(2026, 10, 25));
      expect(quarter.waistCm, closeTo(93.0, 1e-9));

      final end = snapshotAtProgress(rows, 1.0);
      expect(end.day, DateTime(2026, 11, 9));
      expect(end.weightKg, 78.0);
      expect(end.waistCm, 84.0);
      expect(end.chestCm, 100.0);
    });

    test('interpolación respeta proporción de días entre 3 fechas desiguales', () {
      // 10 días + 30 días = 40 días totales. progress 0.25 cae justo en el día 10.
      final rows = [
        _row(id: 1, day: DateTime(2026, 1, 1), waistCm: 100),
        _row(id: 2, day: DateTime(2026, 1, 11), waistCm: 90),
        _row(id: 3, day: DateTime(2026, 2, 10), waistCm: 84),
      ];

      final atDay10 = snapshotAtProgress(rows, 0.25);
      expect(atDay10.day, DateTime(2026, 1, 11));
      expect(atDay10.waistCm, closeTo(90, 1e-9));

      // progress 0.625 -> día 25 -> mitad del segundo tramo (entre 90 y 84 -> 87).
      final atDay25 = snapshotAtProgress(rows, 0.625);
      expect(atDay25.day, DateTime(2026, 1, 26));
      expect(atDay25.waistCm, closeTo(87, 1e-9));
    });

    test('filtra serie de peso por rangos 1m, 3m, 6m y todo', () {
      final now = DateTime(2026, 12, 15);
      final rows = [
        _row(id: 1, day: DateTime(2026, 1, 10), weightKg: 90),
        _row(id: 2, day: DateTime(2026, 7, 1), weightKg: 85),
        _row(id: 3, day: DateTime(2026, 10, 10), weightKg: 82),
        _row(id: 4, day: DateTime(2026, 12, 1), weightKg: 79),
      ];

      expect(filterWeightSeries(rows, WeightRange.oneMonth, now: now), hasLength(1));
      expect(filterWeightSeries(rows, WeightRange.threeMonths, now: now), hasLength(2));
      expect(filterWeightSeries(rows, WeightRange.sixMonths, now: now), hasLength(3));
      expect(filterWeightSeries(rows, WeightRange.all, now: now), hasLength(4));
    });
  });

  group('widget tests de medidas corporales', () {
    late AppDatabase db;
    late AppPrefs prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      db = AppDatabase(NativeDatabase.memory());
      prefs = await AppPrefs.load();
    });

    tearDown(() => db.close());

    Widget wrap(Widget child) => AppScope(
      db: db,
      prefs: prefs,
      child: MaterialApp(theme: buildTheme(), home: child),
    );

    void tall(WidgetTester t) {
      t.view.physicalSize = const Size(800, 2400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
    }

    testWidgets(
      'pantalla de registrar muestra cambios respecto a la anterior y guarda en BD',
      (t) async {
        tall(t);
        final repo = BodyMeasurementRepository(db);
        await t.runAsync(
          () => repo.add(
            day: DateTime(2026, 12, 1),
            weight: const EnteredWeight(78.8, WeightUnit.kg),
            waist: const EnteredLength(85, MeasurementUnit.cm),
            chest: const EnteredLength(101.5, MeasurementUnit.cm),
            hip: const EnteredLength(98, MeasurementUnit.cm),
          ),
        );

        await t.pumpWidget(
          wrap(LogMeasurementScreen(now: DateTime(2026, 12, 15))),
        );
        await t.runAsync(
          () => Future.delayed(const Duration(milliseconds: 150)),
        );
        await t.pump();

        expect(find.text('Nueva medida'), findsOneWidget);
        expect(find.text('Hoy · 15 dic'), findsOneWidget);
        expect(
          find.text('Unidad: kg y cm (cambia en Ajustes)'),
          findsOneWidget,
        );

        // Intentar guardar vacío muestra error y no guarda nada.
        await t.tap(find.text('Guardar medidas'));
        await t.pump();
        expect(
          find.text('Ingresa al menos una medida válida.'),
          findsOneWidget,
        );

        // Ingresar nuevos valores y comprobar deltas en vivo.
        await t.enterText(
          find.descendant(
            of: find.byKey(const ValueKey('field_weight')),
            matching: find.byType(TextField),
          ),
          '78.4',
        );
        await t.enterText(
          find.descendant(
            of: find.byKey(const ValueKey('field_waist')),
            matching: find.byType(TextField),
          ),
          '84',
        );
        await t.enterText(
          find.descendant(
            of: find.byKey(const ValueKey('field_chest')),
            matching: find.byType(TextField),
          ),
          '102',
        );
        await t.enterText(
          find.descendant(
            of: find.byKey(const ValueKey('field_hip')),
            matching: find.byType(TextField),
          ),
          '98',
        );
        await t.pump();

        expect(find.text('−0.4'), findsOneWidget);
        expect(find.text('−1'), findsOneWidget);
        expect(find.text('+0.5'), findsOneWidget);
        expect(find.text('0'), findsOneWidget);

        // Guardar y verificar en la base de datos.
        await t.tap(find.text('Guardar medidas'));
        await t.runAsync(
          () => Future.delayed(const Duration(milliseconds: 150)),
        );
        await t.pump();

        final saved = await t.runAsync(() => repo.allAscending());
        expect(saved, hasLength(2));
        final todayRow = saved!.last;
        expect(todayRow.day, DateTime(2026, 12, 15));
        expect(todayRow.weightKg, 78.4);
        expect(todayRow.enteredWeight, 78.4);
        expect(todayRow.enteredWeightUnit, WeightUnit.kg);
        expect(todayRow.waistCm, 84);
        expect(todayRow.chestCm, 102);
        expect(todayRow.hipCm, 98);
        expect(todayRow.enteredLengthUnit, MeasurementUnit.cm);
      },
    );

    testWidgets(
      'pantalla de registrar en lb e in guarda canónico en kg/cm y valor ingresado',
      (t) async {
        tall(t);
        await prefs.setPreferredUnit(WeightUnit.lb);
        await prefs.setMeasurementUnit(MeasurementUnit.inch);

        await t.pumpWidget(
          wrap(LogMeasurementScreen(now: DateTime(2026, 12, 15))),
        );
        await t.runAsync(
          () => Future.delayed(const Duration(milliseconds: 150)),
        );
        await t.pump();

        expect(
          find.text('Unidad: lb y in (cambia en Ajustes)'),
          findsOneWidget,
        );

        await t.enterText(
          find.descendant(
            of: find.byKey(const ValueKey('field_weight')),
            matching: find.byType(TextField),
          ),
          '170',
        );
        await t.enterText(
          find.descendant(
            of: find.byKey(const ValueKey('field_waist')),
            matching: find.byType(TextField),
          ),
          '33',
        );
        await t.tap(find.text('Guardar medidas'));
        await t.runAsync(
          () => Future.delayed(const Duration(milliseconds: 150)),
        );
        await t.pump();

        final saved = await t.runAsync(
          () => BodyMeasurementRepository(db).allAscending(),
        );
        expect(saved, hasLength(1));
        expect(saved!.single.weightKg, closeTo(170 * kgPerLb, 1e-9));
        expect(saved.single.enteredWeight, 170);
        expect(saved.single.enteredWeightUnit, WeightUnit.lb);
        expect(saved.single.waistCm, closeTo(33 * cmPerInch, 1e-9));
        expect(saved.single.enteredWaist, 33);
        expect(saved.single.enteredLengthUnit, MeasurementUnit.inch);
      },
    );

    testWidgets('pantalla de comparar muestra dos modelos, slider y play', (
      t,
    ) async {
      tall(t);
      final repo = BodyMeasurementRepository(db);
      await t.runAsync(() async {
        await repo.add(
          day: DateTime(2026, 10, 12),
          weight: const EnteredWeight(82, WeightUnit.kg),
          waist: const EnteredLength(96, MeasurementUnit.cm),
          chest: const EnteredLength(104, MeasurementUnit.cm),
        );
        await repo.add(
          day: DateTime(2026, 12, 15),
          weight: const EnteredWeight(78.4, WeightUnit.kg),
          waist: const EnteredLength(84, MeasurementUnit.cm),
        );
      });

      await t.pumpWidget(
        wrap(CompareMeasurementsScreen(now: DateTime(2026, 12, 15))),
      );
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 150)));
      await t.pump();

      expect(find.text('Mi progreso corporal'), findsOneWidget);
      expect(find.text('Cintura  96 → 84 cm'), findsOneWidget);
      expect(find.byType(Slider), findsOneWidget);
      expect(find.byIcon(Icons.play_arrow), findsOneWidget);

      await t.tap(find.byIcon(Icons.play_arrow));
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byIcon(Icons.pause), findsOneWidget);
    });

    testWidgets('Progreso permite cambiar a sección Medidas', (t) async {
      tall(t);
      await t.pumpWidget(wrap(const ProgressScreen()));
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 150)));
      await t.pump();

      await t.tap(find.text('Medidas'));
      await t.pump();

      expect(find.text('Tu cuerpo, semana a semana'), findsOneWidget);
      expect(find.text('Modelo corporal'), findsOneWidget);
      expect(find.text('Registrar medidas'), findsOneWidget);
    });
  });
}
