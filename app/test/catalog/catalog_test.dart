import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymlog/data/database.dart';
import 'package:gymlog/data/repositories.dart';
import 'package:gymlog/features/catalog/catalog_data.dart';
import 'package:gymlog/features/catalog/catalog_screen.dart';
import 'package:gymlog/features/catalog/create_exercise_screen.dart';
import 'package:gymlog/features/catalog/exercise_detail_screen.dart';
import 'package:gymlog/theme.dart';
import 'package:gymlog/units.dart';

AppDatabase memDb() => AppDatabase(NativeDatabase.memory());

Exercise ex(String name, ExerciseKind kind, String primary) => Exercise(
  id: 0,
  name: name,
  kind: kind,
  primaryMuscles: primary,
  secondaryMuscles: '',
  source: ExerciseSource.catalog,
);

/// Las consultas a sqlite son I/O real: hay que ceder al reloj real.
Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 3; i++) {
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 150)));
    await t.pump(const Duration(milliseconds: 400));
  }
}

void tall(WidgetTester t) {
  t.view.physicalSize = const Size(800, 2400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

Widget app(Widget home) => MaterialApp(theme: buildTheme(), home: home);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final sample = [
    ex('Extensión de piernas', ExerciseKind.machine, 'quadriceps'),
    ex('Prensa de piernas', ExerciseKind.machine, 'quadriceps,glutes'),
    ex('Sentadilla con barra', ExerciseKind.freeWeight, 'quadriceps'),
    ex('Curl de bíceps', ExerciseKind.freeWeight, 'biceps'),
    ex('Polea al pecho', ExerciseKind.cable, 'lats'),
  ];

  test('búsqueda sin acentos ni mayúsculas', () {
    expect(filterExercises(sample, query: 'EXTENSION').map((e) => e.name), [
      'Extensión de piernas',
    ]);
    expect(filterExercises(sample, query: 'biceps').length, 1);
    expect(filterExercises(sample, query: 'bíceps').length, 1);
  });

  test('filtros de tipo y grupo se combinan con la búsqueda', () {
    expect(filterExercises(sample, group: 'Pierna').length, 3);
    expect(
      filterExercises(
        sample,
        group: 'Pierna',
        kind: ExerciseKind.machine,
      ).length,
      2,
    );
    expect(
      filterExercises(
        sample,
        group: 'Pierna',
        kind: ExerciseKind.machine,
        query: 'prensa',
      ),
      hasLength(1),
    );
    expect(
      filterExercises(sample, group: 'Brazo', kind: ExerciseKind.cable),
      isEmpty,
    );
  });

  test('carga del catálogo idempotente', () async {
    final db = memDb();
    addTearDown(db.close);
    await ensureCatalogLoaded(db);
    final n = (await ExerciseRepository(db).search('')).length;
    expect(n, greaterThan(800));
    await ensureCatalogLoaded(db);
    expect((await ExerciseRepository(db).search('')).length, n);
  });

  test('validación del nombre', () {
    expect(validateExerciseName('  ', []), isNotNull);
    expect(validateExerciseName('Prensa', ['prensa']), isNotNull);
    expect(validateExerciseName('Remo', ['Prensa']), isNull);
  });

  testWidgets('formulario: nombre vacío y duplicado no guardan', (t) async {
    final db = memDb();
    addTearDown(db.close);
    await t.runAsync(
      () => ExerciseRepository(db).add(
        ExercisesCompanion.insert(
          name: 'Prensa de piernas',
          kind: ExerciseKind.machine,
          source: ExerciseSource.catalog,
        ),
      ),
    );
    tall(t);
    await t.pumpWidget(app(CreateExerciseScreen(db: db)));
    await t.tap(find.text('Guardar ejercicio'));
    await settle(t);
    expect(find.text('Escribe un nombre'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'PRENSA de piernas');
    await t.tap(find.text('Guardar ejercicio'));
    await settle(t);
    expect(find.text('Ya existe un ejercicio con ese nombre'), findsOneWidget);
    expect(
      (await t.runAsync(() => ExerciseRepository(db).search('')))!.length,
      1,
    );
  });

  testWidgets('formulario guarda ejercicio propio', (t) async {
    final db = memDb();
    addTearDown(db.close);
    tall(t);
    await t.pumpWidget(app(CreateExerciseScreen(db: db)));
    await t.enterText(find.byType(TextField), 'Press de hombro');
    await t.tap(find.text('Hombro'));
    await t.tap(find.text('Guardar ejercicio'));
    await settle(t);
    final all = (await t.runAsync(() => ExerciseRepository(db).search('')))!;
    expect(all.single.source, ExerciseSource.custom);
    expect(all.single.primaryMuscles, 'Hombro');
  });

  testWidgets('pantalla catálogo filtra y detalle devuelve en selección', (
    t,
  ) async {
    final db = memDb();
    addTearDown(db.close);
    await t.runAsync(() => ensureCatalogLoaded(db));
    Exercise? picked;
    tall(t);
    await t.pumpWidget(
      app(
        Builder(
          builder: (c) => TextButton(
            onPressed: () async => picked = await pickExercise(c, db),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await t.tap(find.text('abrir'));
    await settle(t);
    await t.enterText(find.byType(TextField), 'leg press');
    await settle(t);
    await t.tap(find.byTooltip('Filtros'));
    await settle(t);
    await t.tap(find.text('Pierna'));
    await settle(t);
    await t.tapAt(const Offset(10, 10)); // cierra la hoja
    await settle(t);
    expect(find.byType(ExerciseTile), findsWidgets);
    await t.tap(find.byType(ExerciseTile).first);
    await settle(t);
    expect(find.text('Cómo hacerlo'), findsOneWidget);
    expect(find.textContaining('Último registro'), findsNothing);
    await t.tap(find.text('Agregar al entrenamiento'));
    await settle(t);
    expect(picked?.name.toLowerCase(), contains('leg press'));
  });

  testWidgets('detalle en exploración sin botón; último registro si existe', (
    t,
  ) async {
    final db = memDb();
    addTearDown(db.close);
    final e = (await t.runAsync(() async {
      final id = await ExerciseRepository(db).add(
        ExercisesCompanion.insert(
          name: 'Prensa',
          kind: ExerciseKind.machine,
          primaryMuscles: const Value('quadriceps'),
          source: ExerciseSource.custom,
        ),
      );
      final gym = await GymRepository(db).add('Gym', WeightUnit.kg);
      final w = await WorkoutRepository(db).add(
        DateTime.now().subtract(const Duration(days: 3)),
        TimeSlot.tarde,
        gym,
      );
      final we = await WorkoutRepository(db).addExercise(w, id, 0);
      for (var i = 0; i < 3; i++) {
        await SetRepository(db)
            .add(we, i, 12, const EnteredWeight(90, WeightUnit.kg));
      }
      return (await ExerciseRepository(db).search('')).single;
    }))!;
    tall(t);
    await t.pumpWidget(app(ExerciseDetailScreen(db: db, exercise: e)));
    await settle(t);
    expect(find.text('Agregar al entrenamiento'), findsNothing);
    expect(find.text('Último registro · hace 3 días'), findsOneWidget);
    expect(find.text('3 × 12 · 90 kg'), findsOneWidget);
  });

  test('dos cargas simultáneas no duplican el catálogo', () async {
    final db = memDb();
    addTearDown(db.close);
    await Future.wait([ensureCatalogLoaded(db), ensureCatalogLoaded(db)]);
    final once = memDb();
    addTearDown(once.close);
    await ensureCatalogLoaded(once);
    expect(
      (await ExerciseRepository(db).search('')).length,
      (await ExerciseRepository(once).search('')).length,
    );
  });

  test('search trata % y _ como texto literal', () async {
    final db = memDb();
    addTearDown(db.close);
    final repo = ExerciseRepository(db);
    for (final n in ['Press 100%', 'Press_x', 'Press normal']) {
      await repo.add(
        ExercisesCompanion.insert(
          name: n,
          kind: ExerciseKind.machine,
          source: ExerciseSource.custom,
        ),
      );
    }
    expect((await repo.search('%')).map((e) => e.name), ['Press 100%']);
    expect((await repo.search('_')).map((e) => e.name), ['Press_x']);
    expect((await repo.search('')).length, 3);
    expect((await repo.search('PRESS N')).length, 1);
  });

  testWidgets('doble toque en guardar inserta una sola vez', (t) async {
    final db = memDb();
    addTearDown(db.close);
    tall(t);
    await t.pumpWidget(app(CreateExerciseScreen(db: db)));
    await t.enterText(find.byType(TextField), 'Remo');
    await t.tap(find.text('Core'));
    await t.tap(find.text('Guardar ejercicio'));
    await t.tap(find.text('Guardar ejercicio'), warnIfMissed: false);
    await settle(t);
    final all = (await t.runAsync(() => ExerciseRepository(db).search('')))!;
    expect(all.length, 1);
  });

  test('último registro: ayer es ayer aunque pasen <24 h', () async {
    final db = memDb();
    addTearDown(db.close);
    final id = await ExerciseRepository(db).add(
      ExercisesCompanion.insert(
        name: 'X',
        kind: ExerciseKind.machine,
        source: ExerciseSource.custom,
      ),
    );
    final gym = await GymRepository(db).add('G', WeightUnit.kg);
    final w = await WorkoutRepository(db)
        .add(DateTime(2026, 3, 8, 23, 30), TimeSlot.noche, gym);
    final we = await WorkoutRepository(db).addExercise(w, id, 0);
    await SetRepository(db).add(we, 0, 10);
    final r = await lastRecord(db, id, now: DateTime(2026, 3, 9, 0, 30));
    expect(r!.cuando, 'ayer');
  });

  Future<Widget> openCatalog(
    WidgetTester t,
    AppDatabase db, {
    bool selecting = true,
  }) async {
    await t.runAsync(() => ensureCatalogLoaded(db));
    return app(CatalogScreen(db: db, selecting: selecting));
  }

  testWidgets('selección: botón + agrega directo; exploración no lo muestra', (
    t,
  ) async {
    final db = memDb();
    addTearDown(db.close);
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    Exercise? picked;
    await t.pumpWidget(
      app(
        Builder(
          builder: (c) => TextButton(
            onPressed: () async => picked = await pickExercise(c, db),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await t.runAsync(() => ensureCatalogLoaded(db));
    await t.tap(find.text('abrir'));
    await settle(t);
    final btn = find.byTooltip(RegExp(r'^Agregar '));
    expect(btn, findsWidgets);
    expect(t.getSize(btn.first).height, greaterThanOrEqualTo(48));
    await t.tap(btn.first);
    await settle(t);
    expect(picked, isNotNull);

    await t.pumpWidget(await openCatalog(t, db, selecting: false));
    await settle(t);
    expect(find.byTooltip(RegExp(r'^Agregar ')), findsNothing);
  });

  testWidgets('catálogo muestra más de 6 ejercicios en pantalla normal', (
    t,
  ) async {
    final db = memDb();
    addTearDown(db.close);
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(await openCatalog(t, db, selecting: false));
    await settle(t);
    final visible = find
        .byType(ExerciseTile)
        .evaluate()
        .where((e) => t.getRect(find.byWidget(e.widget)).bottom <= 844 - 130)
        .length;
    expect(visible, greaterThan(6));
  });

  test('búsqueda por músculo, grupo, equipo y alias en español', () async {
    final db = memDb();
    addTearDown(db.close);
    await ensureCatalogLoaded(db);
    final all = await ExerciseRepository(db).search('');
    List<Exercise> f(String q) => filterExercises(all, query: q);
    expect(f('pecho'), isNotEmpty);
    expect(f('CUADRICEPS'), isNotEmpty);
    expect(f('maquina'), isNotEmpty);
    expect(f('mancuerna'), isNotEmpty);
    expect(f('barra'), isNotEmpty);
    expect(f('Brazo'), isNotEmpty);
    expect(f('sentadilla'), isNotEmpty);
    final tri = f('triceps');
    expect(
      tri.every(
        (e) => '${e.primaryMuscles},${e.secondaryMuscles}'.contains('triceps'),
      ),
      isTrue,
    );
    expect(
      tri.length,
      all
          .where(
            (e) =>
                '${e.primaryMuscles},${e.secondaryMuscles}'.contains('triceps'),
          )
          .length,
    );
  });

  testWidgets('ejercicio propio exige al menos un músculo', (t) async {
    final db = memDb();
    addTearDown(db.close);
    tall(t);
    await t.pumpWidget(app(CreateExerciseScreen(db: db)));
    await t.enterText(find.byType(TextField), 'Remo');
    await t.tap(find.text('Guardar ejercicio'));
    await settle(t);
    expect(find.text('Elige al menos un músculo'), findsOneWidget);
    expect(
      (await t.runAsync(() => ExerciseRepository(db).search('')))!,
      isEmpty,
    );
  });

  testWidgets('editar ejercicio propio cambia nombre, tipo y músculos', (
    t,
  ) async {
    final db = memDb();
    addTearDown(db.close);
    final e = (await t.runAsync(() async {
      await ExerciseRepository(db).add(
        ExercisesCompanion.insert(
          name: 'Mio',
          kind: ExerciseKind.machine,
          primaryMuscles: const Value('Core'),
          source: ExerciseSource.custom,
        ),
      );
      return (await ExerciseRepository(db).search('')).single;
    }))!;
    tall(t);
    await t.pumpWidget(app(CreateExerciseScreen(db: db, exercise: e)));
    await t.enterText(find.byType(TextField), 'Mio 2');
    await t.tap(find.text('Cable'));
    await t.tap(find.text('Pecho'));
    await t.tap(find.text('Guardar ejercicio'));
    await settle(t);
    final r = (await t.runAsync(() => ExerciseRepository(db).search('')))!
        .single;
    expect(
      (r.name, r.kind, r.primaryMuscles),
      ('Mio 2', ExerciseKind.cable, 'Core,Pecho'),
    );
  });

  test('borrar ejercicio propio solo sin series', () async {
    final db = memDb();
    addTearDown(db.close);
    final repo = ExerciseRepository(db);
    Future<int> mk(String n) => repo.add(
      ExercisesCompanion.insert(
        name: n,
        kind: ExerciseKind.machine,
        source: ExerciseSource.custom,
      ),
    );
    final libre = await mk('Libre');
    final usado = await mk('Usado');
    final gym = await GymRepository(db).add('G', WeightUnit.kg);
    final w = await WorkoutRepository(db)
        .add(DateTime.now(), TimeSlot.tarde, gym);
    final we = await WorkoutRepository(db).addExercise(w, usado, 0);
    await SetRepository(db).add(we, 0, 10);
    expect(await deleteCustomExercise(db, usado), isFalse);
    expect(await exerciseHasSets(db, usado), isTrue);
    expect(await deleteCustomExercise(db, libre), isTrue);
    expect((await repo.search('')).map((e) => e.name), ['Usado']);
  });

  testWidgets(
    'crear ejercicio con varias fotos respeta tope de 5, portada y quitar',
    (t) async {
      final db = memDb();
      addTearDown(db.close);
      tall(t);
      await t.pumpWidget(
        app(
          CreateExerciseScreen(
            db: db,
            pickMultiPhotos: () async => [
              '/tmp/f1.jpg',
              '/tmp/f2.jpg',
              '/tmp/f3.jpg',
              '/tmp/f4.jpg',
              '/tmp/f5.jpg',
              '/tmp/f6.jpg',
            ],
            savePhoto: (p) async => p,
          ),
        ),
      );
      expect(find.text('0 de 5'), findsOneWidget);
      await t.tap(find.text('Galería'));
      await settle(t);
      expect(find.text('5 de 5'), findsOneWidget);
      expect(find.text('Portada'), findsOneWidget);

      // Quita una foto y guarda.
      await t.tap(find.text('×').first);
      await t.pump();
      expect(find.text('4 de 5'), findsOneWidget);

      await t.enterText(find.byType(TextField), 'Máquina nueva');
      await t.tap(find.text('Pecho'));
      await t.tap(find.text('Guardar ejercicio'));
      await settle(t);

      final ex = (await t.runAsync(() => ExerciseRepository(db).search('')))!
          .single;
      final photos = (await t.runAsync(
        () => ExercisePhotoRepository(db).of(ex.id),
      ))!;
      expect(photos.map((p) => p.path), [
        '/tmp/f2.jpg',
        '/tmp/f3.jpg',
        '/tmp/f4.jpg',
        '/tmp/f5.jpg',
      ]);
      expect(ex.image, '/tmp/f2.jpg');
    },
  );

  testWidgets(
    'detalle con fotos propias muestra carrusel, contador y miniaturas',
    (t) async {
      final db = memDb();
      addTearDown(db.close);
      final e = (await t.runAsync(() async {
        final id = await ExerciseRepository(db).add(
          ExercisesCompanion.insert(
            name: 'Press gym',
            kind: ExerciseKind.machine,
            primaryMuscles: const Value('Pecho'),
            image: const Value('/tmp/a.jpg'),
            source: ExerciseSource.custom,
          ),
        );
        await ExercisePhotoRepository(db).saveAll(id, [
          '/tmp/a.jpg',
          '/tmp/b.jpg',
        ]);
        return (await ExerciseRepository(db).search('')).single;
      }))!;
      tall(t);
      await t.pumpWidget(app(ExerciseDetailScreen(db: db, exercise: e)));
      await settle(t);

      expect(find.byType(PageView), findsOneWidget);
      expect(find.text('1 / 2'), findsOneWidget);
      expect(find.bySemanticsLabel('Foto 2 de 2'), findsOneWidget);

      await t.tap(find.bySemanticsLabel('Foto 2 de 2'));
      await t.pumpAndSettle();
      expect(find.text('2 / 2'), findsOneWidget);
    },
  );
}
