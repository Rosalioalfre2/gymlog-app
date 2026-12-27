import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/database.dart';
import '../../l10n/l10n.dart';
import '../../units.dart';
import '../workout/sets.dart' show daysBetween;
import 'cardio_activities.dart' show isFlexibilityExercise;

const catalogAsset = 'assets/catalog/exercises.json';
const catalogEsAsset = 'assets/catalog/exercises.es.json';

/// Claves canónicas de grupos musculares (se guardan así en ejercicios propios).
const muscleGroups = ['Brazo', 'Pierna', 'Pecho', 'Espalda', 'Hombro', 'Core'];

const _muscleGroupLabelsEn = {
  'Brazo': 'Arms',
  'Pierna': 'Legs',
  'Pecho': 'Chest',
  'Espalda': 'Back',
  'Hombro': 'Shoulders',
  'Core': 'Core',
  'Otros': 'Other',
};

/// Nombre visible de un grupo muscular en el idioma elegido.
String muscleGroupLabel(String group, {String lang = 'es'}) =>
    lang == 'en' ? (_muscleGroupLabelsEn[group] ?? group) : group;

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

const _kindLabelsEn = {
  ExerciseKind.machine: 'Machine',
  ExerciseKind.freeWeight: 'Dumbbell / barbell',
  ExerciseKind.cable: 'Cable',
  ExerciseKind.bodyweight: 'Bodyweight',
};

/// Etiqueta del tipo de ejercicio en el idioma elegido.
String kindLabel(ExerciseKind kind, {String lang = 'es'}) =>
    (lang == 'en' ? _kindLabelsEn[kind] : kindLabels[kind])!;

/// Músculo del catálogo (inglés, en la BD) -> (etiqueta es, etiqueta en, grupo).
/// Los ejercicios propios guardan directamente la clave del grupo.
const _muscles = {
  'abdominals': ('Abdominales', 'Abdominals', 'Core'),
  'abductors': ('Abductores', 'Abductors', 'Pierna'),
  'adductors': ('Aductores', 'Adductors', 'Pierna'),
  'biceps': ('Bíceps', 'Biceps', 'Brazo'),
  'calves': ('Pantorrillas', 'Calves', 'Pierna'),
  'chest': ('Pecho', 'Chest', 'Pecho'),
  'forearms': ('Antebrazos', 'Forearms', 'Brazo'),
  'glutes': ('Glúteos', 'Glutes', 'Pierna'),
  'hamstrings': ('Isquios', 'Hamstrings', 'Pierna'),
  'lats': ('Dorsales', 'Lats', 'Espalda'),
  'lower back': ('Lumbar', 'Lower back', 'Espalda'),
  'middle back': ('Espalda media', 'Middle back', 'Espalda'),
  'neck': ('Cuello', 'Neck', 'Hombro'),
  'quadriceps': ('Cuádriceps', 'Quadriceps', 'Pierna'),
  'shoulders': ('Hombros', 'Shoulders', 'Hombro'),
  'traps': ('Trapecios', 'Traps', 'Espalda'),
  'triceps': ('Tríceps', 'Triceps', 'Brazo'),
};

List<String> splitMuscles(String s) => s.isEmpty ? const [] : s.split(',');

String muscleLabel(String m, {String lang = 'es'}) {
  final entry = _muscles[m];
  if (entry != null) return lang == 'en' ? entry.$2 : entry.$1;
  return muscleGroupLabel(m, lang: lang);
}

String? groupOfMuscle(String m) =>
    _muscles[m]?.$3 ?? (muscleGroups.contains(m) ? m : null);

extension ExerciseView on Exercise {
  Set<String> get groups => {
    for (final m in splitMuscles(primaryMuscles)) ?groupOfMuscle(m),
  };

  /// Línea tipo "Cuádriceps · Glúteos · Máquina".
  String subtitleFor(String lang) => [
    for (final m in splitMuscles(primaryMuscles)) muscleLabel(m, lang: lang),
    kindLabel(kind, lang: lang),
  ].join(' · ');

  String get subtitle => subtitleFor('es');
}

/// Músculo primario principal de un ejercicio (el primero de [primaryMuscles]),
/// o null si no tiene ninguno registrado.
String? primaryMuscleOf(Exercise e) {
  for (final m in splitMuscles(e.primaryMuscles)) {
    final t = m.trim();
    if (t.isNotEmpty) return t;
  }
  return null;
}

/// Patrón de movimiento según el nombre (inglés del catálogo o español propio).
/// Gana el primero que coincide: lo específico va antes que lo general.
final _movements = [
  for (final (words, movement) in const [
    ('calf|pantorrilla|gemelo', 'calf'),
    ('squat|lunge|step|leg press|sentadilla|zancada|estocada|prensa', 'squat'),
    (
      'deadlift|good ?morning|hyperextension|pull.?through|peso muerto',
      'hinge',
    ),
    ('thrust|bridge|puente', 'bridge'),
    ('rear delt|rear lateral|reverse.*fly|face pull|pajaro', 'rear delt'),
    ('fly|flies|crossover|butterfly|pec deck|apertura|cruce', 'fly'),
    ('front.*raise|elevacion(es)? frontal', 'front raise'),
    ('lateral|elevacion', 'lateral raise'),
    ('upright|remo al menton', 'upright row'),
    ('pull-?down|pull-?up|(?<!to )chin|jalon|dominada', 'vertical pull'),
    ('row|remo', 'row'),
    ('pullover', 'pullover'),
    ('shrug|encogimiento', 'shrug'),
    ('curl|flexion de pierna', 'curl'),
    ('pushdown|extension|skull|kickback|patada', 'extension'),
    ('crunch|sit-?up|abdominal', 'crunch'),
    ('leg raise|knee raise|elevacion de piernas', 'leg raise'),
    ('press|push-?up|dip|flexion|fondos', 'press'),
  ])
    (RegExp('\\b(?:$words)'), movement),
];

String? movementOf(Exercise e) {
  final name = fold(e.name);
  for (final (pattern, movement) in _movements) {
    if (pattern.hasMatch(name)) return movement;
  }
  return null;
}

/// Mismo músculo primario. Los ejercicios propios guardan el grupo ('Pierna'),
/// así que con ellos se compara por grupo.
bool sameMuscle(Exercise a, Exercise b) {
  final pa = primaryMuscleOf(a), pb = primaryMuscleOf(b);
  if (pa == null || pb == null) return false;
  if (muscleGroups.contains(pa) || muscleGroups.contains(pb)) {
    return groupOfMuscle(pa) == groupOfMuscle(pb);
  }
  return fold(pa) == fold(pb);
}

/// Equivalente: otro ejercicio del mismo músculo y el mismo movimiento, sin
/// importar el equipo (la máquina puede estar ocupada o dañada).
bool isEquivalentExercise(Exercise a, Exercise b) =>
    a.id != b.id && sameMuscle(a, b) && movementOf(a) == movementOf(b);

const _commonEquipment = {
  null,
  'barbell',
  'dumbbell',
  'machine',
  'cable',
  'body only',
  'e-z curl bar',
};

/// Cardio, olímpicos y saltos: no reemplazan a un ejercicio de fuerza.
final _conditioning = RegExp(
  r'jerk|snatch|clean|jump|sprint|burpee|bike|mill|jog|running|\bhops?\b|bound|circle|boxing|throw|swing',
);

/// Variantes menos comunes: van después de la versión básica.
final _variant = RegExp(
  r'chain|band|board|deficit|partial|isometric|plyo|clock|neck press|anti|push press|guillotine|incline|decline|wide|close|reverse|one.arm|single|alternat|behind',
);

/// Palabras del nombre que describen el ejercicio y no el equipo.
Set<String> _words(Exercise e) => fold(e.name)
    .split(RegExp(r'[^a-z]+'))
    .map((w) => w.endsWith('s') ? w.substring(0, w.length - 1) : w)
    .toSet()
    .difference(const {
      '',
      'machine',
      'barbell',
      'dumbbell',
      'cable',
      'smith',
      'leverage',
      'leg',
      'the',
      'a',
      'on',
      'with',
      'of',
      'to',
      'de',
      'en',
      'con',
      'grip',
      'attachment',
    });

/// Reemplazos recomendados para [current], del más parecido al menos: primero
/// el mismo movimiento, luego nombre y músculos parecidos con equipo común.
/// Como mucho [perKind] por tipo de equipo, para que siempre haya alternativas.
List<Exercise> equivalentExercises(
  Exercise current,
  Iterable<Exercise> all, {
  String lang = 'es',
  Map<String, String>? namesEs,
  int perKind = 4,
  int limit = 12,
}) {
  final movement = movementOf(current);
  final words = _words(current);
  final secondary = splitMuscles(current.secondaryMuscles).toSet();
  final stretching = isFlexibilityExercise(current);
  int score(Exercise e) {
    final name = e.name.toLowerCase();
    final other = movementOf(e);
    return (movement != null && other == movement ? 100 : 0) +
        5 * _words(e).where(words.contains).length +
        4 * splitMuscles(e.secondaryMuscles).where(secondary.contains).length +
        (_commonEquipment.contains(e.equipment) ? 10 : 0) -
        (_variant.hasMatch(name) ? 6 : 0) -
        (other == null && movement != null ? 20 : 0) -
        (_conditioning.hasMatch(name) ? 150 : 0);
  }

  String shown(Exercise e) =>
      fold(exerciseDisplayName(e, lang: lang, namesEs: namesEs));

  final ranked = [
    for (final e in all)
      if (e.id != current.id &&
          sameMuscle(current, e) &&
          isFlexibilityExercise(e) == stretching)
        (score(e), e),
  ];
  // A igual puntaje, el nombre más corto suele ser la variante básica.
  ranked.sort((a, b) {
    if (a.$1 != b.$1) return b.$1 - a.$1;
    final length = a.$2.name.length - b.$2.name.length;
    return length != 0 ? length : shown(a.$2).compareTo(shown(b.$2));
  });
  final count = <ExerciseKind, int>{};
  return [
    for (final (_, e) in ranked)
      if ((count[e.kind] = (count[e.kind] ?? 0) + 1) <= perKind) e,
  ].take(limit).toList();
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

const _equipmentLabelsEn = {
  'barbell': 'barbell',
  'dumbbell': 'dumbbell',
  'cable': 'cable pulley',
  'machine': 'machine',
  'body only': 'bodyweight',
  'kettlebells': 'kettlebell',
  'bands': 'resistance band',
  'e-z curl bar': 'EZ curl bar',
  'medicine ball': 'medicine ball',
  'exercise ball': 'exercise ball',
  'foam roll': 'foam roller',
  'other': 'other',
};

/// Etiqueta del equipo en el idioma elegido (o del tipo si no tiene equipo).
String equipmentLabel(Exercise e, {String lang = 'es'}) {
  final map = lang == 'en' ? _equipmentLabelsEn : _equipmentLabels;
  return map[e.equipment] ?? kindLabel(e.kind, lang: lang);
}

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

Map<String, String> _cachedNamesEs = const {};
Future<Map<String, String>>? _namesEsFuture;

/// Carga y cachea el mapa nombre en inglés -> nombre en español del catálogo.
Future<Map<String, String>> loadExerciseNamesEs({AssetBundle? bundle}) {
  if (bundle != null) return _readNamesEs(bundle);
  return _namesEsFuture ??= _readNamesEs(rootBundle).then((m) {
    _cachedNamesEs = m;
    return m;
  });
}

Future<Map<String, String>> _readNamesEs(AssetBundle bundle) async {
  final items = await _readAsset(bundle);
  Map<String, dynamic> byId;
  try {
    byId = Map<String, dynamic>.from(
      jsonDecode(await bundle.loadString(catalogEsAsset)) as Map,
    );
  } catch (_) {
    return const {};
  }
  final out = <String, String>{};
  for (final e in items) {
    final id = e['id'] as String?;
    final en = e['name'] as String?;
    final es = id == null ? null : byId[id] as String?;
    if (en != null && es != null && es.trim().isNotEmpty) {
      out[en] = es.trim();
    }
  }
  return out;
}

/// Nombre visible del ejercicio según el idioma. Los ejercicios propios nunca
/// se traducen; si falta una traducción en español, cae al nombre en inglés.
String exerciseDisplayName(
  Exercise e, {
  String lang = 'es',
  Map<String, String>? namesEs,
}) {
  if (e.source != ExerciseSource.catalog || lang != 'es') return e.name;
  final map = namesEs ?? _cachedNamesEs;
  final translated = map[e.name];
  return (translated != null && translated.isNotEmpty) ? translated : e.name;
}

/// Traduce un nombre crudo del catálogo si está en español; si no está en el
/// mapa (p. ej. ejercicio propio o falta traducción), devuelve [rawName].
String exerciseNameFor(
  String rawName, {
  String lang = 'es',
  Map<String, String>? namesEs,
}) {
  if (lang != 'es') return rawName;
  final map = namesEs ?? _cachedNamesEs;
  final translated = map[rawName];
  return (translated != null && translated.isNotEmpty) ? translated : rawName;
}

bool _matches(Exercise e, String q, String lang, Map<String, String> namesEs) {
  final name = fold(e.name);
  final esName = e.source == ExerciseSource.catalog ? namesEs[e.name] : null;
  final muscles = [
    ...splitMuscles(e.primaryMuscles),
    ...splitMuscles(e.secondaryMuscles),
  ];
  final hay = fold(
    [
      e.name,
      ?esName,
      for (final m in muscles) muscleLabel(m, lang: lang),
      for (final g in e.groups) muscleGroupLabel(g, lang: lang),
      equipmentLabel(e, lang: lang),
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
/// mira nombre (en español e inglés), músculos, grupo y equipo (sin acentos ni mayúsculas).
List<Exercise> filterExercises(
  List<Exercise> all, {
  String query = '',
  ExerciseKind? kind,
  String? group,
  String lang = 'es',
  Map<String, String>? namesEs,
}) {
  final q = fold(query);
  final map = namesEs ?? _cachedNamesEs;
  return [
    for (final e in all)
      if ((kind == null || e.kind == kind) &&
          (group == null || e.groups.contains(group)) &&
          (q.isEmpty || _matches(e, q, lang, map)))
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
  if (bundle == null) await loadExerciseNamesEs();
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

Future<Map<String, String>>? _catalogIds;

/// Id del catálogo (p. ej. "3_4_Sit-Up") por nombre; la tabla no lo guarda.
/// Null para ejercicios propios. Los nombres del catálogo son únicos.
Future<String?> catalogIdFor(String name, {AssetBundle? bundle}) async {
  _catalogIds ??= _readAsset(bundle ?? rootBundle).then(
    (items) => {for (final e in items) e['name'] as String: e['id'] as String},
  );
  return (await _catalogIds!)[name];
}

/// Error del nombre al crear un ejercicio, o null si es válido.
String? validateExerciseName(
  String name,
  Iterable<String> existing, {
  String lang = 'es',
}) {
  final l10n = l10nFor(lang);
  final n = fold(name);
  if (n.isEmpty) return l10n.exerciseNameEmptyError;
  return existing.any((e) => fold(e) == n)
      ? l10n.exerciseNameDuplicateError
      : null;
}

/// Última sesión en que se registró [exerciseId], o null si nunca.
Future<({String cuando, String resumen})?> lastRecord(
  AppDatabase db,
  int exerciseId, {
  DateTime? now,
  String lang = 'es',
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
  final maxR = sets.map((s) => s.reps).reduce((a, b) => a > b ? a : b);
  final body = same
      ? '${sets.length} × ${sets.first.reps}'
            '${sets.first.weightKg == null ? '' : ' · ${formatWeight(sets.first.weightKg, unit)}'}'
      : lang == 'en'
      ? '${sets.length} sets · $maxR max reps'
      : '${sets.length} series · $maxR reps máx.';
  final days = daysBetween(last.$2, now ?? DateTime.now());
  final when = lang == 'en'
      ? (days <= 0
            ? 'today'
            : days == 1
            ? 'yesterday'
            : '$days days ago')
      : (days <= 0
            ? 'hoy'
            : days == 1
            ? 'ayer'
            : 'hace $days días');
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
