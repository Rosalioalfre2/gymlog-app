// Maniquí: esqueleto articulado (cinemática directa e inversa) y músculos como primitivas suaves.
// Ejes del mundo en metros: +x = hacia donde mira la figura, +y = arriba, +z = su lado derecho.
import 'dart:math' as math;
import 'sdf.dart';

const thighL = .44, shankL = .43, ankleH = .078, upperL = .29, foreL = .255;
const hipW = .095, shW = .180, gripD = .070, gripN = .028;

double _rad(double d) => d * math.pi / 180;
double mix(double a, double b, double t) => a + (b - a) * t;

/// Dirección de un hueso: [elev] 0° = en línea con el tronco hacia abajo, 90° = horizontal, 180° = arriba;
/// [plane] 0° = al frente, 90° = al costado, 180° = atrás, negativo = cruzando el cuerpo.
/// Devuelve (hueso, frente) tras girar [rot] grados hacia afuera sobre su eje.
(V, V) _swing(double elev, double plane, double rot) {
  final e = _rad(elev), p = _rad(plane);
  final b = V(math.sin(e) * math.cos(p), -math.cos(e), math.sin(e) * math.sin(p));
  final axis = V(-math.sin(p), 0, math.cos(p));
  final f = const V(1, 0, 0).rot(axis, elev);
  return (b, f.rot(b, rot));
}

enum Hand { fist, flat, open }

class Arm {
  /// Por ángulos: elevación, plano, flexión de codo; [rot] rotación externa; [sup] -90 prono, 0 neutro, 90 supino.
  /// Con [world] los ángulos son respecto a la vertical y no al tronco.
  const Arm(this.elev, this.plane, this.elbow, {this.rot = 0, this.sup = 0, this.wrist = 0, this.hand = Hand.fist, this.thumb, this.world = false})
      : raw = null, to = null, chest = false, pole = const V(0, 0, 0), fingers = null, palm = const V(0, -1, 0);

  /// Por destino de la mano, en el mundo (o relativo al pecho si [chest]). [pole]: hacia dónde apunta el codo.
  const Arm.to(V this.to, {this.chest = false, this.pole = const V(-.4, -1, .45), this.thumb, this.sup = -90, this.wrist = 0, this.hand = Hand.fist, this.fingers, this.palm = const V(0, -1, 0)})
      : raw = null, elev = 0, plane = 0, elbow = 0, rot = 0, world = false;

  /// Direcciones ya resueltas en el marco del pecho: brazo, antebrazo, bisagra, eje, dedos y palma.
  const Arm.raw(List<V> this.raw, this.hand)
      : elev = 0, plane = 0, elbow = 0, rot = 0, sup = 0, wrist = 0, world = false, to = null, chest = false, pole = const V(0, 0, 0), thumb = null, fingers = null, palm = const V(0, -1, 0);
  final List<V>? raw;
  final double elev, plane, elbow, rot, sup, wrist;
  final bool world;
  final V? to, thumb, fingers;
  final V pole, palm;
  final bool chest;
  final Hand hand;

  static Arm lerp(Arm a, Arm b, double t) {
    V? lv(V? p, V? q) => p == null || q == null ? (t < .5 ? p : q) : V.lerp(p, q, t);
    if (a.to != null) {
      return Arm.to(V.lerp(a.to!, b.to!, t), chest: a.chest, pole: V.lerp(a.pole, b.pole, t), thumb: lv(a.thumb, b.thumb), sup: mix(a.sup, b.sup, t), wrist: mix(a.wrist, b.wrist, t), hand: t < .5 ? a.hand : b.hand, fingers: lv(a.fingers, b.fingers), palm: V.lerp(a.palm, b.palm, t));
    }
    return Arm(mix(a.elev, b.elev, t), mix(a.plane, b.plane, t), mix(a.elbow, b.elbow, t), rot: mix(a.rot, b.rot, t), sup: mix(a.sup, b.sup, t), wrist: mix(a.wrist, b.wrist, t), hand: t < .5 ? a.hand : b.hand, thumb: lv(a.thumb, b.thumb), world: a.world);
  }
}

class Leg {
  /// Por ángulos respecto a la pelvis. [ankle]: ángulo entre canilla y pie (90 = en escuadra).
  const Leg(this.elev, this.plane, this.knee, {this.rot = 0, this.ankle = 108})
      : raw = null, foot = null, out = 0, heel = 0, pole = null, tip = 0;

  /// Pie apoyado en [foot] (punto de la suela bajo el tobillo). [out] punta hacia afuera, [heel] talón levantado
  /// sobre la punta (negativo = talón caído), [tip] inclinación de la superficie de apoyo.
  const Leg.foot(V this.foot, {this.out = 12, this.heel = 0, this.tip = 0, this.pole})
      : raw = null, elev = 0, plane = 0, knee = 0, rot = 0, ankle = 90;

  /// Direcciones ya resueltas en el marco de la pelvis: muslo, canilla, bisagra, punta y suela.
  const Leg.raw(List<V> this.raw)
      : elev = 0, plane = 0, knee = 0, rot = 0, ankle = 90, foot = null, out = 0, heel = 0, pole = null, tip = 0;
  final List<V>? raw;
  final double elev, plane, knee, rot, ankle, out, heel, tip;
  final V? foot, pole;

  static Leg lerp(Leg a, Leg b, double t) {
    if (a.foot != null) {
      return Leg.foot(V.lerp(a.foot!, b.foot!, t), out: mix(a.out, b.out, t), heel: mix(a.heel, b.heel, t), tip: mix(a.tip, b.tip, t), pole: a.pole == null || b.pole == null ? (t < .5 ? a.pole : b.pole) : V.lerp(a.pole!, b.pole!, t));
    }
    return Leg(mix(a.elev, b.elev, t), mix(a.plane, b.plane, t), mix(a.knee, b.knee, t), rot: mix(a.rot, b.rot, t), ankle: mix(a.ankle, b.ankle, t));
  }
}

const standLeg = Leg.foot(V(0, 0, .12));
const hangArm = Arm(6, 60, 12, hand: Hand.open);

class Pose {
  const Pose({this.hip = const V(0, .945, 0), this.lean = 0, this.spin = 0, this.tilt = 0, this.bend = 0, this.side = 0, this.twist = 0, this.nod = 0, this.turn = 0, this.cock = 0, this.shrug = 0, this.reach = 0, this.arm = hangArm, this.armL, this.leg = standLeg, this.legL});

  /// Centro de la cadera. [lean] tronco: 0 de pie, 90 boca abajo, -90 boca arriba. [spin] giro sobre su eje.
  /// [bend] flexión de columna, [side] flexión lateral a la derecha, [twist] rotación a la derecha,
  /// [nod]/[turn]/[cock] cabeza (flexión, giro e inclinación a la derecha), [shrug] hombros arriba (m), [reach] hombros al frente (m).
  final V hip;
  final double lean, spin, tilt, bend, side, twist, nod, turn, cock, shrug, reach;
  final Arm arm;
  final Arm? armL;
  final Leg leg;
  final Leg? legL;

  Pose copy({V? hip, double? lean, double? spin, double? tilt, double? bend, double? side, double? twist, double? nod, double? turn, double? cock, double? shrug, double? reach, Arm? arm, Arm? armL, Leg? leg, Leg? legL}) => Pose(
      hip: hip ?? this.hip, lean: lean ?? this.lean, spin: spin ?? this.spin, tilt: tilt ?? this.tilt, bend: bend ?? this.bend, side: side ?? this.side, twist: twist ?? this.twist, nod: nod ?? this.nod, turn: turn ?? this.turn, cock: cock ?? this.cock, shrug: shrug ?? this.shrug, reach: reach ?? this.reach, //
      arm: arm ?? this.arm, armL: armL ?? this.armL, leg: leg ?? this.leg, legL: legL ?? this.legL);

  static Pose lerp(Pose a, Pose b, double t) {
    double m(double Function(Pose) f) => mix(f(a), f(b), t);
    return Pose(
      hip: V.lerp(a.hip, b.hip, t), lean: m((p) => p.lean), spin: m((p) => p.spin), tilt: m((p) => p.tilt), bend: m((p) => p.bend), side: m((p) => p.side), twist: m((p) => p.twist), nod: m((p) => p.nod), turn: m((p) => p.turn), cock: m((p) => p.cock), shrug: m((p) => p.shrug), reach: m((p) => p.reach), //
      arm: _mixArm(a, b, 1, t), armL: a.armL == null && b.armL == null && !_armMixed(a.arm, b.arm) ? null : _mixArm(a, b, -1, t), //
      leg: _mixLeg(a, b, 1, t), legL: a.legL == null && b.legL == null && !_legMixed(a.leg, b.leg) ? null : _mixLeg(a, b, -1, t),
    );
  }

  static bool _armMixed(Arm a, Arm b) => (a.to == null) != (b.to == null) || a.chest != b.chest || a.world != b.world;
  static bool _legMixed(Leg a, Leg b) => (a.foot == null) != (b.foot == null);

  static Arm _mixArm(Pose a, Pose b, int s, double t) {
    final p = s == 1 ? a.arm : a.armL ?? a.arm, q = s == 1 ? b.arm : b.armL ?? b.arm;
    if (!_armMixed(p, q)) return Arm.lerp(p, q, t);
    List<V> raw(Pose k) {
      final d = solve(k), l = d.arm[s]!, g = d.grip[s]!, f = d.chest;
      return [for (final v in [(l.b - l.a).unit, (l.c - l.b).unit, l.n, g.axis, g.dir, g.palm]) V(v.dot(f.x), v.dot(f.y), v.dot(f.z))];
    }

    final x = raw(a), y = raw(b);
    return Arm.raw([for (var i = 0; i < 6; i++) _slerp(x[i], y[i], t)], t < .5 ? p.hand : q.hand);
  }

  static Leg _mixLeg(Pose a, Pose b, int s, double t) {
    final p = s == 1 ? a.leg : a.legL ?? a.leg, q = s == 1 ? b.leg : b.legL ?? b.leg;
    if (!_legMixed(p, q)) return Leg.lerp(p, q, t);
    List<V> raw(Pose k) {
      final d = solve(k), l = d.leg[s]!, g = d.sole[s]!, f = d.pelvis;
      return [for (final v in [(l.b - l.a).unit, (l.c - l.b).unit, l.n, g.x, g.y]) V(v.dot(f.x), v.dot(f.y), v.dot(f.z))];
    }

    final x = raw(a), y = raw(b);
    return Leg.raw([for (var i = 0; i < 5; i++) _slerp(x[i], y[i], t)]);
  }

  static V _slerp(V a, V b, double t) {
    final c = a.dot(b).clamp(-1.0, 1.0), w = math.acos(c);
    if (w < 1e-3 || w > 3.13) return V.lerp(a, b, t).unit;
    return (a * math.sin((1 - t) * w) + b * math.sin(t * w)) * (1 / math.sin(w));
  }
}

/// Mano resuelta: centro de agarre, eje de la barra (hacia el pulgar), dedos y palma.
class Grip {
  Grip(this.c, this.axis, this.dir, this.palm, this.wrist);
  final V c, axis, dir, palm, wrist;
}

class Limb {
  late V a, b, c; // hombro/codo/muñeca o cadera/rodilla/tobillo
  late V n; // eje de la bisagra
}

class Body {
  late F pelvis, waist, chest, head;
  final arm = {1: Limb(), -1: Limb()}, leg = {1: Limb(), -1: Limb()};
  final grip = <int, Grip>{};
  final sole = <int, F>{}; // marco del pie en el tobillo
  final toeFlat = <int, V>{}; // punta apoyada cuando el talón sube
  double miss = 0; // mayor error de alcance de manos (m)
  V get mid => V.lerp(grip[1]!.c, grip[-1]!.c, .5);
  V get barAxis => (grip[1]!.c - grip[-1]!.c).unit;
}

/// Dos huesos entre [a] y [t]: devuelve (articulación, extremo, eje bisagra).
(V, V, V) _ik(V a, V t, double l1, double l2, V pole) {
  var d = t - a;
  var dist = d.len;
  final u = d.unit;
  dist = dist.clamp((l1 - l2).abs() + .02, l1 + l2 - .0015);
  final x = (l1 * l1 - l2 * l2 + dist * dist) / (2 * dist);
  final h = math.sqrt(math.max(0, l1 * l1 - x * x));
  final q = pole.perp(u, const V(.3, -1, .2));
  return (a + u * x + q * h, a + u * dist, u.cross(q));
}

typedef Muscles = Map<String, double>;

Body solve(Pose p) {
  final b = Body();
  var hipO = p.hip;
  F pelvisAt(V o) => F(o, const V(1, 0, 0), up, const V(0, 0, 1)).rot(up, -p.spin).rot(const V(0, 0, 1), -p.lean).rot(const V(1, 0, 0), p.tilt);
  // baja la cadera si algún pie apoyado no alcanza
  final pel0 = pelvisAt(hipO);
  V dirOut(double out, int s) {
    final f = V(pel0.x.x, 0, pel0.x.z);
    final base = f.len > .3 ? f.unit : (pel0.y.y > 0 ? const V(1, 0, 0) : const V(1, 0, 0));
    return base.rot(up, -out * s);
  }

  (V, V, V, V) footOf(Leg l, int s) {
    // tobillo, punta, normal del talón, punta plana
    final flat = dirOut(l.out, s);
    final side = flat.cross(up);
    final t = V(l.foot!.x, l.foot!.y, l.foot!.z * s);
    if (l.heel != 0) {
      final ball = t + flat * .125;
      final d = flat.rot(side, -l.heel), n = up.rot(side, -l.heel);
      return (ball - d * .125 + n * ankleH, d, n, flat);
    }
    if (l.tip != 0) {
      final d = flat.rot(side, l.tip), n = up.rot(side, l.tip);
      return (t + n * ankleH, d, n, d);
    }
    return (t + up * ankleH, flat, up, flat);
  }

  Leg legOf(int s) => s == 1 ? p.leg : p.legL ?? p.leg;
  Arm armOf(int s) => s == 1 ? p.arm : p.armL ?? p.arm;
  for (var i = 0; i < 6; i++) {
    for (final s in const [1, -1]) {
      final l = legOf(s);
      if (l.foot == null) continue;
      final j = pelvisAt(hipO).p(0, 0, hipW * s);
      final a = footOf(l, s).$1;
      final over = (a - j).len - (thighL + shankL - .003);
      if (over > 0) hipO = hipO + (a - j).unit * (over * 1.02);
    }
  }
  final pel = b.pelvis = pelvisAt(hipO);
  F flex(F f, V o) => f.at(o).rot(f.z, -p.bend / 2).rot(f.x, p.side / 2).rot(f.y, -p.twist / 2);
  final wa = b.waist = flex(pel, pel.p(-.005, .11, 0));
  final ch = b.chest = flex(wa, wa.p(0, .12, 0));
  final nk = ch.p(-.012, .285, 0);
  final hd = ch.rot(ch.z, -p.nod * .5).rot(ch.x, p.cock * .5);
  b.head = hd.at(nk + hd.y * .088 + hd.x * .012).rot(ch.z, -p.nod * .5).rot(ch.x, p.cock * .5).rot(ch.y, -p.turn);

  for (final s in const [1, -1]) {
    // piernas
    final l = legOf(s), lm = b.leg[s]!;
    lm.a = pel.p(0, 0, hipW * s);
    if (l.raw != null) {
      final r = [for (final v in l.raw!) pel.d(v.x, v.y, v.z)];
      lm.b = lm.a + r[0] * thighL;
      lm.c = lm.b + r[1] * shankL;
      lm.n = r[2].perp(r[0]);
      b.sole[s] = F(lm.c, r[3], r[4].perp(r[3]), r[3].cross(r[4].perp(r[3])));
    } else if (l.foot == null) {
      final (t0, f0) = _swing(l.elev, l.plane, l.rot);
      V w(V v) => pel.x * v.x + pel.y * v.y + pel.z * (v.z * s);
      final t = w(t0), kf = w(f0);
      lm.b = lm.a + t * thighL;
      final c = t * math.cos(_rad(l.knee)) - kf * math.sin(_rad(l.knee));
      lm.c = lm.b + c * shankL;
      lm.n = t.cross(kf).unit;
      final sf = lm.n.cross(c);
      final d = c * -math.cos(_rad(l.ankle)) + sf * math.sin(_rad(l.ankle));
      b.sole[s] = F(lm.c, d, d.cross(lm.n) * -1, lm.n);
    } else {
      final (a, d, n, flat) = footOf(l, s);
      final o = dirOut(l.out, s);
      final pole = l.pole != null ? V(l.pole!.x, l.pole!.y, l.pole!.z * s) : pel.x * .9 + o * .8 + up * (pel.x.y.abs() > .7 ? 1.2 : 0);
      final (k, e, h) = _ik(lm.a, a, thighL, shankL, pole);
      lm.b = k;
      lm.c = e;
      lm.n = h;
      b.sole[s] = F(e, d, n, d.cross(n));
      b.toeFlat[s] = flat;
    }
    // brazos
    final a = armOf(s), am = b.arm[s]!;
    V cw(V v) => ch.x * v.x + ch.y * v.y + ch.z * (v.z * s);
    V ww(V v) => V(v.x, v.y, v.z * s);
    var sh = ch.p(-.012 + p.reach, .245 + p.shrug, (shW - p.reach * .25) * s);
    void place(V dir) {
      final e = (dir.dot(ch.y) + .15).clamp(0.0, 1.0);
      final f = dir.dot(ch.x).clamp(0.0, 1.0);
      sh = ch.p(-.012 + p.reach + .030 * f * (1 - e), .245 + p.shrug + .050 * e, (shW - p.reach * .25 - .030 * e - .010 * f) * s);
    }

    if (a.raw != null) {
      final r = [for (final v in a.raw!) ch.d(v.x, v.y, v.z)];
      place(r[0]);
      am.a = sh;
      am.b = sh + r[0] * upperL;
      am.c = am.b + r[1] * foreL;
      am.n = r[2].perp(r[0]);
      final d = r[4], ax = r[3].perp(d), n = s == 1 ? ax.cross(d) : d.cross(ax);
      b.grip[s] = Grip(am.c + d * gripD + n * gripN, ax, d, n, am.c);
    } else if (a.to == null) {
      final (u0, f0) = _swing(a.elev, a.plane, a.rot);
      final hx = const V(1, 0, 0).rot(up, -p.spin), hz = hx.cross(up);
      V hw(V v) => hx * v.x + up * v.y + hz * (v.z * s);
      final u = a.world ? hw(u0) : cw(u0), bf = a.world ? hw(f0) : cw(f0);
      place(u);
      am.a = sh;
      am.b = sh + u * upperL;
      final f = u * math.cos(_rad(a.elbow)) + bf * math.sin(_rad(a.elbow));
      am.c = am.b + f * foreL;
      am.n = bf.cross(u).unit;
      _hand(b, a, s, f, ww);
    } else {
      final tgt = a.chest ? ch.p(a.to!.x, a.to!.y + .245, a.to!.z * s) : ww(a.to!);
      final pole = a.chest ? cw(a.pole) : ww(a.pole);
      place((tgt - sh).unit);
      if (a.hand == Hand.flat) {
        final d = ww(a.fingers ?? const V(1, 0, 0)).unit, n = ww(a.palm).unit;
        final wr = tgt - d * .050 - n * .034;
        place((wr - sh).unit);
        final (e, w, h) = _ik(sh, wr, upperL, foreL, pole);
        am.a = sh;
        am.b = e;
        am.c = w;
        am.n = h;
        b.miss = math.max(b.miss, (w - wr).len);
        final dd = d.perp(n);
        b.grip[s] = Grip(tgt, s == 1 ? dd.cross(n) : n.cross(dd), dd, n, w);
      } else {
        // la palma desplaza el agarre: se itera hasta que el centro del puño cae en el destino
        var wr = tgt - (tgt - sh).unit * gripD;
        for (var i = 0; i < 5; i++) {
          final (e, w, h) = _ik(sh, wr, upperL, foreL, pole);
          am.a = sh;
          am.b = e;
          am.c = w;
          am.n = h;
          _hand(b, a, s, (w - e).unit, ww);
          wr = wr + (tgt - b.grip[s]!.c);
        }
        b.miss = math.max(b.miss, (tgt - b.grip[s]!.c).len);
      }
    }
  }
  return b;
}

void _hand(Body b, Arm a, int s, V f, V Function(V) ww) {
  final am = b.arm[s]!;
  final u = (am.b - am.a).unit;
  final al = am.n * -1.0 * s.toDouble(); // lateral del brazo
  // en el plano del codo, perpendicular al antebrazo
  final fb = f.cross(am.n).unit;
  var ax = a.thumb != null ? ww(a.thumb!).perp(f, u) : fb * math.cos(_rad(a.sup)) + al * math.sin(_rad(a.sup));
  ax = ax.perp(f, u);
  var n = s == 1 ? ax.cross(f) : f.cross(ax);
  final d = f * math.cos(_rad(a.wrist)) + n * math.sin(_rad(a.wrist));
  n = s == 1 ? ax.cross(d) : d.cross(ax);
  b.grip[s] = Grip(am.c + d * gripD + n * gripN, ax, d, n, am.c);
}

/// Agrega el cuerpo a la escena. [m]: músculo -> intensidad de resaltado (1 principal, ~.45 secundario).
void drawBody(Scene sc, Pose p, Body b, Muscles m) {
  double h(String a, [String? b]) => math.max(m[a] ?? 0, b == null ? 0 : m[b] ?? 0);
  final pe = b.pelvis, wa = b.waist, ch = b.chest;
  int trunkPaint(V q, int mt) => mt == Mats.skin && (q - pe.o).dot(pe.y) < .075 + .012 * (q - pe.o).dot(pe.x) / .1 ? Mats.shorts : mt;

  // ----- tronco -----
  sc.begin(body: true, paint: trunkPaint);
  sc.ell(ch.at(ch.p(-.004, .115, 0)), .100, .180, .148);
  sc.cone(ch.p(-.030, .222, -.105), ch.p(-.030, .222, .105), .062, .062, k: .05);
  sc.ell(wa.at(wa.p(.002, .035, 0)), .088, .150, .122, k: .05);
  sc.ell(pe.at(pe.p(.004, .045, 0)), .098, .105, .146, k: .05);
  sc.ell(pe.at(pe.p(.020, -.040, 0)), .070, .070, .085, k: .05);
  for (final s in const [1, -1]) {
    final am = b.arm[s]!, lg = b.leg[s]!;
    final z = s.toDouble();
    final u = (am.b - am.a).unit;
    final sh = am.a;
    final t = (lg.b - lg.a).unit, kf = lg.n.cross(t).unit, ol = lg.n * z;
    // pectoral: fascículo superior e inferior hacia el brazo
    final ins = sh + u * .062 + ch.x * .014;
    sc.muscle(ch.p(.074, .222, .030 * z), ins + ch.y * .012, ch.y, .046, .030, k: .018, h: h('chest', 'chestU'), over: 1.02);
    sc.muscle(ch.p(.090, .142, .016 * z), ins, ch.y, .058, .034, k: .016, h: h('chest', 'chestL'), over: 1.04);
    // recto abdominal
    final abH = h('abdominals');
    sc.ell(ch.at(ch.p(.080, .050, .034 * z)), .022, .036, .036, k: .014, h: abH, ln: 1);
    sc.ell(wa.at(wa.p(.077, .100, .034 * z)), .022, .036, .036, k: .014, h: abH, ln: 1);
    sc.ell(wa.at(wa.p(.077, .038, .033 * z)), .022, .036, .035, k: .014, h: abH, ln: 1);
    sc.ell(pe.at(pe.p(.074, .076, .030 * z)), .022, .066, .033, k: .014, h: abH, ln: 1);
    // oblicuos y serrato
    sc.muscle(pe.p(.016, .085, .106 * z), ch.p(.030, .050, .112 * z), ch.x, .070, .030, k: .035, h: h('obliques', 'abdominals') * (m.containsKey('obliques') ? 1 : .75), over: 1.25);
    for (var i = 0; i < 3; i++) {
      sc.muscle(ch.p(.062, .090 - .034 * i, .104 * z), ch.p(.010, .116 - .034 * i, .134 * z), ch.y, .016, .015, k: .016, ln: .3);
    }
    // dorsal ancho: de la zona lumbar al húmero
    final li = sh + u * .070 - ch.x * .012 - ch.z * (.020 * z);
    sc.muscle(ch.p(-.070, -.020, .050 * z), li, ch.y, .062, .030, k: .018, h: h('lats'), over: 1.10);
    sc.muscle(ch.p(-.022, .000, .108 * z), li, ch.x, .050, .030, k: .018, h: h('lats'), over: 1.08);
    // espalda media: romboides / infraespinoso
    sc.muscle(ch.p(-.092, .110, .050 * z), sh - ch.x * .034 - ch.y * .012 - ch.z * (.018 * z), ch.y, .054, .026, k: .016, h: h('middle back'), over: 1.02);
    sc.muscle(ch.p(-.092, .040, .022 * z), ch.p(-.088, .215, .052 * z), ch.z, .040, .020, k: .022, h: math.max(h('middle back'), h('traps') * .8), over: 1.1);
    // trapecio superior
    sc.muscle(ch.p(-.034, .352, .024 * z), sh + ch.y * .030 - ch.x * .012 - ch.z * (.030 * z), ch.x, .040, .028, k: .022, h: h('traps'), over: 1.06);
    sc.muscle(ch.p(-.070, .300, .018 * z), sh - ch.x * .036 + ch.y * .016 - ch.z * (.030 * z), ch.y, .040, .022, k: .016, h: h('traps'), over: 1.02);
    // erectores
    sc.muscle(pe.p(-.074, .030, .034 * z), ch.p(-.086, .080, .036 * z), ch.z, .032, .026, k: .020, h: h('lower back'), over: 1.12);
    // glúteo medio y mayor
    sc.muscle(pe.p(-.012, .118, .098 * z), lg.a + ol * .052 + t * .035 + pe.y * .01, pe.x, .055, .032, k: .02, h: h('abductors'), over: 1.1);
    final gi = lg.a + t * .135 + ol * .030 - kf * .036;
    sc.muscle(pe.p(-.062, .058, .046 * z), gi, ol, .066, .060, k: .022, h: h('glutes'), over: 1.02);
    // deltoides: base
    sc.cone(ch.p(-.020, .240, .120 * z), sh, .050, .050, k: .03);
  }
  sc.cone(ch.p(-.020, .240, 0), b.head.o + b.head.y * .02, .062, .056, k: .035, h: h('neck'));
  for (final s in const [1.0, -1.0]) {
    sc.muscle(ch.p(.036, .268, .018 * s), b.head.p(-.010, .035, .056 * s), ch.x, .018, .016, k: .014, h: h('neck'));
  }
  sc.end();

  // ----- cabeza -----
  final hf = b.head;
  sc.begin(body: true, joint: hf.o, k: .02, r0: .07, r1: .05);
  sc.ell(hf.at(hf.p(.012, .098, 0)), .096, .112, .077, k: .02);
  sc.ell(hf.at(hf.p(.044, .042, 0)), .060, .062, .054, k: .04);
  sc.ell(hf.at(hf.p(.082, .006, 0)), .024, .024, .028, k: .035);
  sc.cone(hf.p(.100, .092, 0), hf.p(.112, .062, 0), .008, .011, k: .022);
  sc.cone(hf.p(.086, .108, -.026), hf.p(.086, .108, .026), .014, .014, k: .03);
  for (final s in const [1.0, -1.0]) {
    sc.ell(hf.at(hf.p(.004, .076, .078 * s)).rot(hf.z, 12), .018, .031, .011, k: .008);
  }
  sc.ell(hf.at(hf.p(-.010, .122, 0)).rot(hf.z, 20), .104, .104, .084, k: .006, m: Mats.hair);
  sc.ell(hf.at(hf.p(-.040, .066, 0)), .062, .070, .073, k: .02, m: Mats.hair);
  sc.end();

  for (final s in const [1, -1]) {
    _drawLeg(sc, b, s, h);
    _drawArm(sc, p, b, s, h);
  }
}

void _drawLeg(Scene sc, Body b, int s, double Function(String, [String?]) h) {
  final lg = b.leg[s]!, z = s.toDouble();
  final hp = lg.a, kn = lg.b, an = lg.c;
  final t = (kn - hp).unit, c = (an - kn).unit;
  final kf = lg.n.cross(t).unit, sf = lg.n.cross(c).unit, ol = lg.n * z;
  final bend = math.acos(t.dot(c).clamp(-1.0, 1.0)); // 0 = recta
  V th(double l, double f, double o) => hp + t * (thighL * l) + kf * f + ol * o;
  V sk(double l, double f, double o) => kn + c * (shankL * l) + sf * f + ol * o;
  final q = h('quadriceps'), ham = h('hamstrings');
  int paint(V p, int mt) => mt == Mats.skin && (p - hp).dot(t) < .175 ? Mats.shorts : mt;
  sc.begin(body: true, joint: hp, k: .055, r0: .11, r1: .10, paint: paint);
  sc.cone(hp, kn - t * .02, .080, .049, k: .03);
  sc.muscle(th(.04, .038, .010), th(.92, .032, .002), ol, .042, .043, k: .012, h: q, over: 1.0);
  sc.muscle(th(.10, .016, .046), th(.92, .018, .032), kf, .050, .044, k: .012, h: q, over: 1.0);
  sc.muscle(th(.42, .020, -.034), th(.98, .020, -.030), kf, .040, .040, k: .012, h: q, over: 1.02);
  final ad = h('adductors'), ab = h('abductors');
  sc.muscle(th(.02, -.002, -.036), th(ad > 0 ? .78 : .66, .002, ad > 0 ? -.036 : -.030), kf, ad > 0 ? .062 : .050, ad > 0 ? .040 : .036, k: .016, h: ad, over: 1.02);
  if (ab > 0) sc.muscle(th(-.10, .010, .046), th(.56, .006, .052), kf, .046, .030, k: .014, h: ab, over: 1.02);
  sc.muscle(th(.12, -.040, .026), th(.99, -.028, .030), ol, .035, .042, k: .012, h: ham, over: 1.0);
  sc.muscle(th(.12, -.040, -.018), th(.99, -.028, -.026), ol, .035, .042, k: .012, h: ham, over: 1.0);
  sc.end();
  sc.begin(body: true, joint: kn, k: .035, r0: .055, r1: .05);
  sc.cone(kn, an, .045, .031, k: .02);
  final pat = (kf * math.cos(bend / 2) + (t * math.sin(bend / 2))).unit;
  sc.ell(F(kn + pat * .030, pat, pat.cross(lg.n), lg.n), .022, .030, .028, k: .02);
  final cf = h('calves');
  sc.muscle(sk(.02, -.030, .024), sk(.56, -.022, .018), ol, .033, .042, k: .012, h: cf, over: 1.04);
  sc.muscle(sk(.02, -.030, -.024), sk(.62, -.022, -.018), ol, .036, .044, k: .012, h: cf, over: 1.04);
  sc.muscle(sk(.28, -.010, 0), sk(.90, -.014, 0), ol, .041, .030, k: .016, h: cf, over: 1.0);
  sc.muscle(sk(.04, .018, .016), sk(.84, .012, .004), ol, .026, .024, k: .018, h: h('tibialis'), over: 1.0);
  sc.end();
  // zapatilla
  final f = b.sole[s]!;
  final fl = b.toeFlat[s] ?? f.x;
  final lat = f.z;
  final ball = f.p(.125, -.040, 0);
  final toe = F(ball, fl, lat.cross(fl).unit, lat);
  sc.begin(body: true, joint: an, k: .015, r0: .045, r1: .03);
  sc.cone(an, f.p(-.004, -.030, 0), .034, .040, k: .015, m: Mats.shoe);
  sc.ell(f.at(f.p(-.012, -.040, 0)), .052, .036, .038, k: .02, m: Mats.shoe);
  sc.cone(f.p(.020, -.022, 0), ball + toe.y * .004, .036, .030, k: .025, m: Mats.shoe);
  sc.ell(toe.at(toe.p(.020, -.002, 0)), .066, .030, .046, k: .025, m: Mats.shoe);
  sc.ell(f.at(f.p(.030, -.065, 0)), .100, .013, .040, k: .004, m: Mats.sole);
  sc.ell(toe.at(toe.p(.018, -.025, 0)), .074, .013, .047, k: .006, m: Mats.sole);
  sc.end();
}

void _drawArm(Scene sc, Pose p, Body b, int s, double Function(String, [String?]) h) {
  final am = b.arm[s]!, z = s.toDouble(), ch = b.chest;
  final sh = am.a, el = am.b, wr = am.c;
  final u = (el - sh).unit, f = (wr - el).unit;
  final bf = u.cross(am.n).unit, ff = f.cross(am.n).unit, al = am.n * -z;
  final flex = math.acos(u.dot(f).clamp(-1.0, 1.0)) / 2.6; // 0 recto, 1 cerrado
  V ua(double l, double fr, double o) => sh + u * (upperL * l) + bf * fr + al * o;
  V fo(double l, double fr, double o) => el + f * (foreL * l) + ff * fr + al * o;
  sc.begin(body: true, joint: sh, k: .035, r0: .085, r1: .07);
  sc.cone(sh, el, .046, .034, k: .02);
  final ins = ua(.50, 0, .022);
  final d = h('shoulders');
  final out = ch.z * z;
  sc.muscle(sh + ch.x * .032 + ch.y * .016 - out * .022, ins + bf * .010, bf.cross(u), .037, .036, k: .012, h: math.max(d, h('deltF')), over: 1.02);
  sc.muscle(sh + ch.y * .026 + out * .012, ins, bf, .040, .040, k: .012, h: math.max(d, h('deltS')), over: 1.02);
  sc.muscle(sh - ch.x * .034 + ch.y * .012 - out * .016, ins - bf * .010, bf.cross(u), .037, .036, k: .012, h: math.max(d, h('deltR')), over: 1.02);
  final bi = h('biceps'), tr = h('triceps');
  sc.muscle(ua(.30 + .06 * flex, .018, -.004), ua(.98 - .06 * flex, .020, 0), al, .034 + .004 * flex, .034 + .013 * flex, k: .012, h: bi, over: 1.0);
  sc.muscle(ua(.16, -.022, -.012), ua(.92, -.020, -.006), al, .033, .037, k: .012, h: tr, over: 1.0);
  sc.muscle(ua(.24, -.012, .020), ua(.86, -.012, .016), bf, .032, .031, k: .012, h: tr, over: 1.0);
  sc.end();
  sc.begin(body: true, joint: el, k: .022, r0: .045, r1: .04);
  sc.cone(el, wr, .034, .0245, k: .02);
  final fa = h('forearms');
  sc.muscle(fo(-.10, .006, .018), fo(.74, .010, .012), ff, .029, .030, k: .014, h: fa, over: 1.0);
  sc.muscle(fo(.00, .014, -.012), fo(.78, .008, -.008), al, .029, .027, k: .014, h: fa, over: 1.0);
  sc.muscle(fo(.02, -.014, .002), fo(.80, -.008, .002), al, .024, .020, k: .012, h: fa, over: 1.0);
  sc.end();
  // mano
  final g = b.grip[s]!;
  final a = s == 1 ? p.arm : p.armL ?? p.arm;
  final dd = g.dir, ax = g.axis, n = g.palm;
  V hp(double l, double q, double w) => wr + dd * l + ax * q + n * w;
  sc.begin(body: true, joint: wr, k: .015, r0: .035, r1: .03);
  sc.box(F(hp(.050, 0, 0), dd, ax, n), .040, .040, .015, .014, k: .012, m: Mats.skin);
  sc.cone(wr, hp(.02, 0, 0), .024, .024, k: .015);
  if (a.hand == Hand.fist) {
    for (var i = 0; i < 4; i++) {
      final q = .030 - .020 * i, l = (i == 3 ? .92 : 1.0);
      final k0 = hp(.088, q, .002), k1 = hp(.092, q, .040 * l), k2 = hp(.052, q, .050 * l);
      sc.cone(k0, k1, .0110, .0100, k: .005);
      sc.cone(k1, k2, .0100, .0090, k: .004);
    }
    sc.cone(hp(.022, .036, .008), hp(.052, .046, .036), .014, .011, k: .010);
    sc.cone(hp(.052, .046, .036), hp(.080, .022, .058), .011, .0095, k: .006);
  } else {
    final curl = a.hand == Hand.open ? .020 : .0;
    for (var i = 0; i < 4; i++) {
      final q = .030 - .020 * i, l = const [.060, .070, .066, .052][i];
      final k0 = hp(.088, q, 0), k1 = hp(.088 + l * .55, q * 1.08, curl * .4), k2 = hp(.088 + l, q * 1.10, curl * 1.5);
      sc.cone(k0, k1, .0105, .0095, k: .005);
      sc.cone(k1, k2, .0095, .0082, k: .004);
    }
    sc.cone(hp(.020, .034, .004), hp(.052, .058, .010 + curl * .4), .014, .0110, k: .010);
    sc.cone(hp(.052, .058, .010 + curl * .4), hp(.082, .064, .012 + curl), .011, .0092, k: .005);
  }
  sc.end();
}

/// Altura mínima de las suelas.
double lowestSole(Body b) {
  var y = 1e9;
  for (final f in b.sole.values) {
    for (final x in const [-.06, .06, .18]) {
      y = math.min(y, f.p(x, -ankleH, 0).y);
    }
  }
  return y;
}

/// Ajusta la altura de la cadera para que el pie más bajo quede a [lift] del suelo.
Pose grounded(Pose p, [double lift = 0]) => p.copy(hip: p.hip + up * (lift - lowestSole(solve(p))));

/// Interpolación periódica suave de valores repartidos en el ciclo.
double cyc(List<double> v, double t) {
  final n = v.length, q = (t % 1) * n, i = q.floor(), f = q - i;
  double at(int k) => v[(k % n + n) % n];
  final p0 = at(i - 1), p1 = at(i), p2 = at(i + 1), p3 = at(i + 2);
  return p1 + .5 * f * (p2 - p0 + f * (2 * p0 - 5 * p1 + 4 * p2 - p3 + f * (3 * (p1 - p2) + p3 - p0)));
}
