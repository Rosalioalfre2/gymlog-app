import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymlog/app.dart';
import 'package:gymlog/app_root.dart';
import 'package:gymlog/data/database.dart';
import 'package:gymlog/data/repositories.dart';
import 'package:gymlog/features/catalog/catalog_data.dart';
import 'package:gymlog/features/catalog/catalog_screen.dart';
import 'package:gymlog/features/catalog/exercise_detail_screen.dart';
import 'package:gymlog/features/settings/app_prefs.dart';
import 'package:gymlog/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppPrefs idioma', () {
    test('usa el idioma del sistema si es es/en, si no cae en es', () async {
      SharedPreferences.setMockInitialValues({});
      expect((await AppPrefs.load(systemLanguage: 'es')).language, 'es');
      expect((await AppPrefs.load(systemLanguage: 'en')).language, 'en');
      expect((await AppPrefs.load(systemLanguage: 'fr')).language, 'es');
      expect((await AppPrefs.load(systemLanguage: 'ja')).language, 'es');
    });

    test('cambiar idioma persiste al recargar AppPrefs', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await AppPrefs.load(systemLanguage: 'es');
      expect(prefs.language, 'es');

      await prefs.setLanguage('en');
      expect(prefs.language, 'en');

      final reloaded = await AppPrefs.load(systemLanguage: 'es');
      expect(reloaded.language, 'en');

      await reloaded.setLanguage('es');
      final reloadedEs = await AppPrefs.load(systemLanguage: 'en');
      expect(reloadedEs.language, 'es');
    });
  });

  group('assets/catalog/exercises.es.json', () {
    test('tiene los 887 ids completos sin valores vacíos', () async {
      final rawEn =
          jsonDecode(await rootBundle.loadString(catalogAsset)) as List;
      final rawEs =
          jsonDecode(await rootBundle.loadString(catalogEsAsset))
              as Map<String, dynamic>;

      final enIds = [for (final e in rawEn) e['id'] as String];
      expect(enIds.length, 887);
      expect(rawEs.length, 887);
      expect(rawEs.keys.toSet(), enIds.toSet());

      for (final id in enIds) {
        final v = rawEs[id];
        expect(v, isA<String>(), reason: 'Falta traducción para $id');
        expect(
          (v as String).trim(),
          isNotEmpty,
          reason: 'Traducción vacía para $id',
        );
      }

      expect(rawEs['Barbell_Squat'], 'Sentadilla con barra');
    });
  });

  group('Traducciones de catálogo y búsqueda bilingüe', () {
    test('muscleLabel, muscleGroupLabel, equipmentLabel y kindLabel respetan el idioma', () {
      expect(muscleLabel('quadriceps', lang: 'es'), 'Cuádriceps');
      expect(muscleLabel('quadriceps', lang: 'en'), 'Quadriceps');
      expect(muscleLabel('chest', lang: 'es'), 'Pecho');
      expect(muscleLabel('chest', lang: 'en'), 'Chest');
      expect(muscleGroupLabel('Pierna', lang: 'es'), 'Pierna');
      expect(muscleGroupLabel('Pierna', lang: 'en'), 'Legs');
      expect(muscleGroupLabel('Espalda', lang: 'en'), 'Back');
      expect(kindLabel(ExerciseKind.freeWeight, lang: 'es'), 'Mancuerna / barra');
      expect(kindLabel(ExerciseKind.freeWeight, lang: 'en'), 'Dumbbell / barbell');

      const ex = Exercise(
        id: 1,
        name: 'Barbell Squat',
        kind: ExerciseKind.freeWeight,
        equipment: 'barbell',
        primaryMuscles: 'quadriceps',
        secondaryMuscles: 'glutes',
        source: ExerciseSource.catalog,
      );
      expect(equipmentLabel(ex, lang: 'es'), 'barra');
      expect(equipmentLabel(ex, lang: 'en'), 'barbell');
      expect(ex.subtitleFor('es'), 'Cuádriceps · Mancuerna / barra');
      expect(ex.subtitleFor('en'), 'Quadriceps · Dumbbell / barbell');
    });

    test('displayName traduce catálogo en es, mantiene inglés si falta y nunca traduce propios', () async {
      final namesEs = await loadExerciseNamesEs();
      const squat = Exercise(
        id: 1,
        name: 'Barbell Squat',
        kind: ExerciseKind.freeWeight,
        equipment: 'barbell',
        primaryMuscles: 'quadriceps',
        secondaryMuscles: '',
        source: ExerciseSource.catalog,
      );
      const unknownCatalog = Exercise(
        id: 2,
        name: 'Unknown Catalog Move',
        kind: ExerciseKind.machine,
        primaryMuscles: 'chest',
        secondaryMuscles: '',
        source: ExerciseSource.catalog,
      );
      const custom = Exercise(
        id: 3,
        name: 'Barbell Squat',
        kind: ExerciseKind.freeWeight,
        primaryMuscles: 'Pierna',
        secondaryMuscles: '',
        source: ExerciseSource.custom,
      );

      expect(
        exerciseDisplayName(squat, lang: 'es', namesEs: namesEs),
        'Sentadilla con barra',
      );
      expect(
        exerciseDisplayName(squat, lang: 'en', namesEs: namesEs),
        'Barbell Squat',
      );
      expect(
        exerciseDisplayName(unknownCatalog, lang: 'es', namesEs: namesEs),
        'Unknown Catalog Move',
      );
      expect(
        exerciseDisplayName(custom, lang: 'es', namesEs: namesEs),
        'Barbell Squat',
      );
    });

    test('búsqueda encuentra por nombre en español y en inglés', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await ensureCatalogLoaded(db);
      final namesEs = await loadExerciseNamesEs();
      final all = await ExerciseRepository(db).search('');

      final byEs = filterExercises(
        all,
        query: 'Sentadilla con barra',
        lang: 'es',
        namesEs: namesEs,
      );
      expect(byEs.any((e) => e.name == 'Barbell Squat'), isTrue);

      final byEnInEs = filterExercises(
        all,
        query: 'Barbell Squat',
        lang: 'es',
        namesEs: namesEs,
      );
      expect(byEnInEs.any((e) => e.name == 'Barbell Squat'), isTrue);

      final byEsInEn = filterExercises(
        all,
        query: 'Sentadilla con barra',
        lang: 'en',
        namesEs: namesEs,
      );
      expect(byEsInEn.any((e) => e.name == 'Barbell Squat'), isTrue);
    });
  });

  group('UI cambia de idioma sin reiniciar', () {
    testWidgets('selector en Ajustes cambia textos y persiste', (t) async {
      SharedPreferences.setMockInitialValues({'language': 'es'});
      final prefs = await AppPrefs.load(systemLanguage: 'es');
      appDb = AppDatabase(NativeDatabase.memory());
      addTearDown(appDb.close);

      await t.pumpWidget(
        AppRoot(
          prefs: prefs,
          openDatabase: () async => AppDatabase(NativeDatabase.memory()),
        ),
      );
      await t.pumpAndSettle();

      // Inicialmente en español.
      expect(find.text('Ajustes'), findsOneWidget);
      await t.tap(find.text('Ajustes'));
      await t.pumpAndSettle();
      expect(find.text('Idioma'), findsOneWidget);
      expect(find.text('Unidad preferida'), findsOneWidget);

      // Cambiar a English sin reiniciar.
      await t.tap(find.text('English'));
      await t.pumpAndSettle();

      expect(prefs.language, 'en');
      expect(find.text('Settings'), findsWidgets);
      expect(find.text('Language'), findsOneWidget);
      expect(find.text('Preferred unit'), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Catalog'), findsOneWidget);

      // Volver a Español.
      await t.tap(find.text('Español'));
      await t.pumpAndSettle();

      expect(prefs.language, 'es');
      expect(find.text('Idioma'), findsOneWidget);
      expect(find.text('Unidad preferida'), findsOneWidget);

      await t.pumpWidget(const SizedBox());
    });

    testWidgets('catálogo y detalle muestran nombre traducido en es e inglés en en', (
      t,
    ) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await t.runAsync(() async {
        await ExerciseRepository(db).add(
          ExercisesCompanion.insert(
            name: 'Barbell Squat',
            kind: ExerciseKind.freeWeight,
            equipment: const Value('barbell'),
            primaryMuscles: const Value('quadriceps'),
            source: ExerciseSource.catalog,
          ),
        );
        await loadExerciseNamesEs();
      });

      Widget wrap(Locale locale, Widget home) => MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      );

      // En español muestra "Sentadilla con barra".
      await t.pumpWidget(wrap(const Locale('es'), CatalogScreen(db: db)));
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pumpAndSettle();
      expect(find.text('Sentadilla con barra'), findsOneWidget);

      // En detalle también muestra "Sentadilla con barra".
      final ex = (await t.runAsync(() => ExerciseRepository(db).search('')))!.single;
      await t.pumpWidget(
        wrap(const Locale('es'), ExerciseDetailScreen(db: db, exercise: ex)),
      );
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pumpAndSettle();
      expect(find.text('Sentadilla con barra'), findsOneWidget);
      expect(find.text('Músculos'), findsOneWidget);

      // En inglés muestra "Barbell Squat" y "Muscles".
      await t.pumpWidget(
        wrap(const Locale('en'), ExerciseDetailScreen(db: db, exercise: ex)),
      );
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pumpAndSettle();
      expect(find.text('Barbell Squat'), findsOneWidget);
      expect(find.text('Muscles'), findsOneWidget);
    });
  });
}
