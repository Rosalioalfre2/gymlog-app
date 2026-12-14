import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/database.dart';
import '../../units.dart';
import '../workout/sets.dart' show daysBetween;

const catalogAsset = 'assets/catalog/exercises.json';

const muscleGroups = ['Brazo', 'Pierna', 'Pecho', 'Espalda', 'Hombro', 'Core'];

const groupIcons = {
  'Brazo': Icons.fitness_center,
  'Pierna': Icons.directions_walk,
  'Pecho': Icons.expand,
  'Espalda': Icons.accessibility_new,
  'Hombro': Icons.unfold_more,
  'Core': Icons.self_improvement,
};

const kindLabels = {
  ExerciseKind.machine: 'Máquina',
  ExerciseKind.freeWeight: 'Mancuerna / barra',
  ExerciseKind.cable: 'Cable',
  ExerciseKind.bodyweight: 'Peso corporal',
};

/// Músculo del catálogo (inglés, en la BD) -> (etiqueta en español, grupo).
/// Los ejercicios propios guardan directamente el nombre del grupo.
const _muscles = {
  'abdominals': ('Abdominales', 'Core'),
  'abductors': ('Abductores', 'Pierna'),
  'adductors': ('Aductores', 'Pierna'),
  'biceps': ('Bíceps', 'Brazo'),
  'calves': ('Pantorrillas', 'Pierna'),
  'chest': ('Pecho', 'Pecho'),
  'forearms': ('Antebrazos', 'Brazo'),
  'glutes': ('Glúteos', 'Pierna'),
  'hamstrings': ('Isquios', 'Pierna'),
  'lats': ('Dorsales', 'Espalda'),
  'lower back': ('Lumbar', 'Espalda'),
  'middle back': ('Espalda media', 'Espalda'),
  'neck': ('Cuello', 'Hombro'),
  'quadriceps': ('Cuádriceps', 'Pierna'),
  'shoulders': ('Hombros', 'Hombro'),
  'traps': ('Trapecios', 'Espalda'),
  'triceps': ('Tríceps', 'Brazo'),
};

List<String> splitMuscles(String s) => s.isEmpty ? const [] : s.split(',');

String muscleLabel(String m) => _muscles[m]?.$1 ?? m;

String? groupOfMuscle(String m) =>
    _muscles[m]?.$2 ?? (muscleGroups.contains(m) ? m : null);

extension ExerciseView on Exercise {
  Set<String> get groups => {
    for (final m in splitMuscles(primaryMuscles)) ?groupOfMuscle(m),
  };

  /// Línea tipo "Cuádriceps · Glúteos · Máquina".
  String get subtitle => [
    for (final m in splitMuscles(primaryMuscles)) muscleLabel(m),
    kindLabels[kind]!,
  ].join(' · ');
}

/// Minúsculas y sin acentos, para comparar nombres y buscar.
String fold(String s) {
  const from = 'áàäâéèëêíìïîóòöôúùüûñ';
  const to = 'aaaaeeeeiiiioooouuuun';
  final b = StringBuffer();
  for (final c in s.toLowerCase().split('')) {
    final i = from.indexOf(c);
    b.write(i < 0 ? c : to[i]);
  }
  return b.toString().trim();
}

const _equipmentLabels = {
  'barbell': 'barra',
  'dumbbell': 'mancuerna',
  'cable': 'cable polea',
  'machine': 'máquina',
  'body only': 'peso corporal',
  'kettlebells': 'pesa rusa kettlebell',
  'bands': 'banda elástica',
  'e-z curl bar': 'barra z',
  'medicine ball': 'balón medicinal',
  'exercise ball': 'pelota',
  'foam roll': 'rodillo',
  'other': 'otro',
};

/// Etiqueta en español del equipo (o del tipo si el ejercicio no tiene equipo).
String equipmentLabel(Exercise e) =>
    _equipmentLabels[e.equipment] ?? kindLabels[e.kind]!;

/// Palabras españolas frecuentes -> término en inglés de los nombres.
const _nameAliases = {
  'sentadilla': 'squat',
  'remo': 'row',
  'dominada': 'pull',
  'flexion': 'push-up',
  'zancada': 'lunge',
  'estocada': 'lunge',
  'elevacion': 'raise',
  'apertura': 'fly',
  'jalon': 'pulldown',
  'plancha': 'plank',
  'abdominal': 'crunch',
  'muerto': 'deadlift',
  'puente': 'bridge',
  'encogimiento': 'shrug',
};

bool _matches(Exercise e, String q) {
  final name = fold(e.name);
  final hay = fold(
    [
      e.name,
      for (final m in [
        ...splitMuscles(e.primaryMuscles),
        ...splitMuscles(e.secondaryMuscles),
      ])
        muscleLabel(m),
      ...e.groups,
      equipmentLabel(e),
    ].join(' '),
  );
  return q
      .split(RegExp(r'\s+'))
      .every(
        (w) =>
            hay.contains(w) ||
            (_nameAliases[w] != null && name.contains(_nameAliases[w]!)),
      );
}

/// [kind] y [group] null = sin filtro; se combinan con la búsqueda, que
/// mira nombre, músculos, grupo y equipo (sin acentos ni mayúsculas).
List<Exercise> filterExercises(
  List<Exercise> all, {
  String query = '',
  ExerciseKind? kind,
  String? group,
}) {
  final q = fold(query);
  return [
    for (final e in all)
      if ((kind == null || e.kind == kind) &&
          (group == null || e.groups.contains(group)) &&
          (q.isEmpty || _matches(e, q)))
        e,
  ];
}

const _kindByJson = {
  'machine': ExerciseKind.machine,
  'free_weight': ExerciseKind.freeWeight,
  'cable': ExerciseKind.cable,
  'bodyweight': ExerciseKind.bodyweight,
};

Future<List<Map<String, dynamic>>> _readAsset(AssetBundle bundle) async =>
    List<Map<String, dynamic>>.from(
      jsonDecode(await bundle.loadString(catalogAsset)) as List,
    );

/// Carga el catálogo empaquetado una sola vez: si ya hay filas
/// source='catalog' no hace nada. La transacción evita cargas a medias.
Future<void> ensureCatalogLoaded(AppDatabase db, {AssetBundle? bundle}) async {
  final items = await _readAsset(bundle ?? rootBundle);
  // El conteo va dentro de la transacción: drift serializa las transacciones,
  // así que dos cargas simultáneas no pueden insertar dos veces.
  await db.transaction(() async {
    final count = db.exercises.id.count();
    final existing =
        await (db.selectOnly(db.exercises)
              ..addColumns([count])
              ..where(db.exercises.source.equalsValue(ExerciseSource.catalog)))
            .map((r) => r.read(count))
            .getSingle();
    if (existing != 0) return;
    await db.batch(
      (b) => b.insertAll(db.exercises, [
        for (final e in items)
          ExercisesCompanion.insert(
            name: e['name'] as String,
            kind: _kindByJson[e['kind']]!,
            equipment: Value(e['equipment'] as String?),
            primaryMuscles: Value((e['primary_muscles'] as List).join(',')),
            secondaryMuscles: Value((e['secondary_muscles'] as List).join(',')),
            source: ExerciseSource.catalog,
          ),
      ]),
    );
  });
}

Future<Map<String, List<String>>>? _instructions;

/// Instrucciones por nombre; no están en la tabla, se leen del asset (con caché).
Future<List<String>> instructionsFor(String name, {AssetBundle? bundle}) async {
  _instructions ??= _readAsset(bundle ?? rootBundle).then(
    (items) => {
      for (final e in items)
        e['name'] as String: List<String>.from(e['instructions'] as List),
    },
  );
  return (await _instructions!)[name] ?? const [];
}

/// Error del nombre al crear un ejercicio, o null si es válido.
String? validateExerciseName(String name, Iterable<String> existing) {
  final n = fold(name);
  if (n.isEmpty) return 'Escribe un nombre';
  return existing.any((e) => fold(e) == n)
      ? 'Ya existe un ejercicio con ese nombre'
      : null;
}

/// Última sesión en que se registró [exerciseId], o null si nunca.
Future<({String cuando, String resumen})?> lastRecord(
  AppDatabase db,
  int exerciseId, {
  DateTime? now,
}) async {
  final we = db.workoutExercises;
  final w = db.workouts;
  final last =
      await (db.select(we).join([innerJoin(w, w.id.equalsExp(we.workoutId))])
            ..where(we.exerciseId.equals(exerciseId))
            ..orderBy([OrderingTerm.desc(w.date), OrderingTerm.desc(we.id)])
            ..limit(1))
          .map((r) => (r.readTable(we).id, r.readTable(w).date))
          .getSingleOrNull();
  if (last == null) return null;
  final sets =
      await (db.select(db.setEntries)
            ..where((s) => s.workoutExerciseId.equals(last.$1))
            ..orderBy([(s) => OrderingTerm.asc(s.idx)]))
          .get();
  if (sets.isEmpty) return null;
  final unit = sets.first.enteredUnit ?? WeightUnit.kg;
  final same = sets.every(
    (s) => s.reps == sets.first.reps && s.weightKg == sets.first.weightKg,
  );
  final body = same
      ? '${sets.length} × ${sets.first.reps}'
            '${sets.first.weightKg == null ? '' : ' · ${formatWeight(sets.first.weightKg, unit)}'}'
      : '${sets.length} series · ${sets.map((s) => s.reps).reduce((a, b) => a > b ? a : b)} reps máx.';
  final days = daysBetween(last.$2, now ?? DateTime.now());
  final when = days <= 0
      ? 'hoy'
      : days == 1
      ? 'ayer'
      : 'hace $days días';
  return (cuando: when, resumen: body);
}

/// ¿Tiene series registradas? Un ejercicio así no se puede borrar.
Future<bool> exerciseHasSets(AppDatabase db, int exerciseId) async {
  final we = db.workoutExercises;
  final n = db.setEntries.id.count();
  final c =
      await (db.selectOnly(db.setEntries).join([
              innerJoin(we, we.id.equalsExp(db.setEntries.workoutExerciseId)),
            ])
            ..addColumns([n])
            ..where(we.exerciseId.equals(exerciseId)))
          .map((r) => r.read(n))
          .getSingle();
  return (c ?? 0) > 0;
}

/// Borra un ejercicio propio sin series (y sus filas vacías en sesiones).
/// Devuelve false si tiene series y no se borró.
Future<bool> deleteCustomExercise(AppDatabase db, int exerciseId) =>
    db.transaction(() async {
      if (await exerciseHasSets(db, exerciseId)) return false;
      await (db.delete(
        db.workoutExercises,
      )..where((x) => x.exerciseId.equals(exerciseId))).go();
      await (db.delete(db.exercises)..where(
            (x) =>
                x.id.equals(exerciseId) &
                x.source.equalsValue(ExerciseSource.custom),
          ))
          .go();
      return true;
    });
