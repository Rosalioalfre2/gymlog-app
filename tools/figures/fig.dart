// Definición de una figura: poses, equipo, cámara, músculos y ejercicios del catálogo que ilustra.
import 'dart:math' as math;
import 'dart:typed_data';
import 'sdf.dart';
import 'body.dart';

typedef Props = void Function(Scene s, Body b, double t);

class Fig {
  /// [names]: ejercicios del catálogo separados por `|`. [m]: `principal,principal;secundario,secundario`.
  /// [poses]: posiciones clave de inicio a fin. [cycle]: pose según la fase 0..1 (caminar, pedalear).
  /// [az]/[el]: cámara; 0 = perfil, 90 = de frente, negativo = desde atrás. [key]: momento de la miniatura.
  /// [from]: encuadra solo lo que está por encima de esa altura.
  Fig(this.id, String names, {this.az = 40, this.el = 10, required String m, List<Pose>? poses, this.cycle, this.props, this.key = 1, this.from = -1, this.margin = .06})
      : names = names.isEmpty ? const [] : names.split('|'),
        muscles = _parse(m),
        poses = poses ?? const [];
  final String id;
  final List<String> names;
  final double az, el, key, from, margin;
  final Muscles muscles;
  final List<Pose> poses;
  final Pose Function(double t)? cycle;
  final Props? props;

  bool get loop => cycle != null;

  static Muscles _parse(String m) {
    const known = {
      'quadriceps', 'hamstrings', 'glutes', 'calves', 'adductors', 'abductors', 'chest', 'chestU', 'chestL', 'shoulders', 'deltF', 'deltS', 'deltR', //
      'triceps', 'biceps', 'forearms', 'lats', 'middle back', 'traps', 'lower back', 'abdominals', 'obliques', 'neck', 'tibialis',
    };
    final parts = m.split(';');
    final out = <String, double>{
      if (parts.length > 1)
        for (final s in parts[1].split(',')) s.trim(): .45,
      for (final s in parts[0].split(',')) s.trim(): 1.0,
    }..remove('');
    for (final k in out.keys) {
      if (!known.contains(k)) throw ArgumentError('músculo desconocido: $k');
    }
    return out;
  }

  Pose poseAt(double t) {
    if (cycle != null) return cycle!(t);
    if (poses.length == 1) return poses.first;
    final q = t * (poses.length - 1), i = math.min(q.floor(), poses.length - 2);
    return Pose.lerp(poses[i], poses[i + 1], q - i);
  }

  (Scene, Body) sceneAt(double t) {
    final p = poseAt(t), b = solve(p), s = Scene();
    drawBody(s, p, b, muscles);
    props?.call(s, b, t);
    return (s, b);
  }

  /// Cuadros necesarios: según lo que se desplaza el cuerpo.
  late final int frames = () {
    if (loop) return 12;
    if (poses.length < 2) return 1;
    List<V> pts(double t) {
      final b = solve(poseAt(t));
      return [b.head.o, b.pelvis.o, b.chest.o, for (final l in [...b.arm.values, ...b.leg.values]) ...[l.b, l.c]];
    }

    var longest = 0.0;
    var prev = pts(0);
    final acc = List.filled(prev.length, 0.0);
    for (var i = 1; i <= 24; i++) {
      final q = pts(i / 24);
      for (var j = 0; j < q.length; j++) {
        acc[j] += (q[j] - prev[j]).len;
        longest = math.max(longest, acc[j]);
      }
      prev = q;
    }
    return (longest / .065).ceil().clamp(4, poses.length > 2 ? 14 : 10) + 1;
  }();

  /// Fase de cada cuadro.
  double phase(int i) => loop ? i / frames : (frames == 1 ? 1 : i / (frames - 1));

  late final Camera camera = () {
    final pts = <(V, double)>[];
    final n = loop ? 8 : (poses.length < 2 ? 1 : 5);
    for (var i = 0; i < n; i++) {
      pts.addAll(sceneAt(loop ? i / n : (n == 1 ? 1 : i / (n - 1))).$1.fitPts);
    }
    final kept = [for (final p in pts) if (p.$1.y >= from) p];
    return Camera(az, el, kept, margin: margin);
  }();

  Uint8List render(double t, int size, {int aa = 3}) => png(Renderer(sceneAt(t).$1, camera).render(size, aa: aa), size, size);
}
