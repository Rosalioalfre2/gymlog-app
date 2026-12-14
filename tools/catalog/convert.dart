// Convierte free-exercise-db (dist/exercises.json) al catálogo compacto de GymLog.
// Uso: dart run tools/catalog/convert.dart <entrada.json> [salida.json]
// Salida por defecto: tools/catalog/out/exercises.json
import 'dart:convert';
import 'dart:io';

/// equipment (origen) -> kind. Lo no listado cae en free_weight
/// (dumbbell, barbell, kettlebells, e-z curl bar, bands, medicine ball,
/// exercise ball, foam roll, other).
const kindByEquipment = {
  'machine': 'machine',
  'cable': 'cable',
  'body only': 'bodyweight',
};

/// músculo (origen) -> grupo visible. Se agrupa solo por músculos PRIMARIOS.
/// Decisiones: traps y lower back -> Espalda; neck -> Hombro; forearms -> Brazo;
/// glúteos, aductores, abductores y pantorrillas -> Pierna.
const groupByMuscle = {
  'biceps': 'Brazo',
  'triceps': 'Brazo',
  'forearms': 'Brazo',
  'quadriceps': 'Pierna',
  'hamstrings': 'Pierna',
  'calves': 'Pierna',
  'glutes': 'Pierna',
  'adductors': 'Pierna',
  'abductors': 'Pierna',
  'chest': 'Pecho',
  'lats': 'Espalda',
  'middle back': 'Espalda',
  'lower back': 'Espalda',
  'traps': 'Espalda',
  'shoulders': 'Hombro',
  'neck': 'Hombro',
  'abdominals': 'Core',
};

const groupOrder = ['Brazo', 'Pierna', 'Pecho', 'Espalda', 'Hombro', 'Core'];

void main(List<String> args) {
  if (args.isEmpty) {
    stderr.writeln('Uso: dart run tools/catalog/convert.dart <entrada.json> [salida.json]');
    exit(64);
  }
  final out = args.length > 1 ? args[1] : 'tools/catalog/out/exercises.json';
  final src = jsonDecode(File(args[0]).readAsStringSync()) as List;

  final result = <Map<String, Object?>>[];
  final unmapped = <String>[];
  final unknownMuscles = <String>{};

  for (final raw in src.cast<Map<String, dynamic>>()) {
    final equipment = (raw['equipment'] as String?) ?? 'other';
    final primary = List<String>.from(raw['primaryMuscles'] as List);
    final secondary = List<String>.from(raw['secondaryMuscles'] as List);
    for (final m in [...primary, ...secondary]) {
      if (!groupByMuscle.containsKey(m)) unknownMuscles.add(m);
    }
    final groups = {for (final m in primary) if (groupByMuscle[m] != null) groupByMuscle[m]!}
        .toList()
      ..sort((a, b) => groupOrder.indexOf(a).compareTo(groupOrder.indexOf(b)));
    if (groups.isEmpty) unmapped.add(raw['id'] as String);

    result.add({
      'id': raw['id'],
      'name': raw['name'],
      'kind': kindByEquipment[equipment] ?? 'free_weight',
      'equipment': equipment,
      'primary_muscles': primary,
      'secondary_muscles': secondary,
      'groups': groups,
      'instructions': raw['instructions'],
      'images': raw['images'],
    });
  }

  File(out)
    ..createSync(recursive: true)
    ..writeAsStringSync(jsonEncode(result));

  final kinds = <String, int>{};
  final groupCount = <String, int>{};
  for (final e in result) {
    kinds.update(e['kind'] as String, (v) => v + 1, ifAbsent: () => 1);
    for (final g in e['groups'] as List) {
      groupCount.update(g as String, (v) => v + 1, ifAbsent: () => 1);
    }
  }
  print('Ejercicios: ${result.length}');
  print('Por kind: $kinds');
  print('Por grupo: $groupCount');
  print('Con imágenes: ${result.where((e) => (e['images'] as List).isNotEmpty).length}');
  print('Sin instrucciones: ${result.where((e) => (e['instructions'] as List).isEmpty).length}');
  print('Músculos sin mapear: $unknownMuscles');
  print('Ejercicios sin grupo: ${unmapped.length} $unmapped');
  print('Salida: $out (${File(out).lengthSync()} bytes)');
  if (unmapped.isNotEmpty || unknownMuscles.isNotEmpty) exit(1);
}
