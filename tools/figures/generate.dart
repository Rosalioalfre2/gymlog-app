// Asigna cada ejercicio del catálogo a una figura (patrón + carga) y genera los SVG.
// Uso: dart run tools/figures/generate.dart [catalogo.json] [carpeta_salida]
// Salida: <carpeta>/<figura>.svg (animado), <figura>-0.svg / -1.svg (inicio / final), map.json y report.txt.
import 'dart:convert';
import 'dart:io';
import 'lib.dart';

Load loadOf(String equipment, String name) {
  final n = name.toLowerCase();
  if (n.contains('kettlebell')) return Load.kettlebell;
  return switch (equipment) {
    'barbell' || 'e-z curl bar' => Load.barbell,
    'dumbbell' => Load.dumbbell,
    'kettlebells' => Load.kettlebell,
    'cable' => Load.cable,
    'machine' => Load.machine,
    'bands' => Load.band,
    'medicine ball' || 'exercise ball' => Load.ball,
    _ => Load.none,
  };
}

/// (patrón, regla). La regla 'muscle:*' indica que se usó el respaldo por músculo.
(String, String) patternOf(String name, String muscle, String kind) {
  final n = name.toLowerCase();
  bool has(List<String> ks) => ks.any(n.contains);
  (String, String) r(String p, String why) => (p, why);

  // máquinas con figura propia
  if (kind == 'machine' || has(['machine', 'smith'])) {
    if (has(['ab crunch'])) return r('maq-abdominal', 'm-abs');
    if (has(['thigh abductor', 'thigh adductor'])) return r('maq-abductor', 'm-hips');
    if (has(['seated calf'])) return r('maq-gemelo-sentado', 'm-calf');
    if (has(['seated leg curl', 'standing leg curl'])) return r('maq-curl-sentado', 'm-curl');
    if (has(['hack squat'])) return r('maq-hack', 'm-hack');
    if (has(['machine bicep', 'preacher'])) return r('maq-biceps', 'm-biceps');
    if (has(['triceps extension', 'dip machine'])) return r('maq-triceps', 'm-triceps');
    if (has(['butterfly', 'chest press', 'machine bench', 'reverse machine fly']) && !has(['smith'])) return r('maq-pecho', 'm-chest');
    if (has(['leverage shoulder', 'machine shoulder'])) return r('maq-hombro', 'm-shoulder');
    if (has(['treadmill'])) return r('cinta', 'm-treadmill');
    if (has(['elliptical'])) return r('eliptica', 'm-elliptical');
    if (has(['rowing, stationary'])) return r('remo-ergometro', 'm-erg');
  }
  // cardio y actividades
  if (has(['swim'])) return r('natacion', 'swim');
  if (has(['jump rope', 'rope jump', 'skipping', 'double under'])) return r('cuerda', 'rope');
  if (has(['bike', 'cycling', 'cycle', 'recumbent', 'spinning'])) return r('bicicleta', 'bike');
  if (has(['rowing', 'ergometer'])) return r('remo-sentado', 'row-machine');
  if (has(['treadmill', 'jog', 'sprint', 'butt kick', 'high knee', 'skip', 'elliptical', 'run ', 'running', 'bound'])) return r('correr', 'run');
  if (has(['stair', 'step mill', 'farmer', 'carry', 'walk']) && !has(['lunge'])) return r('caminar', 'walk');
  if (has(['smr', 'foam', 'roller', 'massage'])) return r('rodillo', 'foam');
  if (has(['stretch', 'mobility', 'yoga', 'pose'])) return r('estiramiento', 'stretch');
  if (has(['mountain climber', 'inchworm', 'skating', 'carioca'])) return r('correr', 'run');
  // piernas
  if (has(['lunge', 'split squat', 'step-up', 'step up', 'stride', 'step-in'])) return r('zancada', 'lunge');
  if (has(['calf', 'heel raise', 'toe press', 'tibialis'])) return r('gemelo', 'calf');
  if (has(['leg press', 'hack squat', 'sled'])) return r('prensa', 'legpress');
  if (has(['leg extension'])) return r('extension-pierna', 'legext');
  if (has(['leg curl', 'hamstring curl'])) return r('curl-femoral', 'legcurl');
  if (has(['adductor', 'abductor', 'hip abduction', 'hip adduction', 'inner thigh', 'outer thigh', 'knee/hip raise', 'side leg', 'clam', 'fire hydrant', 'lying crossover', 'bent-knee hip'])) return r('extension-pierna', 'hips');
  if (has(['bridge', 'hip thrust', 'glute kickback', 'donkey', 'kickback', 'thrust', 'pull through'])) return r('puente', 'glutes');
  // espalda
  if (has(['pull-up', 'pullup', 'chin-up', 'chin up', 'chinup', 'muscle up', 'pull up', 'rope climb'])) return r('dominada', 'pullup');
  if (has(['pulldown', 'pull-down', 'pull down'])) return r('jalon', 'pulldown');
  if (has(['hyperextension', 'back extension', 'superman', 'reverse hyper'])) return r('hiperextension', 'backext');
  if (has(['deadlift', 'rack pull', 'good morning', 'swing', 'clean', 'snatch', 'romanian', 'stiff', 'hyperextension', 'atlas', 'log lift', 'stone', 'tire flip', 'jerk'])) {
    return has(['jerk']) ? r('militar', 'jerk') : r('bisagra', 'hinge');
  }
  if (has(['squat', 'jump', 'burpee', 'hop', 'leap', 'bounding', 'pistol', 'wall sit', 'sumo', 'thruster'])) return r('sentadilla', 'squat');
  // pecho / empuje
  if (has(['push-up', 'pushup', 'push up', 'push-ups', 'plank', 'dip', 'press-up'])) return r('flexiones', 'pushup');
  if (has(['pullover'])) return r('pullover', 'pullover');
  if (has(['bench press', 'chest press', 'floor press', 'fly', 'flye', 'crossover', 'pec deck', 'svend', 'iron cross', 'cable press', 'decline', 'incline press', 'squeeze press', 'bench']) || (has(['press']) && muscle == 'chest')) return r('banca', 'chest');
  // brazos
  if (has(['wrist', 'finger curl', 'hand squeeze', 'plate pinch', 'pronation', 'supination', 'reverse curl'])) return r('muneca', 'wrist');
  if (has(['pushdown', 'press down', 'push down', 'tricep kickback', 'triceps kickback'])) return r('triceps-polea', 'pushdown');
  if (has(['skull', 'french', 'overhead triceps', 'triceps extension', 'tricep extension', 'triceps press', 'tate'])) return r('triceps-sobre-cabeza', 'triceps-ext');
  if (has(['curl']) && muscle != 'abdominals') return r('curl', 'curl');
  // hombros
  if (has(['upright row'])) return r('remo-menton', 'upright');
  if (has(['shrug'])) return r('encogimiento', 'shrug');
  if (has(['face pull', 'reverse fly', 'rear', 'bent over', 'bent-over', 'row', 'shotgun', 't-bar'])) {
    return (kind == 'cable' || kind == 'machine' || has(['seated', 'iso', 'leverage'])) ? r('remo-sentado', 'row-seated') : r('remo-inclinado', 'row');
  }
  if (has(['raise', 'lateral', 'arm drill', 'scaption', 'halo'])) return r('elevacion', 'raise');
  if (has(['press', 'arnold', 'overhead', 'thruster', 'push press', 'handstand', 'turkish'])) return r('militar', 'press');
  // core
  if (has(['chop', 'woodchop', 'wood chop'])) return r('lena', 'chop');
  if (has(['leg raise', 'knee raise', 'leg pull', 'flutter', 'scissor', 'bicycle', 'v-up', 'jackknife', 'knee tuck', 'hanging', 'windshield'])) return r('elevacion-piernas', 'legraise');
  if (has(['crunch', 'sit-up', 'situp', 'sit up', 'twist', 'roll', 'ab ', 'curl-up', 'toe touch', 'bend', 'jack'])) return r('abdominal', 'crunch');
  // estiramientos y otros
  if (kind == 'bodyweight' && const {'hamstrings', 'glutes', 'quadriceps', 'adductors', 'abductors', 'lower back', 'lats'}.contains(muscle) && !has(['push', 'raise', 'jump'])) return ('estiramiento', 'muscle:stretch');
  // respaldo por músculo
  return switch (muscle) {
    'quadriceps' => r('sentadilla', 'muscle:quadriceps'),
    'hamstrings' || 'lower back' => r('bisagra', 'muscle:hinge'),
    'glutes' => r('puente', 'muscle:glutes'),
    'calves' => r('gemelo', 'muscle:calves'),
    'chest' => r('banca', 'muscle:chest'),
    'shoulders' => r('militar', 'muscle:shoulders'),
    'triceps' => r('triceps-sobre-cabeza', 'muscle:triceps'),
    'biceps' => r('curl', 'muscle:biceps'),
    'lats' => r('jalon', 'muscle:lats'),
    'middle back' => r('remo-inclinado', 'muscle:midback'),
    'traps' => r('encogimiento', 'muscle:traps'),
    'forearms' => r('muneca', 'muscle:forearms'),
    'abdominals' => r('abdominal', 'muscle:abs'),
    'neck' => r('cuello', 'muscle:neck'),
    'adductors' || 'abductors' => r('extension-pierna', 'muscle:hips'),
    _ => r('estiramiento', 'muscle:other'),
  };
}

// Patrones cuya carga no cambia el dibujo: se generan una sola vez.
const fixedLoad = {'maq-pecho', 'maq-hombro', 'maq-biceps', 'maq-triceps', 'maq-gemelo-sentado', 'maq-abdominal', 'maq-curl-sentado', 'maq-abductor', 'cinta', 'eliptica', 'remo-ergometro', 'maq-hack', 'prensa', 'jalon', 'extension-pierna', 'remo-sentado', 'flexiones', 'caminar', 'correr', 'bicicleta', 'natacion', 'cuerda', 'curl-femoral', 'elevacion-piernas', 'dominada', 'rodillo', 'estiramiento'};

void main(List<String> args) {
  final catalog = args.isNotEmpty ? args[0] : 'app/assets/catalog/exercises.json';
  final out = Directory(args.length > 1 ? args[1] : 'tools/figures/out')..createSync(recursive: true);
  final data = (jsonDecode(File(catalog).readAsStringSync()) as List).cast<Map<String, dynamic>>();
  final map = <String, String>{};
  final used = <String>{};
  final byRule = <String, int>{};
  var fallback = 0;
  final fallbackNames = <String>[];
  for (final e in data) {
    final muscle = (e['primary_muscles'] as List).first as String;
    final (p, why) = patternOf(e['name'] as String, muscle, e['kind'] as String);
    final load = fixedLoad.contains(p) ? Load.none : loadOf(e['equipment'] as String, e['name'] as String);
    final fig = fixedLoad.contains(p) ? p : '$p-${load.name}';
    map[e['id'] as String] = fig;
    used.add(fig);
    byRule[why.startsWith('muscle:') ? 'respaldo por músculo' : why] = (byRule[why.startsWith('muscle:') ? 'respaldo por músculo' : why] ?? 0) + 1;
    if (why.startsWith('muscle:')) {
      fallback++;
      fallbackNames.add('${e['name']}  [$muscle → $p]');
    }
  }
  for (final fig in used) {
    final p = fixedLoad.contains(fig) ? fig : fig.substring(0, fig.lastIndexOf('-'));
    final load = fixedLoad.contains(fig) ? Load.none : Load.values.byName(fig.substring(fig.lastIndexOf('-') + 1));
    final ex = patterns[p]!(load);
    File('${out.path}/$fig.svg').writeAsStringSync(svg(ex, label: false));
    File('${out.path}/$fig-0.svg').writeAsStringSync(svg(ex, still: 0, label: false));
    File('${out.path}/$fig-1.svg').writeAsStringSync(svg(ex, still: ex.loop ? 0.5 : 1, label: false));
  }
  File('${out.path}/map.json').writeAsStringSync(const JsonEncoder.withIndent(' ').convert(map));
  File('${out.path}/report.txt').writeAsStringSync(
      'Ejercicios: ${data.length}\nFiguras generadas: ${used.length}\nPor regla de nombre: ${data.length - fallback}\nPor respaldo de músculo: $fallback\n\n'
      '${(byRule.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).map((e) => '${e.value}\t${e.key}').join('\n')}\n\nRespaldo:\n${fallbackNames.join('\n')}\n');
  File('${out.path}/index.html').writeAsStringSync('<body style="background:#0b0d10;color:#ccc;font-family:sans-serif"><h3>${used.length} figuras</h3>'
      '${(used.toList()..sort()).map((f) => '<figure style="display:inline-block;margin:4px"><img width="200" src="$f.svg"><figcaption style="font-size:11px">$f</figcaption></figure>').join()}</body>');
  print('${data.length} ejercicios → ${used.length} figuras; respaldo por músculo: $fallback');
}
