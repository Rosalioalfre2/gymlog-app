// Genera las figuras de ejercicios de la app: una animación WebP y una miniatura por figura, más el mapa
// `idEjercicio -> figura`.
//
//   dart run tools/figures/generate.dart            genera todo
//   dart run tools/figures/generate.dart --check    solo comprueba que cada ejercicio tenga una figura
//   dart run tools/figures/generate.dart id ...     regenera algunas figuras
//
// Requiere `ffmpeg` con libwebp. No usa imágenes externas: todo se dibuja con el motor de sdf.dart.
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'fig.dart';
import 'figs.dart';

const size = 440, thumb = 204, frameMs = 90;

/// Relaciona cada ejercicio del catálogo con su figura. Falla si falta alguno, se repite o no existe.
Map<String, String> buildMap(List<dynamic> catalog) {
  final byName = {for (final e in catalog) e['name'] as String: e['id'] as String};
  final out = <String, String>{}, errors = <String>[], ids = <String>{};
  for (final f in figs) {
    if (!ids.add(f.id)) errors.add('figura repetida: ${f.id}');
    for (final n in f.names) {
      final id = byName[n];
      if (id == null) {
        errors.add('no está en el catálogo: "$n" (${f.id})');
      } else if (out.containsKey(id)) {
        errors.add('dos figuras para "$n": ${out[id]} y ${f.id}');
      } else {
        out[id] = f.id;
      }
    }
  }
  final missing = [for (final e in catalog) if (!out.containsKey(e['id'])) e];
  final groups = <String, List<String>>{};
  for (final e in missing) {
    (groups[(e['primary_muscles'] as List).firstOrNull ?? '-'] ??= []).add(e['name'] as String);
  }
  groups.forEach((k, v) => errors.add('sin figura, $k (${v.length}): ${v.join('|')}'));
  if (errors.isNotEmpty) {
    stderr.writeln(errors.join('\n'));
    stderr.writeln('${missing.length} de ${catalog.length} ejercicios sin figura');
    exit(1);
  }
  return out;
}

Future<void> _ffmpeg(List<String> args) async {
  final r = await Process.run('ffmpeg', ['-v', 'error', '-y', ...args]);
  if (r.exitCode != 0) throw StateError('ffmpeg: ${r.stderr}');
}

/// Dibuja [f] y escribe `id.webp` e `id-thumb.webp`.
Future<void> build(Fig f, Directory tmp, String out) async {
  final dir = Directory('${tmp.path}/${f.id}')..createSync();
  final id = f.id, p = dir.path;
  Future<void> frame(String name, double t) => Isolate.run(() => File('$p/$name.png').writeAsBytesSync(figs.firstWhere((f) => f.id == id).render(t, size)));
  await Future.wait([
    for (var i = 0; i < f.frames; i++) frame('f${'$i'.padLeft(2, '0')}', f.phase(i)),
    frame('key', f.key),
  ]);
  // loop 0 = cíclica (se repite hacia adelante); loop 1 = ida y vuelta, la app la recorre en ambos sentidos
  await _ffmpeg(['-framerate', '1000/$frameMs', '-i', '$p/f%02d.png', '-c:v', 'libwebp_anim', '-quality', '60', '-compression_level', '6', '-loop', f.loop ? '0' : '1', '$out/$id.webp']);
  await _ffmpeg(['-i', '$p/key.png', '-vf', 'scale=$thumb:-1:flags=lanczos', '-c:v', 'libwebp', '-quality', '80', '-compression_level', '6', '$out/$id-thumb.webp']);
  dir.deleteSync(recursive: true);
}

Future<void> main(List<String> args) async {
  final root = Platform.script.resolve('../../').toFilePath();
  final catalog = jsonDecode(File('${root}app/assets/catalog/exercises.json').readAsStringSync()) as List;
  final map = buildMap(catalog);
  if (args.contains('--check')) return print('${map.length} ejercicios, ${figs.length} figuras');
  final out = '${root}app/assets/figures';
  final only = args.toSet();
  final todo = [for (final f in figs) if (only.isEmpty || only.contains(f.id)) f];
  if (only.isEmpty) {
    for (final f in Directory(out).listSync()) {
      f.deleteSync();
    }
  }
  final tmp = Directory.systemTemp.createTempSync('figs');
  var next = 0;
  Future<void> worker() async {
    while (next < todo.length) {
      final i = next++;
      await build(todo[i], tmp, out);
      stdout.write('\r${i + 1}/${todo.length} ${todo[i].id.padRight(40)}');
    }
  }

  // cada figura ya reparte sus cuadros entre núcleos
  await Future.wait([for (var i = 0; i < 2; i++) worker()]);
  tmp.deleteSync();
  File('$out/map.json').writeAsStringSync('${const JsonEncoder.withIndent(' ').convert(Map.fromEntries(map.entries.toList()..sort((a, b) => a.key.compareTo(b.key))))}\n');
  print('\n${figs.length} figuras');
}
