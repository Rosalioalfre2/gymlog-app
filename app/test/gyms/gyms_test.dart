import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymlog/data/database.dart';
import 'package:gymlog/data/repositories.dart';
import 'package:gymlog/features/gyms/gym_actions.dart';
import 'package:gymlog/features/gyms/gyms_screen.dart';
import 'package:gymlog/features/settings/app_prefs.dart';
import 'package:gymlog/features/settings/app_scope.dart';
import 'package:gymlog/theme.dart';
import 'package:gymlog/units.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('cambiar la unidad no reescribe los pesos históricos', () async {
    final gym = await GymRepository(db).add('A', WeightUnit.kg);
    final ex = await ExerciseRepository(db).add(
      ExercisesCompanion.insert(
        name: 'X',
        kind: ExerciseKind.machine,
        source: ExerciseSource.catalog,
      ),
    );
    final w = WorkoutRepository(db);
    final we = await w.addExercise(
      await w.add(DateTime(2026, 12, 1), TimeSlot.tarde, gym),
      ex,
      0,
    );
    await SetRepository(db)
        .add(we, 0, 10, const EnteredWeight(100, WeightUnit.kg));

    await updateGym(db, gym, 'A renombrado', WeightUnit.lb);

    final s = (await SetRepository(db).of(we)).single;
    expect(
      [s.weightKg, s.enteredWeight, s.enteredUnit],
      [100, 100, WeightUnit.kg],
    );
    expect((await GymRepository(db).byId(gym))!.unit, WeightUnit.lb);
  });

  test(
    'borrar: nunca el último; con entrenos los reasigna; activo se resuelve',
    () async {
      final a = await GymRepository(db).add('A', WeightUnit.kg);
      final b = await GymRepository(db).add('B', WeightUnit.lb);
      final w = await WorkoutRepository(db)
          .add(DateTime(2026, 12, 1), TimeSlot.tarde, a);

      var entries = await gymEntries(db);
      expect(entries.map((e) => e.workouts), [1, 0]);

      await deleteGym(db, a, moveTo: b);
      expect((await WorkoutRepository(db).recent()).single.gymId, b);
      expect(w, isPositive);
      expect(
        () => deleteGym(db, b, moveTo: a),
        throwsA(anything),
      ); // a ya no existe / último
      expect((await gymEntries(db)).length, 1);

      final gyms = [for (final e in await gymEntries(db)) e.gym];
      expect(resolveActiveGym(gyms, 999), b);
      expect(resolveActiveGym(gyms, b), b);
      expect(resolveActiveGym([], 1), isNull);
    },
  );

  group('pantalla', () {
    late AppPrefs prefs;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await AppPrefs.load();
    });
    Future<void> settle(WidgetTester t) async {
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
      await t.pump();
    }

    Widget app() => AppScope(
      db: db,
      prefs: prefs,
      child: MaterialApp(theme: buildTheme(), home: const GymsScreen()),
    );

    testWidgets('resalta el activo, cambia de activo y crea gimnasio', (
      t,
    ) async {
      await t.runAsync(() async {
        await GymRepository(db).add('Smart Fit', WeightUnit.kg);
        await GymRepository(db).add('Gold', WeightUnit.lb);
      });
      await t.pumpWidget(app());
      await settle(t);
      expect(find.text('Activo'), findsOneWidget);
      expect(find.text('Usar este'), findsOneWidget);

      await t.tap(find.text('Usar este'));
      await t.pump();
      expect(prefs.activeGymId, 2);

      await t.tap(find.text('+ Nuevo gimnasio'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'Casa');
      await t.pump();
      await t.tap(find.text('Guardar'));
      await t.pumpAndSettle();
      await settle(t);
      expect(find.text('Casa'), findsOneWidget);
    });

    testWidgets('no deja borrar el único gimnasio', (t) async {
      await t.runAsync(() => GymRepository(db).add('Único', WeightUnit.kg));
      await t.pumpWidget(app());
      await settle(t);
      await t.tap(find.byTooltip('Opciones de Único'));
      await t.pumpAndSettle();
      await t.tap(find.text('Borrar'));
      await t.pumpAndSettle();
      expect(find.text('No puedes borrar tu único gimnasio.'), findsOneWidget);
    });

    testWidgets('borrar con entrenos avisa y reasigna', (t) async {
      late int a;
      await t.runAsync(() async {
        a = await GymRepository(db).add('A', WeightUnit.kg);
        await GymRepository(db).add('B', WeightUnit.kg);
        await WorkoutRepository(db)
            .add(DateTime(2026, 12, 1), TimeSlot.tarde, a);
      });
      await t.pumpWidget(app());
      await settle(t);
      await t.tap(find.byTooltip('Opciones de A'));
      await t.pumpAndSettle();
      await t.tap(find.text('Borrar'));
      await t.pumpAndSettle();
      expect(find.textContaining('Tiene 1 entrenamiento'), findsOneWidget);
      await t.tap(find.text('Borrar').last);
      await t.pumpAndSettle();
      await settle(t);
      expect(find.text('A'), findsNothing);
      expect(
        (await t.runAsync(() => WorkoutRepository(db).recent()))!.single.gymId,
        isNot(a),
      );
    });
  });
}
