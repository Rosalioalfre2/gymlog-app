// Vista previa rápida: dart run tools/figures/preview.dart <salida.png> [id | prefijo* | desde..hasta ...]
import 'dart:io';
import 'dart:isolate';
import 'fig.dart';
import 'figs.dart';

/// Resuelve los ids pedidos; `a..b` toma el tramo de la biblioteca entre ambos.
List<Fig> _pick(List<String> a) {
  if (a.length < 2) return figs;
  final ids = [for (final f in figs) f.id];
  final out = <String>{};
  for (final p in a.skip(1)) {
    if (p.contains('..')) {
      final [x, y] = p.split('..');
      out.addAll(ids.sublist(x.isEmpty ? 0 : ids.indexOf(x), y.isEmpty ? null : ids.indexOf(y) + 1));
    } else {
      out.addAll(ids.where((i) => p.endsWith('*') ? i.startsWith(p.substring(0, p.length - 1)) : i == p));
    }
  }
  return [for (final f in figs) if (out.contains(f.id)) f];
}

Future<void> main(List<String> a) async {
  final env = Platform.environment, px = int.parse(env['PX'] ?? '220'), cols = env['COLS'] ?? '9';
  final dir = Directory.systemTemp.createTempSync('figs');
  final jobs = [for (final f in _pick(a)) for (final t in f.loop ? const [.0, .33, .67] : const [0.0, .5, 1.0]) (f.id, t)];
  var next = 0;
  Future<void> worker() async {
    while (next < jobs.length) {
      final (id, t) = jobs[next++];
      final path = '${dir.path}/$id@$t.png';
      final miss = await Isolate.run(() {
        final f = figs.firstWhere((f) => f.id == id);
        File(path).writeAsBytesSync(f.render(t, px, aa: 2));
        return f.sceneAt(t).$2.miss;
      });
      if (miss > .02) stderr.writeln('$id t=$t: mano a ${(miss * 100).toStringAsFixed(1)} cm del destino');
    }
  }

  await Future.wait([for (var i = 0; i < Platform.numberOfProcessors; i++) worker()]);
  final r = Process.runSync('magick', [
    'montage', '-background', '#0B0D10', '-fill', '#C6F432', '-font', 'DejaVu-Sans', '-pointsize', '12', '-tile', '${cols}x', '-geometry', '+2+2', //
    for (final (id, t) in jobs) ...['-label', t == .5 || t == .33 ? id : ' ', '${dir.path}/$id@$t.png'],
    a[0],
  ]);
  if (r.exitCode != 0) stderr.write(r.stderr);
  dir.deleteSync(recursive: true);
}
