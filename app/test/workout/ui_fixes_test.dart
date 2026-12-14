import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymlog/app.dart';
import 'package:gymlog/data/database.dart';
import 'package:gymlog/features/catalog/catalog_data.dart';
import 'package:gymlog/features/workout/home_screen.dart';
import 'package:gymlog/features/workout/widgets.dart';
import 'package:gymlog/features/workout/workout_scope.dart';
import 'package:gymlog/features/workout/workout_store.dart';
import 'package:gymlog/theme.dart';
import 'package:gymlog/units.dart';

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> pumpApp(
  WidgetTester tester,
  WorkoutStore store, {
  Size size = const Size(390, 844),
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    WorkoutScope(
      store: store,
      pickExercise: (_) async => null,
      child: MaterialApp.router(
        theme: buildTheme(),
        routerConfig: buildRouter(),
      ),
    ),
  );
  await settle(tester);
}

void main() {
  late AppDatabase db;
  late WorkoutStore store;
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    store = WorkoutStore(db);
  });
  tearDown(() => db.close());

  Future<int> exercise({
    String muscles = 'chest,biceps',
    String? equipment = 'dumbbell',
    ExerciseKind kind = ExerciseKind.machine,
  }) => db
      .into(db.exercises)
      .insert(
        ExercisesCompanion.insert(
          name: 'Ej',
          kind: kind,
          equipment: Value(equipment),
          primaryMuscles: Value(muscles),
          source: ExerciseSource.catalog,
        ),
      );

  /// Entrenamiento en curso con el ejercicio; abre la pantalla de series.
  Future<(int, int)> openSeries(WidgetTester tester, {int sets = 0}) async {
    final gym = await store.gyms.add('Casa', WeightUnit.kg);
    final w = await store.start(DateTime.now(), TimeSlot.tarde, gym);
    final we = await store.addExercise(w, await exercise());
    for (var i = 0; i < sets; i++) {
      await store.addSet(we, 8 + i, const EnteredWeight(50, WeightUnit.kg));
    }
    await pumpApp(tester, store);
    await tester.tap(find.text('Continuar'));
    await settle(tester);
    await tester.tap(find.text('Ej'));
    await settle(tester);
    return (w, we);
  }

  test('equipo en español, desconocido tal cual', () {
    expect(equipmentLabel('body only'), 'Peso corporal');
    expect(equipmentLabel('dumbbell'), 'Mancuerna');
    expect(equipmentLabel('kettlebells'), 'Pesa rusa');
    expect(equipmentLabel('rareza'), 'rareza');
  });

  testWidgets('músculos y equipo en español en sesión, series e Inicio', (
    tester,
  ) async {
    final (w, _) = await openSeries(tester);
    expect(find.text('Pecho · Bíceps · Mancuerna'), findsOneWidget);
    expect(find.textContaining('chest'), findsNothing);
    await store.addSet(
      (await store.items(w)).single.entry.id,
      5,
      const EnteredWeight(10, WeightUnit.kg),
    );
    await store.finish(w);
    await tester.pageBack();
    await settle(tester);
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.text('Hola'), findsOneWidget);
    expect(find.textContaining('Pecho, Bíceps'), findsOneWidget);
  });

  test('gimnasio activo de Ajustes manda; inválido cae al último', () async {
    final a = await store.gyms.add('A', WeightUnit.kg);
    final b = await store.gyms.add('B', WeightUnit.lb);
    await store.start(DateTime(2026, 1, 1), TimeSlot.tarde, a);
    int? chosen = b;
    final s = WorkoutStore(db, activeGymId: () => chosen);
    expect((await s.activeGym()).id, b);
    chosen = 999;
    expect((await s.activeGym()).id, a); // del último entreno
    chosen = null;
    expect((await s.activeGym()).id, a);
  });

  testWidgets('Inicio recarga el perfil al volver a mostrarse', (tester) async {
    await store.gyms.add('Casa', WeightUnit.kg);
    await store.profile.save('Ana');
    Widget app(bool visible) => WorkoutScope(
      store: store,
      pickExercise: (_) async => null,
      child: MaterialApp(
        theme: buildTheme(),
        home: TickerMode(enabled: visible, child: const HomeScreen()),
      ),
    );
    await tester.pumpWidget(app(true));
    await settle(tester);
    expect(find.text('Hola, Ana'), findsOneWidget);
    await tester.pumpWidget(app(false));
    await tester.runAsync(() => store.profile.save('Beto'));
    await tester.pumpWidget(app(true));
    await settle(tester);
    expect(find.text('Hola, Beto'), findsOneWidget);
  });

  testWidgets('por defecto Serie por serie con 3 filas; cambiar de modo '
      'conserva las series', (tester) async {
    final (_, we) = await openSeries(tester, sets: 4);
    // 4 series guardadas: 4 filas × (reps + peso).
    expect(find.byType(TextField), findsNWidgets(8));
    await tester.tap(find.text('Igual para todas'));
    await settle(tester);
    expect(
      tester.widget<TextField>(find.byType(TextField).at(0)).controller!.text,
      '4',
    );
    expect(
      tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text,
      '8',
    );
    await tester.tap(find.text('Serie por serie'));
    await settle(tester);
    expect(find.byType(TextField), findsNWidgets(8));
    final rows = (await tester.runAsync(() => store.sets.of(we)))!;
    expect(rows.map((r) => r.reps), [8, 8, 8, 8]);
  });

  testWidgets('ejercicio nuevo: 3 filas precargadas', (tester) async {
    await openSeries(tester);
    expect(find.byType(TextField), findsNWidgets(6));
  });

  testWidgets('validación: fila en rojo, límite en la unidad, selección', (
    tester,
  ) async {
    final (_, we) = await openSeries(tester, sets: 1);
    final reps = find.byType(TextField).at(0);
    await tester.tap(reps);
    final c = tester.widget<TextField>(reps).controller!;
    expect(
      c.selection,
      TextSelection(baseOffset: 0, extentOffset: c.text.length),
    );
    await tester.enterText(reps, '0');
    await settle(tester);
    expect(tester.widget<TextField>(reps).decoration!.errorText, '');
    expect(find.textContaining('Revisa las series en rojo'), findsOneWidget);
    expect(find.textContaining('hasta 2000 kg'), findsOneWidget);
    final saved = (await tester.runAsync(() => store.sets.of(we)))!;
    expect(saved.single.reps, 8); // inválido: no se guardó
  });

  test('formateador decimal: sin signo ni separadores repetidos', () {
    const f = DecimalInputFormatter();
    String run(String t) => f
        .formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: t))
        .text;
    expect(run('-5'), '5');
    expect(run('1..2'), '1.2');
    expect(run('1,255'), '1,25');
    expect(run('a2b'), '2');
  });

  testWidgets('terminar pide confirmación; vacío avisa que se descarta', (
    tester,
  ) async {
    final gym = await store.gyms.add('Casa', WeightUnit.kg);
    final w = await store.start(DateTime.now(), TimeSlot.tarde, gym);
    await pumpApp(tester, store);
    await tester.tap(find.text('Continuar'));
    await settle(tester);
    expect(find.text('Agrega tu primer ejercicio'), findsOneWidget);
    await tester.tap(find.text('Terminar entrenamiento'));
    await settle(tester);
    expect(find.text('¿Terminar entrenamiento?'), findsOneWidget);
    expect(find.text('No tiene ejercicios: se descartará.'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await settle(tester);
    expect(await tester.runAsync(() => store.workout(w)), isNotNull);
    await tester.tap(find.text('Terminar entrenamiento'));
    await settle(tester);
    await tester.tap(find.text('Descartar'));
    await settle(tester);
    expect(await tester.runAsync(() => store.workout(w)), isNull);
  });

  testWidgets('horizontal: los botones van dentro del scroll', (tester) async {
    final gym = await store.gyms.add('Casa', WeightUnit.kg);
    await store.start(DateTime.now(), TimeSlot.tarde, gym);
    await pumpApp(tester, store, size: const Size(800, 400));
    await tester.ensureVisible(find.text('Continuar'));
    await tester.tap(find.text('Continuar'));
    await settle(tester);
    for (final t in ['+ Agregar ejercicio', 'Terminar entrenamiento']) {
      expect(
        find.descendant(
          of: find.byType(ReorderableListView),
          matching: find.text(t),
          skipOffstage: false, // dentro del scroll, aunque haya que bajar
        ),
        findsOneWidget,
      );
    }
  });
}
