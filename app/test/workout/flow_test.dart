import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymlog/app.dart';
import 'package:gymlog/data/database.dart';
import 'package:gymlog/features/workout/workout_scope.dart';
import 'package:gymlog/features/workout/workout_store.dart';
import 'package:gymlog/theme.dart';
import 'package:gymlog/units.dart';

void main() {
  testWidgets('Nuevo → agregar ejercicio (falso) → registrar → terminar', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final store = WorkoutStore(db);
    await store.gyms.add('Smart Fit Centro', WeightUnit.kg);
    await store.profile.save('Carlos');
    final id = await db
        .into(db.exercises)
        .insert(
          ExercisesCompanion.insert(
            name: 'Prensa de piernas',
            kind: ExerciseKind.machine,
            primaryMuscles: const Value('Pierna'),
            source: ExerciseSource.catalog,
          ),
        );
    final exercise = await (db.select(
      db.exercises,
    )..where((e) => e.id.equals(id))).getSingle();

    await tester.pumpWidget(
      WorkoutScope(
        store: store,
        pickExercise: (_) async => exercise,
        child: MaterialApp.router(
          theme: buildTheme(),
          routerConfig: buildRouter(),
        ),
      ),
    );
    Future<void> settle() async {
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> tapText(String t) async {
      await tester.tap(find.text(t));
      await settle();
    }

    await settle();
    expect(find.text('Hola, Carlos'), findsOneWidget);
    expect(find.text('Smart Fit Centro · kg'), findsOneWidget);
    expect(find.text('Aún no hay entrenamientos'), findsOneWidget);

    await tapText('Registrar entrenamiento');
    expect(find.text('Nuevo entrenamiento'), findsOneWidget);
    await tapText('Empezar');
    expect(find.text('Entrenamiento'), findsOneWidget);

    await tapText('+ Agregar ejercicio');
    expect(find.text('Prensa de piernas'), findsOneWidget);
    // Por defecto "Serie por serie" con 3 filas; se usa "Igual" y se vuelve.
    await tapText('Igual para todas');
    await tester.enterText(find.byType(TextField).at(2), '40');
    await tester.pump();
    expect(
      find.textContaining(
        'Se registrarán 3 series de 10 repeticiones '
        'con 40 kg',
      ),
      findsOneWidget,
    );
    // Volver a filas genera las 3 series con los mismos valores.
    await tapText('Serie por serie');
    expect(find.byType(TextField), findsNWidgets(6));
    await tapText('Guardar ejercicio');
    expect(find.text('3 × 10 · 40 kg'), findsOneWidget);

    // Editar una serie suelta no cambia las otras.
    await tapText('3 × 10 · 40 kg');
    await tester.enterText(find.byType(TextField).at(3), '45');
    await settle();
    await tapText('Guardar ejercicio');
    expect(find.text('10 · 10 · 10 reps · 40 / 45 / 40 kg'), findsOneWidget);

    await tapText('Terminar entrenamiento');
    expect(find.text('¿Terminar entrenamiento?'), findsOneWidget);
    await tapText('Terminar');
    expect(find.text('Hola, Carlos'), findsOneWidget);
    expect(find.text('1 ejercicio · 3 series · Pierna'), findsOneWidget);
    expect(find.text('1 entreno esta semana'), findsOneWidget);
    expect(await store.unfinished(), isNull);
  });

  testWidgets('ejercicio sin peso oculta el peso y guarda NULL; se ofrece '
      'continuar la sesión', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final store = WorkoutStore(db);
    final gym = await store.gyms.add('Casa', WeightUnit.lb);
    final id = await db
        .into(db.exercises)
        .insert(
          ExercisesCompanion.insert(
            name: 'Sentadilla',
            kind: ExerciseKind.bodyweight,
            source: ExerciseSource.custom,
          ),
        );
    final w = await store.start(DateTime.now(), TimeSlot.tarde, gym);
    final we = await store.addExercise(w, id);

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
    Future<void> settle() async {
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await settle();
    expect(find.textContaining('Entrenamiento en curso'), findsOneWidget);
    await tester.tap(find.text('Continuar'));
    await settle();
    expect(find.text('Sentadilla'), findsOneWidget);
    expect(find.text('Sin series'), findsOneWidget);
    await tester.tap(find.text('Sentadilla'));
    await settle();
    expect(find.byType(TextField), findsNWidgets(3)); // reps de 3 filas
    expect(find.textContaining('Peso ('), findsNothing);
    await tester.tap(find.text('Guardar ejercicio'));
    await settle();
    expect(find.text('3 × 10 · sin peso'), findsOneWidget);
    final rows = await tester.runAsync(() => store.sets.of(we));
    expect(rows!.map((r) => r.weightKg), [null, null, null]);
  });
}
