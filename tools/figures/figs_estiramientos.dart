// Estiramientos, cuello y automasaje con rodillo. Cada figura va de la posición de entrada a la mantenida.
import 'dart:math' as math;
import 'sdf.dart';
import 'body.dart';
import 'props.dart';
import 'fig.dart';
import 'figs_piernas.dart';
import 'figs_piernas3.dart';
import 'figs_triceps.dart';

const _hips = Arm(24, 68, 92, rot: -50, hand: Hand.open);
const _behind = Arm.to(V(-.06, .22, .09), chest: true, pole: V(.2, 0, 1), hand: Hand.open);
const _relax = Arm(8, 60, 10, hand: Hand.open);
const _onThigh = Arm.to(V(.30, .66, .16), pole: V(-.4, -.6, 1), hand: Hand.open, thumb: V(0, 0, -1));
const _bent = Leg.foot(V(.44, 0, .14), out: 6, pole: V(.2, 1, .1));
const _flat = Leg(2, 0, 2, ankle: 110);
Arm _to(double x, double y, double z, {V pole = const V(-.4, -.6, .8), Hand hand = Hand.open, V? thumb}) => Arm.to(V(x, y, z), pole: pole, hand: hand, thumb: thumb);
Arm _floor(double x, double z, {V fingers = const V(1, 0, 0), V pole = const V(-.4, .2, 1), double y = 0}) => Arm.to(V(x, y, z), hand: Hand.flat, fingers: fingers, pole: pole);

/// Posición del tobillo, la rodilla o la mano tras resolver la pose (para llevar las manos hasta ahí).
V _ankle(Pose p, [int s = 1]) => solve(p).leg[s]!.c;
V _knee(Pose p, [int s = 1]) => solve(p).leg[s]!.b;
V _hand(Pose p, [int s = 1]) => solve(p).grip[s]!.c;

/// Mano que alcanza el punto [v] (en el mundo) desde el lado [s].
Arm _reach(V v, {int s = 1, V pole = const V(-.4, -.4, 1), Hand hand = Hand.fist, V? thumb}) => Arm.to(V(v.x, v.y, v.z * s), pole: pole, hand: hand, thumb: thumb);

/// Sentado en el suelo: la pierna estirada queda horizontal aunque el tronco se incline.
Leg _long(double lean, {double plane = 0, double ankle = 95}) => Leg(90 + lean, plane, 2, ankle: ankle);
Pose _sit(double lean, {double bend = 0, double nod = 0, double twist = 0, double side = 0, Arm arm = _relax, Arm? armL, Leg? leg, Leg? legL}) =>
    Pose(hip: const V(0, .10, 0), lean: lean, bend: bend, nod: nod, twist: twist, side: side, arm: arm, armL: armL, leg: leg ?? _long(lean), legL: legL);

/// Acostado boca arriba, cabeza hacia -x.
Pose _sup({Arm arm = flatDown, Arm? armL, Leg leg = _bent, Leg? legL, double bend = 0, double twist = 0, double nod = 4, double lean = -90, V hip = const V(0, .11, 0), double cock = 0}) =>
    Pose(hip: hip, lean: lean, bend: bend, twist: twist, nod: nod, cock: cock, arm: arm, armL: armL, leg: leg, legL: legL);

/// Boca abajo, cabeza hacia +x.
Pose _prone({Arm arm = const Arm(150, 80, 80, hand: Hand.open), Arm? armL, Leg leg = const Leg(0, 0, 0, ankle: 150), Leg? legL, double bend = 0, double nod = 0, double twist = 0, double lean = 90, V hip = const V(-.08, .115, 0)}) =>
    Pose(hip: hip, lean: lean, bend: bend, nod: nod, twist: twist, arm: arm, armL: armL, leg: leg, legL: legL);

/// Acostado de lado sobre el derecho, de frente a la cámara.
Pose _side({Arm arm = const Arm(160, 40, 110, hand: Hand.open), Arm? armL, Leg leg = const Leg(50, 0, 80), Leg? legL, double tilt = 84, double side = 0, double nod = 0, double hipY = .18}) =>
    Pose(hip: V(0, hipY, 0), tilt: tilt, side: side, nod: nod, arm: arm, armL: armL, leg: leg, legL: legL);

void _mat(Scene s, Body b, double t) => floorMat(s, x0: -.96, x1: .96);
void _matZ(Scene s, Body b, double t) => s.prop(() => s.box(world.at(const V(0, .004, -.05)), .34, .008, .98, .006, m: Mats.mat));

void _foam(Scene s, V c, {V axis = const V(0, 0, 1), double r = .075, double len = .20}) =>
    s.prop(() => s.cyl(c - axis * len, c + axis * len, r, rd: .018, m: Mats.soft));

void _strapTo(Scene s, Body b, V to, {bool both = true}) {
  band(s, b.grip[1]!.c, to, r: .008);
  if (both) band(s, b.grip[-1]!.c, to, r: .008);
}

V _sole(Body b, [int s = 1]) => b.sole[s]!.o + b.sole[s]!.x * .09 - b.sole[s]!.y * .06;

void _chair(Scene s) => seat(s, y: .45);

Fig _st(String id, String names, List<Pose> poses, {required String m, double az = 28, double el = 14, double key = 1, Props? props = _mat, double from = -1}) =>
    Fig(id, names, az: az, el: el, m: m, key: key, from: from, poses: poses, props: props);

// ---- cuadrúpedo y de rodillas ----
const _quadPose = quadruped;
final _quadFoot = () {
  const p = Pose(hip: V(0, .51, 0), lean: 80, nod: -14, arm: quadArm, leg: Leg(80, 0, 148), legL: quadLeg);
  return p.copy(arm: _reach(_ankle(p) + const V(.02, .02, .03), pole: const V(-1, .4, .6)), armL: quadArm);
}();

/// Medio arrodillado: pie derecho adelante, rodilla izquierda en el suelo.
Pose _halfKneel(double x, {double lean = 0, Arm arm = _onThigh, double nod = 0}) => Pose(
    hip: V(x, .52, 0),
    lean: lean,
    nod: nod,
    arm: arm,
    leg: const Leg.foot(V(.46, 0, .11), out: 4),
    legL: const Leg.foot(V(-.52, .0, .11), heel: 80, out: 0, pole: V(.3, -1, 0)));

final _camel = () {
  Pose p(double lean, double bend, double hx) => Pose(hip: V(hx, .50, 0), lean: lean, bend: bend, nod: bend * .9, arm: _relax, leg: Leg(lean + 2, 3, 92, ankle: 170));
  final up_ = p(0, 0, 0);
  final back = p(-14, -40, .06);
  return [up_, back.copy(arm: _reach(_ankle(back) + const V(0, .04, .06), pole: const V(-.2, 0, 1)))];
}();

final _sideQuad = () {
  const base = Pose(hip: V(0, .18, 0), tilt: 84, arm: Arm(160, 40, 110, hand: Hand.open), leg: Leg(50, 0, 80), legL: Leg(-12, 6, 132));
  final open = base.copy(legL: const Leg(0, 6, 40));
  return [open, base.copy(armL: _reach(_ankle(base, -1), s: -1, pole: const V(-.4, 1, .6)))];
}();

final _proneHeel = () {
  const p = Pose(hip: V(-.08, .115, 0), lean: 90, arm: Arm(150, 80, 80, hand: Hand.open), leg: Leg(0, 0, 146, ankle: 150), legL: Leg(0, 0, 0, ankle: 150));
  return [p.copy(leg: const Leg(0, 0, 40, ankle: 150)), p];
}();

final _halfLocust = () {
  const p = Pose(hip: V(-.08, .115, 0), lean: 90, nod: -8, arm: _relax, armL: Arm(170, 10, 20, hand: Hand.open), leg: Leg(0, 0, 134, ankle: 150), legL: Leg(0, 0, 0, ankle: 150));
  final up_ = p.copy(bend: -14, nod: -18, leg: const Leg(-18, 0, 128, ankle: 150));
  Pose hold(Pose q) => q.copy(arm: _reach(_ankle(q), pole: const V(0, .4, 1)), armL: const Arm(170, 10, 20, hand: Hand.open));
  return [hold(p), hold(up_)];
}();

// ---- acostado boca arriba ----
/// Manos por detrás del muslo (o de la pantorrilla con [at] > 1).
Pose _holdLeg(Pose p, {double at = .7, int s = 1}) {
  final b = solve(p), hip = b.leg[s]!.a, knee = b.leg[s]!.b, ankle = b.leg[s]!.c;
  final c = at <= 1 ? V.lerp(hip, knee, at) : V.lerp(knee, ankle, at - 1);
  return p.copy(arm: _reach(c + const V(.06, 0, .03), pole: const V(-.2, -.2, 1)), armL: _reach(c + const V(.06, 0, -.03), s: -1, pole: const V(-.2, -.2, 1)));
}

Pose _ankleOnKnee(double e) {
  final p = _sup(leg: const Leg(84, 34, 104, rot: 70), legL: Leg(e, 0, 96), nod: 10);
  return _holdLeg(p, at: .72, s: -1);
}

final estiramientos = <Fig>[
  // ---- isquiotibiales ----
  _st('estirar-isquio-sentado', 'Seated Floor Hamstring Stretch', [
    for (final (l, k, x) in const [(0.0, 0.0, .40), (30.0, 40.0, .80)])
      _sit(l, bend: k, nod: k * .2, arm: _to(x, .22, .12), leg: _long(l), legL: const Leg.foot(V(.30, 0, -.07), out: 60, pole: V(.1, .1, 1))),
  ], m: 'hamstrings;lower back'),
  _st('estirar-isquios-sentado', 'Seated Hamstring|Upper Back-Leg Grab', [
    for (final (l, k, x) in const [(-4.0, 0.0, .40), (34.0, 46.0, .82)]) _sit(l, bend: k, nod: k * .25, arm: _to(x, .18, .12)),
  ], m: 'hamstrings;lower back', az: 14),
  _st('estirar-isquio-banda', 'Seated Hamstring and Calf Stretch', [
    for (final (l, k, x) in const [(-8.0, 0.0, .26), (14.0, 18.0, .42)]) _sit(l, bend: k, arm: _to(x, .34, .10, pole: const V(-.6, -.2, 1), hand: Hand.fist)),
  ], m: 'hamstrings;calves', az: 14, props: (s, b, t) {
    _mat(s, b, t);
    _strapTo(s, b, _sole(b));
  }),
  _st('estirar-straddle', 'The Straddle', [
    for (final (l, k, x) in const [(0.0, 0.0, .28), (44.0, 40.0, .74)])
      _sit(l, bend: k, nod: k * .2, arm: _floor(x, .14), leg: _long(l, plane: 40)),
  ], m: 'hamstrings;adductors,lower back', az: 62, el: 22),
  _st('estirar-isquio-90', '90/90 Hamstring', [
    for (final k in const [92.0, 16.0]) _holdLeg(_sup(leg: Leg(92, 0, k), legL: _flat, nod: 8)),
  ], m: 'hamstrings;calves', az: 18),
  _st('estirar-isquio-banda-acostado', 'Hamstring Stretch', [
    for (final e in const [36.0, 92.0])
      _sup(arm: _to(-.22, .40, .12, pole: const V(-.2, -.6, 1), hand: Hand.fist), leg: Leg(e, 0, 4, ankle: 88), legL: _flat, nod: 8),
  ], m: 'hamstrings;calves', az: 18, props: (s, b, t) {
    _mat(s, b, t);
    _strapTo(s, b, _sole(b));
  }),
  _st('estirar-isquio-arriba', 'Leg-Up Hamstring Stretch|Lying Hamstring', [
    for (final e in const [98.0, 112.0]) _holdLeg(_sup(leg: Leg(e, 0, 6, ankle: 95), legL: _bent, nod: 8), at: .84),
  ], m: 'hamstrings;calves', az: 18),
  _st('estirar-pierna-silla', 'Chair Leg Extended Stretch', [
    for (final l in const [Leg(90, 4, 88), Leg(92, 8, 4), Leg(94, 44, 4)])
      sitting(const Arm(8, 80, 14), l: const Arm(8, 80, 14), leg: l, legL: const Leg.foot(V(.42, 0, .19), out: 10)),
  ], m: 'hamstrings;adductors', az: 58, key: .5, props: (s, b, t) => _chair(s)),
  _st('estirar-ingle-banda', 'Intermediate Groin Stretch', [
    for (final (e, pl) in const [(58.0, 8.0), (48.0, 74.0)])
      _sup(arm: _to(-.18, .30, .34, pole: const V(-.2, -.6, 1), hand: Hand.fist), armL: _relax, leg: Leg(e, pl, 3, ankle: 92), legL: _flat),
  ], m: 'hamstrings,adductors', az: 60, el: 34, props: (s, b, t) {
    _mat(s, b, t);
    _strapTo(s, b, _sole(b), both: false);
  }),
  _st("estirar-corredor", "Runner's Stretch", [
    const Pose(hip: V(-.14, .80, 0), lean: 18, arm: _onThigh, leg: Leg.foot(V(.24, 0, .11), out: 4), legL: Leg.foot(V(-.62, 0, .12), heel: 56, out: 0, pole: V(.6, -1, 0))),
    Pose(hip: const V(-.22, .55, 0), lean: 80, bend: 20, nod: -14, arm: _floor(.34, .24), leg: const Leg.foot(V(.34, 0, .11), out: 4), legL: const Leg.foot(V(-.80, 0, .12), heel: 56, out: 0, pole: V(.6, -1, 0))),
  ], m: 'hamstrings;calves,quadriceps', az: 16),
  _st('estirar-isquio-pie-banda', 'Standing Hamstring and Calf Stretch', [
    for (final (l, y) in const [(8.0, 1.00), (30.0, .86)])
      Pose(hip: V(-.12, .90, 0), lean: l, nod: -8, arm: _to(.14, y, .13, pole: const V(-1, -.2, .6), hand: Hand.fist), leg: const Leg.foot(V(.34, .05, .10), heel: -24, out: 0), legL: const Leg.foot(V(-.14, 0, .12), out: 10)),
  ], m: 'hamstrings;calves', az: 16, props: (s, b, t) => _strapTo(s, b, _sole(b))),
  _st('tocar-pies-de-pie', 'Standing Toe Touches', [
    stand(_relax),
    Pose(hip: const V(-.14, .90, 0), lean: 96, bend: 44, nod: 20, arm: _to(.14, .14, .12, pole: const V(-.4, 0, 1)), leg: const Leg.foot(V(0, 0, .11), out: 6)),
  ], m: 'hamstrings;lower back,calves', az: 18, props: null),
  _st("gran-estiramiento", "World's Greatest Stretch", [
    for (final a in [_floor(.34, .26), const Arm(92, 92, 4, world: true, hand: Hand.open)])
      Pose(
          hip: const V(-.12, .44, 0),
          lean: 74,
          nod: -10,
          twist: a.world ? 62 : 0,
          turn: a.world ? 36 : 0,
          arm: a.world ? const Arm(180, 90, 4, world: true, hand: Hand.open) : a,
          armL: _floor(.34, .14),
          leg: const Leg.foot(V(.36, 0, .17), out: 6),
          legL: const Leg.foot(V(-.84, 0, .12), heel: 60, out: 0, pole: V(.4, -1, 0))),
  ], m: 'hamstrings,quadriceps;glutes,chest,middle back', az: 44, el: 16),
  _st('deslizamiento-isquios', 'Platform Hamstring Slides', [
    for (final (x, h) in const [(.86, .12), (.42, .24)])
      _sup(hip: V(-.02, h, 0), lean: -100, leg: Leg.foot(V(x, .025, .11), out: 4, pole: const V(0, 1, 0)), legL: _bent),
  ], m: 'hamstrings;glutes', az: 16, props: (s, b, t) {
    _mat(s, b, t);
    final a = b.leg[1]!.c;
    box(s, V(a.x, .02, a.z), .11, .012, .075, r: .008, m: Mats.soft);
  }),
  _st('curl-isquios-manual', 'Prone Manual Hamstring', [
    for (final k in const [6.0, 112.0]) _prone(leg: Leg(0, 0, k, ankle: 100), legL: const Leg(0, 0, 0, ankle: 150)),
  ], m: 'hamstrings;calves', az: 14),
  _st('rodillo-isquios', 'Hamstring-SMR', [
    for (final x in const [-.05, .12])
      Pose(hip: V(x, .24, 0), lean: -48, nod: 24, arm: _floor(x - .40, .24, fingers: const V(-1, 0, 0), pole: const V(-.4, 0, 1)), leg: const Leg(29, 2, 3, ankle: 100)),
  ], m: 'hamstrings;glutes', az: 18, props: (s, b, t) {
    _mat(s, b, t);
    _foam(s, const V(.30, .075, 0));
  }),
  // ---- aductores ----
  _st('rodillo-aductor', 'Adductor', [
    for (final z in const [-.05, .07])
      _prone(hip: V(-.08, .20, z), lean: 84, nod: -16, arm: _to(.56, .035, .17, pole: const V(-.2, -1, .3), hand: Hand.fist), leg: const Leg(56, 90, 80, rot: -60), legL: const Leg(-4, 0, 4, ankle: 150)),
  ], m: 'adductors', az: 58, el: 40, props: (s, b, t) {
    _mat(s, b, t);
    final l = b.leg[1]!;
    final c = V.lerp(l.a, l.b, .62), d = V(l.b.x - l.a.x, 0, l.b.z - l.a.z).unit;
    _foam(s, V(c.x, .075, .34), axis: d.cross(up), len: .18);
  }),
  _st('estirar-ingle-arriba', 'Adductor/Groin', [
    for (final pl in const [4.0, 48.0]) _sup(leg: Leg(94, pl, 3, ankle: 92)),
  ], m: 'adductors', az: 64, el: 18),
  _st('estirar-mariposa-curl', 'Groin and Back Stretch', [
    for (final (l, k) in const [(-4.0, 0.0), (20.0, 46.0)])
      _sit(l, bend: k, nod: k * .5, arm: _behind, leg: const Leg.foot(V(.36, 0, .04), out: 72, pole: V(0, .15, 1))),
  ], m: 'adductors;lower back', az: 52, el: 20),
  _st('estirar-mariposa-acostado', 'Lying Bent Leg Groin', [
    for (final (y, o) in const [(.6, 40.0), (.14, 74.0)]) _sup(leg: Leg.foot(const V(.42, 0, .035), out: o, pole: V(0, y, 1))),
  ], m: 'adductors', az: 52, el: 34),
  _st('estirar-ingle-lado', 'Side Lying Groin Stretch', [
    for (final a in const [4.0, 46.0]) _side(leg: const Leg(56, 0, 90), legL: Leg(a, 90, 4), armL: const Arm(30, -20, 80, hand: Hand.open)),
  ], m: 'adductors', az: 80, el: 10, props: _matZ),
  // ---- cuádriceps ----
  _st('estirar-cuadriceps-cuatro', 'All Fours Quad Stretch', [_quadPose, _quadFoot], m: 'quadriceps', az: 16),
  _st('salto-banco', 'Bench Jump', [
    const Pose(hip: V(-.22, .64, 0), lean: 38, nod: -20, arm: Arm(-40, 20, 30, world: true), leg: Leg.foot(V(0, 0, .13), out: 10)),
    const Pose(hip: V(.14, 1.28, 0), lean: 14, arm: Arm(100, 20, 30, world: true), leg: Leg.foot(V(.24, .56, .13), out: 8, heel: 30)),
    const Pose(hip: V(.34, 1.02, 0), lean: 34, nod: -18, arm: Arm(70, 20, 40, world: true), leg: Leg.foot(V(.58, .40, .13), out: 10)),
  ], m: 'quadriceps;glutes,hamstrings,calves', az: 20, key: .5, props: (s, b, t) => box(s, const V(.64, .20, 0), .22, .20, .30, r: .015)),
  _st('estirar-cuadriceps-boca-abajo-banda', 'Intermediate Hip Flexor and Quad Stretch', [
    for (final k in const [70.0, 134.0]) _prone(leg: Leg(-6, 0, k, ankle: 130), legL: const Leg(0, 0, 0, ankle: 150), bend: -8, nod: -10, arm: _to(.50, .34, .18, pole: const V(0, 1, .6), hand: Hand.fist)),
  ], m: 'quadriceps', az: 16, props: (s, b, t) {
    _mat(s, b, t);
    _strapTo(s, b, _sole(b));
  }),
  _st('estirar-cruz', 'Iron Crosses (stretch)', [
    for (final (e, pl, k, tw) in const [(0.0, 0.0, 0.0, 0.0), (-32.0, 64.0, 74.0, 34.0)])
      _prone(arm: const Arm(92, 90, 4, hand: Hand.flat), leg: Leg(e, pl, k, ankle: 130), legL: const Leg(0, 0, 0, ankle: 150), twist: tw * .3),
  ], m: 'quadriceps;glutes,lower back', az: 56, el: 34),
  _st('estirar-flexor-rodillas', 'Kneeling Hip Flexor', [_halfKneel(-.14), _halfKneel(.10, lean: -6)], m: 'quadriceps', az: 16),
  _st('estirar-camello', 'Looking At Ceiling', _camel, m: 'quadriceps;abdominals,chest', az: 16),
  _st('estirar-cuadriceps-boca-abajo', 'Lying Prone Quadriceps', _proneHeel, m: 'quadriceps', az: 14),
  _st('estirar-cuadriceps-banco', 'On-Your-Back Quad Stretch', () {
    Pose p(double e, double k) => _sup(hip: const V(.06, .56, 0), leg: Leg(e, 24, k), legL: const Leg.foot(V(.56, .0, .22), out: 10), nod: 6);
    final a = p(14, 60), c = p(-18, 120);
    return [a.copy(arm: _relax), c.copy(arm: _reach(_ankle(c), pole: const V(-.4, .3, 1)), armL: _relax)];
  }(), m: 'quadriceps', az: 30, el: 18, props: (s, b, t) => bench(s, x0: -.80, x1: .16, y: .46, hz: .14)),
  _st('estirar-cuadriceps-lado', 'On Your Side Quad Stretch|Quad Stretch', _sideQuad, m: 'quadriceps', az: -68, el: 22, props: _matZ),
  _st('media-langosta', 'One Half Locust', _halfLocust, m: 'quadriceps;lower back,glutes', az: 16),
  _st('estirar-cuadriceps-elevado', 'Standing Elevated Quad Stretch', [
    for (final y in const [.86, .64])
      Pose(hip: V(.02, y, 0), lean: 2, arm: _hips, leg: const Leg.foot(V(.28, 0, .12), out: 4), legL: const Leg.foot(V(-.52, .46, .12), heel: 76, out: 0, pole: V(.5, -1, 0))),
  ], m: 'quadriceps', az: 14, props: (s, b, t) => bench(s, x0: -.92, x1: -.46, y: .44, hz: .26)),
  _st('estirar-flexor-de-pie', 'Standing Hip Flexors', [
    for (final (x, y, l) in const [(-.10, .90, 0.0), (.02, .83, -6.0)])
      Pose(hip: V(x, y, 0), lean: l, arm: _hips, leg: const Leg.foot(V(.18, 0, .11), out: 4), legL: const Leg.foot(V(-.30, 0, .11), heel: 46, out: 0, pole: V(.8, -.5, 0))),
  ], m: 'quadriceps', az: 16, props: null),
  _st('rodillo-cuadriceps', 'Quadriceps-SMR', [
    for (final x in const [-.10, .06]) _prone(hip: V(x, .215, 0), lean: 88, nod: -18, arm: _to(x + .64, .035, .17, pole: const V(-.2, -1, .3), hand: Hand.fist), leg: const Leg(0, 0, 4, ankle: 150)),
  ], m: 'quadriceps', az: 16, props: (s, b, t) {
    _mat(s, b, t);
    _foam(s, const V(-.28, .075, 0));
  }),
  // ---- glúteos ----
  _st('estirar-tobillo-rodilla', 'Ankle On The Knee|Lying Glute', [_ankleOnKnee(92), _ankleOnKnee(110)], m: 'glutes', az: 24, el: 20),
  _st('estirar-rodilla-cruzada', 'Knee Across The Body', () {
    Pose p(double e, double pl) => _sup(leg: _flat, legL: Leg(e, pl, 92), twist: -pl * .25, armL: const Arm(90, 90, 4, hand: Hand.flat));
    final a = p(88, 4), c = p(84, -46);
    return [a.copy(arm: _reach(_knee(a, -1) + const V(0, .06, 0))), c.copy(arm: _reach(_knee(c, -1) + const V(0, .06, 0)))];
  }(), m: 'glutes;lower back,obliques', az: 54, el: 32),
  _st('rodilla-al-pecho', 'One Knee To Chest', [
    for (final e in const [100.0, 134.0]) _holdLeg(_sup(leg: Leg(e, 0, 124), legL: _flat, nod: 10), at: .9),
  ], m: 'glutes;lower back', az: 20),
  _st('estirar-gluteo-sentado', 'Seated Glute', [
    for (final (l, k) in const [(-6.0, 0.0), (26.0, 30.0)])
      Pose(hip: const V(0, .11, 0), lean: l, bend: k, nod: k * .2, arm: _to(.30 + l * .004, .24, .16), leg: const Leg.foot(V(.30, .24, -.12), out: -60, pole: V(.2, .3, 1)), legL: const Leg.foot(V(.46, 0, .12), out: 4, pole: V(.2, 1, .1))),
  ], m: 'glutes;lower back', az: 40, el: 20),
  _st('rodillo-piriforme', 'Piriformis-SMR', [
    for (final x in const [-.06, .07])
      Pose(hip: V(x, .245, .03), lean: -46, nod: 26, arm: _floor(x - .39, .26, fingers: const V(-1, 0, 0), pole: const V(-.4, 0, 1)), armL: _to(x + .26, .46, .02), leg: const Leg(70, 36, 104, rot: 68), legL: const Leg.foot(V(.56, 0, .14), out: 8, pole: V(0, 1, .1))),
  ], m: 'glutes', az: 34, el: 20, props: (s, b, t) {
    _mat(s, b, t);
    _foam(s, const V(0, .075, .06));
  }),
  // ---- pantorrillas y pies ----
  _st('estirar-gemelo-pared-codos', 'Calf Stretch Elbows Against Wall', [
    for (final (x, l) in const [(.0, 8.0), (.16, 22.0)])
      Pose(hip: V(x, .92, 0), lean: l, nod: -10, arm: _to(.66, 1.52, .12, pole: const V(.2, -1, .4), hand: Hand.fist), leg: const Leg.foot(V(-.20, 0, .13), out: 4)),
  ], m: 'calves', az: 14, props: (s, b, t) => wall(s, .72)),
  _st('estirar-gemelo-pared-manos', 'Calf Stretch Hands Against Wall', [
    for (final (x, l, y) in const [(.08, 14.0, .89), (.20, 28.0, .84)])
      Pose(hip: V(x, y, 0), lean: l, nod: -12, arm: const Arm.to(V(.77, 1.28, .20), pole: V(-.2, -1, .5), hand: Hand.flat, fingers: V(0, 1, 0), palm: V(1, 0, 0)), leg: const Leg.foot(V(-.46, 0, .12), out: 0), legL: const Leg.foot(V(.22, 0, .12), out: 4)),
  ], m: 'calves', az: 14, props: (s, b, t) => wall(s, .82)),
  _st('estirar-gemelo-escalon', 'Standing Gastrocnemius Calf Stretch', [
    for (final (l, k) in const [(8.0, 0.0), (58.0, 20.0)])
      Pose(hip: V(-.20, .88, 0), lean: l, bend: k, nod: -10, arm: _to(.40 + (l - 8) * .002, .80 - (l - 8) * .0098, .10), armL: _onThigh, leg: const Leg.foot(V(.36, .14, .10), heel: -26, out: 0), legL: const Leg.foot(V(-.20, 0, .12), out: 10)),
  ], m: 'calves;hamstrings', az: 16, props: (s, b, t) => box(s, const V(.48, .07, .02), .14, .07, .28, r: .012)),
  _st('estirar-soleo', 'Standing Soleus And Achilles Stretch', [
    for (final y in const [.91, .72])
      Pose(hip: V(-.04, y, 0), lean: 6, arm: _hips, leg: const Leg.foot(V(-.18, 0, .12), out: 0, pole: V(1, 0, 0)), legL: const Leg.foot(V(.16, 0, .12), out: 4)),
  ], m: 'calves', az: 14, props: null),
  _st('estirar-pantorrilla-banda', 'Seated Calf Stretch|Peroneals Stretch|Posterior Tibialis Stretch', [
    for (final (l, x, a) in const [(-6.0, .34, 112.0), (-18.0, .20, 72.0)])
      _sit(l, arm: _to(x, .30, .10, pole: const V(-.6, -.2, 1), hand: Hand.fist), leg: _long(l, ankle: a), legL: const Leg.foot(V(.42, 0, .14), out: 8, pole: V(.2, 1, .1))),
  ], m: 'calves', az: 14, props: (s, b, t) {
    _mat(s, b, t);
    _strapTo(s, b, _sole(b));
  }),
  _st('rodillo-gemelos', 'Calves-SMR', [
    for (final x in const [-.09, .09])
      Pose(hip: V(x, .21, 0), lean: -44, nod: 24, arm: _floor(x - .38, .24, fingers: const V(-1, 0, 0), pole: const V(-.4, 0, 1)), leg: const Leg(46, 2, 3, ankle: 100)),
  ], m: 'calves', az: 18, props: (s, b, t) {
    _mat(s, b, t);
    _foam(s, const V(.60, .075, 0));
  }),
  _st('rodillo-tibial', 'Anterior Tibialis-SMR', [
    for (final x in const [.0, .14]) Pose(hip: V(x, .55, 0), lean: 80, nod: -14, arm: _floor(.52 + x * .5, .17), leg: Leg(80 - x * 90, 0, 90 - x * 90, ankle: 164)),
  ], m: 'tibialis;calves', az: 18, props: (s, b, t) {
    _mat(s, b, t);
    _foam(s, const V(-.22, .075, 0));
  }),
  _st('rodillo-peroneo', 'Peroneals-SMR', [
    for (final y in const [-.04, .06])
      _side(hipY: .24, tilt: 78, arm: const Arm(40, -10, 90, hand: Hand.fist), armL: const Arm(30, -30, 80, hand: Hand.open), leg: const Leg(4, 0, 6), legL: Leg(52 + y * 80, 0, 78)),
  ], m: 'calves', az: 74, el: 20, props: (s, b, t) {
    _matZ(s, b, t);
    final a = b.leg[1]!;
    final p = V.lerp(a.b, a.c, .5);
    _foam(s, V(0, .075, p.z), axis: const V(1, 0, 0), len: .18);
  }),
  _st('rodillo-pie', 'Foot-SMR', [
    for (final x in const [.34, .48])
      sitting(const Arm.to(V(.28, .66, .15), pole: V(-.4, -.6, 1), hand: Hand.open, thumb: V(0, 0, -1)), leg: Leg.foot(V(x, .09, .13), out: 4), legL: const Leg.foot(V(.40, 0, .19), out: 10)),
  ], m: 'calves', az: 22, el: 18, props: (s, b, t) {
    _chair(s);
    _foam(s, const V(.50, .045, .13), r: .045, len: .11);
  }),
  // ---- hombros ----
  Fig('circulos-brazos', 'Arm Circles', az: 72, el: 6, m: 'shoulders;traps', key: .25, cycle: (t) {
    final a = 2 * math.pi * t;
    return stand(Arm(92 + 16 * math.sin(a), 88 + 18 * math.cos(a), 4, hand: Hand.open));
  }),
  Fig('circulos-codos', 'Elbow Circles', az: 62, el: 6, m: 'shoulders;traps,chest', key: .25, from: .5, cycle: (t) {
    final a = 2 * math.pi * t;
    return stand(Arm(80 + 34 * math.sin(a), 60 + 36 * math.cos(a), 150, rot: -20, hand: Hand.open));
  }),
  Fig('circulos-hombros', 'Shoulder Circles', az: 24, el: 6, m: 'shoulders,traps', key: .25, from: .55, cycle: (t) {
    final a = 2 * math.pi * t;
    return stand(_relax, shrug: .045 * math.sin(a), reach: .045 * math.cos(a));
  }),
  _st('elevar-hombros', 'Shoulder Raise', [stand(_relax, shrug: -.01), stand(_relax, shrug: .075)], m: 'shoulders,traps', az: 72, el: 6, props: null, from: .55),
  _st('estirar-silla-pecho', 'Chair Upper Body Stretch', [
    for (final (x, l, k) in const [(.02, 2.0, 0.0), (.10, 14.0, -20.0)])
      Pose(hip: V(x, .56, 0), lean: l, bend: k, nod: -6, arm: const Arm.to(V(-.17, .80, .17), pole: V(-.3, 0, 1), thumb: V(0, 1, 0)), leg: const Leg.foot(V(.44, 0, .19), out: 10)),
  ], m: 'shoulders,chest;biceps', az: 24, props: (s, b, t) => _chair(s)),
  _st('estirar-vuelta-al-mundo', 'Round The World Shoulder Stretch', [
    stand(const Arm(34, 140, 4, sup: -90)),
    stand(const Arm(120, 100, 4, sup: -90)),
    stand(const Arm(176, 46, 4, sup: -90)),
    stand(const Arm(100, 30, 4, sup: -90)),
    stand(const Arm(34, 34, 4, sup: -90)),
  ], m: 'shoulders;chest,biceps', az: 48, el: 8, props: (s, b, t) => rod(s, b.mid - b.barAxis * .72, b.mid + b.barAxis * .72, .016, m: Mats.wood), key: .5),
  _st('estirar-deltoides-sentado', 'Seated Front Deltoid', [
    for (final pl in const [90.0, 128.0]) _sit(0, arm: Arm(90, pl, 4, rot: 0, sup: -90, hand: Hand.open), leg: _bent),
  ], m: 'shoulders;chest', az: 58, el: 18),
  _st('estirar-hombro-cruzado', 'Shoulder Stretch', [
    stand(const Arm(84, 20, 4, hand: Hand.open), l: _relax),
    stand(const Arm(86, -46, 4, hand: Hand.open), l: const Arm.to(V(.27, 1.33, .02), pole: V(-.2, -1, .6))),
  ], m: 'shoulders;triceps', az: 70, el: 8, props: null, from: .5),
  _st('estirar-muneca-lado', 'Side Wrist Pull', [
    stand(const Arm(20, 20, 6, hand: Hand.open), l: _relax),
    () {
      final p = stand(const Arm(34, -44, 6, hand: Hand.open));
      return p.copy(armL: _reach(_hand(p) + const V(0, .03, .03), s: -1, pole: const V(-.3, -.6, 1)));
    }(),
  ], m: 'shoulders;forearms', az: 66, el: 8, props: null),
  Fig('trineo-atras', 'Sled Overhead Backward Walk', az: 24, m: 'shoulders;quadriceps,traps', key: .25, cycle: (t) {
    final a = 2 * math.pi * t;
    Leg step(double q) => Leg.foot(V(-.04 + .24 * math.cos(q), math.max(0, -math.sin(q)) * .10, .12), out: 4);
    return Pose(hip: V(-.04, .90 + .018 * math.cos(2 * a), 0), lean: -8, arm: const Arm(172, 24, 6, world: true), leg: step(a), legL: step(a + math.pi));
  }, props: (s, b, t) {
    sled(s, 1.30, posts: false);
    for (final k in const [1, -1]) {
      final g = b.grip[k]!;
      band(s, g.c, V(.90, .10, .08 * k));
      rod(s, g.c - g.axis * .06, g.c + g.axis * .06, .015, m: Mats.grip);
    }
  }),
  _st('estirar-arriba-palmas', 'Upward Stretch', [
    stand(const Arm.to(V(.24, 1.30, .03), pole: V(0, -1, 1), hand: Hand.open)),
    stand(const Arm.to(V(-.08, 2.08, .03), pole: V(.3, 0, 1), hand: Hand.open), lean: -5, bend: -10, nod: -8),
  ], m: 'shoulders;lats,chest', az: 62, el: 6, props: null),
  // ---- pecho ----
  _st('estirar-pecho-nuca', 'Behind Head Chest Stretch', [
    for (final (x, b) in const [(.06, 6.0), (-.12, -14.0)])
      _sit(0, bend: b, arm: Arm.to(const V(-.06, .22, .09), chest: true, pole: V(x, 0, 1), hand: Hand.open), leg: const Leg.foot(V(.40, 0, .10), out: 30, pole: V(.2, .5, 1))),
  ], m: 'chest;shoulders', az: 66, el: 18),
  _st('estirar-pecho-palo', 'Chest And Front Of Shoulder Stretch', [
    stand(const Arm(24, 40, 4, sup: -90)), stand(const Arm(120, 36, 4, sup: -90)), stand(const Arm(184, 62, 4, sup: -90)),
  ], m: 'chest;shoulders', az: 48, el: 8, props: (s, b, t) => rod(s, b.mid - b.barAxis * .70, b.mid + b.barAxis * .70, .016, m: Mats.wood), key: 1),
  _st('estirar-pecho-balon', 'Chest Stretch on Stability Ball', [
    for (final (y, l) in const [(.52, 74.0), (.44, 88.0)])
      Pose(hip: V(-.10, y, 0), lean: l, nod: -10, arm: _to(.34, .52, .56, pole: const V(0, -.4, 1)), armL: _floor(.44, .15), leg: Leg(l + 2, 3, 92, ankle: 170)),
  ], m: 'chest;shoulders', az: 62, el: 20, props: (s, b, t) {
    _mat(s, b, t);
    ballAt(s, const V(.34, .24, .58), .24);
  }),
  _st('aperturas-dinamicas', 'Dynamic Chest Stretch', [
    stand(const Arm(90, 4, 4, hand: Hand.open)), stand(const Arm(90, 108, 4, hand: Hand.open), bend: -8),
  ], m: 'chest;shoulders', az: 58, el: 14, props: null, key: 1),
  _st('codos-atras', 'Elbows Back', [
    stand(const Arm.to(V(-.13, 1.02, .10), pole: V(-.2, 0, 1), hand: Hand.open, thumb: V(0, 0, -1))),
    stand(const Arm.to(V(-.13, 1.02, .10), pole: V(-1, .1, .1), hand: Hand.open, thumb: V(0, 0, -1)), bend: -16, nod: -8),
  ], m: 'chest;shoulders', az: -62, el: 8, props: null, from: .5),
  // ---- bíceps ----
  _st('estirar-biceps-sentado', 'Seated Biceps', [
    for (final e in const [20.0, 66.0]) _sit(0, arm: Arm(e, 180, 4, sup: 0, hand: Hand.open), leg: _bent),
  ], m: 'biceps;shoulders', az: 8),
  _st('estirar-biceps-de-pie', 'Standing Biceps Stretch', [
    for (final (e, l) in const [(14.0, 0.0), (58.0, 10.0)]) stand(Arm(e, 190, 4, hand: Hand.open), lean: l),
  ], m: 'biceps;shoulders,chest', az: 12, el: 8, props: null),
  _st('rodillo-braquial', 'Brachialis-SMR', [
    for (final y in const [.10, .0])
      _side(hipY: .20, tilt: 82, arm: Arm(70 + y * 200, 30, 90, hand: Hand.open), armL: const Arm(30, -30, 90, hand: Hand.open), leg: const Leg(30, 0, 50), legL: const Leg(40, 0, 60)),
  ], m: 'biceps', az: 76, el: 20, props: (s, b, t) {
    _matZ(s, b, t);
    final a = b.arm[1]!;
    final p = V.lerp(a.a, a.b, .5);
    _foam(s, V(p.x, .075, p.z), axis: const V(1, 0, 0), len: .16, r: .07);
  }),
  // ---- lumbares ----
  _st('gato', 'Cat Stretch', [
    quadruped.copy(bend: -14, nod: -30, hip: const V(0, .485, 0)), quadruped.copy(bend: 46, nod: 30, hip: const V(0, .50, 0)),
  ], m: 'lower back;middle back', az: 14),
  _st('postura-nino', "Child's Pose", [
    quadruped,
    Pose(hip: const V(-.30, .27, 0), lean: 92, bend: 24, nod: 8, arm: _floor(.62, .18, pole: const V(-.2, 1, .5)), leg: const Leg(150, 6, 150, ankle: 168)),
  ], m: 'lower back;lats,glutes', az: 18),
  _st('estirar-bailarin', "Dancer's Stretch", [
    for (final tw in const [0.0, 56.0])
      Pose(hip: const V(0, .11, 0), lean: -2, twist: tw, turn: tw * .5, arm: _floor(-.24, .24, fingers: const V(-1, 0, 0), pole: const V(-.4, 0, 1)), armL: _to(.34, .40, -.14, pole: const V(.2, -.2, 1)), leg: const Leg.foot(V(.34, 0, -.11), out: -20, pole: V(.3, 1, .1)), legL: const Leg(88, 0, 2, ankle: 95)),
  ], m: 'lower back;glutes,obliques', az: 48, el: 22),
  _st('abrazar-balon', 'Hug A Ball', [
    for (final (y, l) in const [(.42, 24.0), (.30, 40.0)])
      Pose(hip: V(-.14, y, 0), lean: l, bend: 30, nod: 6, arm: _to(.50, .28, .10, pole: const V(-.2, 0, 1)), leg: const Leg.foot(V(.20, 0, .34), out: 36, pole: V(.6, .4, .8))),
  ], m: 'lower back;glutes,adductors', az: 46, el: 18, props: (s, b, t) => ballAt(s, const V(.30, .27, 0), .265)),
  _st('rodillas-al-pecho', 'Hug Knees To Chest', [
    for (final (e, h) in const [(100.0, .11), (132.0, .14)])
      _holdLeg(_sup(hip: V(0, h, 0), leg: Leg(e, 4, 128), nod: 10), at: .94),
  ], m: 'lower back;glutes', az: 20),
  _st('rodillo-lumbar', 'Lower Back-SMR', [
    for (final x in const [-.08, .07]) _sup(hip: V(x, .23, 0), lean: -100, arm: _behind, leg: Leg.foot(const V(.48, 0, .14), out: 6, pole: const V(.2, 1, .1)), nod: 14),
  ], m: 'lower back', az: 18, props: (s, b, t) {
    _mat(s, b, t);
    _foam(s, const V(-.13, .075, 0));
  }),
  _st('piramide-balon', 'Pyramid', [
    Pose(hip: const V(-.20, .62, 0), lean: 92, nod: -10, arm: _floor(.44, .20), leg: const Leg.foot(V(-.88, 0, .18), heel: 66, out: 0, pole: V(0, -1, 0))),
    Pose(hip: const V(.04, .70, 0), lean: 124, nod: -10, arm: _floor(.46, .20), leg: const Leg.foot(V(-.62, 0, .18), heel: 66, out: 0, pole: V(0, -1, 0))),
  ], m: 'lower back;lats,hamstrings', az: 22, props: (s, b, t) => ballAt(s, V(b.pelvis.o.x + .05, b.pelvis.o.y - .40, 0), .29)),
  // ---- dorsales ----
  _st('estirar-lumbar-silla', 'Chair Lower Back Stretch', [
    sitting(const Arm(20, 80, 20), l: const Arm(20, 80, 20)),
    sitting(const Arm(176, 90, 30, hand: Hand.open), l: const Arm(8, 80, 14), side: -34),
  ], m: 'lats;obliques,lower back', az: 76, el: 8, props: (s, b, t) => _chair(s)),
  _st('balanceo-espalda', 'Dynamic Back Stretch', [
    stand(const Arm(10, 10, 4, hand: Hand.open)), stand(const Arm(96, 6, 4, hand: Hand.open)), stand(const Arm(176, 6, 4, hand: Hand.open)),
  ], m: 'lats;shoulders', az: 28, el: 8, props: null),
  _st('rodillo-dorsal', 'Latissimus Dorsi-SMR', [
    for (final y in const [.22, .27])
      _side(hipY: y, tilt: 76, arm: const Arm(176, 40, 6, hand: Hand.open), armL: const Arm(40, -30, 90, hand: Hand.open), leg: const Leg(4, 0, 6), legL: const Leg(56, 0, 80)),
  ], m: 'lats', az: 74, el: 22, props: (s, b, t) {
    _matZ(s, b, t);
    final p = b.chest.p(0, .10, .15);
    _foam(s, V(p.x, .075, p.z), axis: const V(1, 0, 0), len: .18);
  }),
  _st('estirar-dorsal-pared', 'One Arm Against Wall', [
    for (final (x, l) in const [(.02, 6.0), (.20, 22.0)])
      Pose(hip: V(x, .90, 0), lean: l, nod: -6, arm: _to(.62, 1.66, .16, pole: const V(.3, -.6, .8), hand: Hand.fist), armL: _hips, leg: const Leg.foot(V(-.08, 0, .14), out: 6), legL: const Leg.foot(V(.22, 0, .14), out: 6)),
  ], m: 'lats;shoulders,triceps', az: 20, el: 8, props: (s, b, t) => wall(s, .68)),
  _st('colgar-una-mano', 'One Handed Hang', [
    for (final (y, sh) in const [(.945, .02), (.87, .07)])
      Pose(hip: V(0, y, 0), shrug: sh, side: -4, arm: const Arm.to(V(.02, 1.985, .12), pole: V(0, -1, 1), thumb: pro), armL: _relax, leg: const Leg.foot(V(.04, 0, .12), out: 8)),
  ], m: 'lats;shoulders,forearms', az: 62, el: 6, props: (s, b, t) => pullBar(s, y: 1.985, half: .55)),
  _st('estirar-dorsal-sentado', 'Overhead Lat', [
    _sit(0, arm: const Arm(170, 30, 20, hand: Hand.open), armL: _relax, leg: const Leg.foot(V(.40, 0, .10), out: 30, pole: V(.2, .5, 1))),
    _sit(0, side: -16, arm: const Arm(176, 30, 146, hand: Hand.open), armL: _relax, leg: const Leg.foot(V(.40, 0, .10), out: 30, pole: V(.2, .5, 1))),
  ], m: 'lats;triceps', az: 66, el: 16),
  _st('estirar-lado-suelo', 'Side-Lying Floor Stretch', [
    for (final (a, sd) in const [(96.0, 0.0), (184.0, 10.0)])
      _side(hipY: .20, tilt: 84, side: sd, armL: Arm(a, 40, 6, hand: Hand.open), leg: const Leg(2, 0, 4), legL: const Leg(60, 0, 90)),
  ], m: 'lats;obliques', az: 74, el: 24, props: _matZ),
  // ---- cuello ----
  _st('estirar-menton-pecho', 'Chin To Chest Stretch', [
    for (final (n, k) in const [(0.0, 0.0), (46.0, 14.0)])
      _sit(0, bend: k, nod: n, arm: _behind, leg: const Leg.foot(V(.40, 0, .10), out: 30, pole: V(.2, .5, 1))),
  ], m: 'neck;traps', az: 16, el: 8, from: .1),
  _st('cuello-isometrico-frente', 'Isometric Neck Exercise - Front And Back', [
    for (final (n, x) in const [(8.0, .145), (-8.0, .125)]) stand(Arm.to(V(x, 1.66, .045), pole: const V(.1, -.6, 1), hand: Hand.open, thumb: const V(0, 0, -1)), nod: n),
  ], m: 'neck', az: 44, el: 6, props: null, from: .95),
  _st('cuello-isometrico-lado', 'Isometric Neck Exercise - Sides', [
    for (final (c, z) in const [(0.0, .125), (-16.0, .085)])
      stand(_relax, l: Arm.to(V(.0, 1.68, z), pole: const V(.1, -.6, 1), hand: Hand.open, thumb: const V(1, 0, 0))).copy(cock: c),
  ], m: 'neck', az: 76, el: 6, props: null, from: .95),
  _st('cuello-disco-abajo', 'Lying Face Down Plate Neck Resistance', [
    for (final n in const [42.0, -30.0])
      Pose(hip: const V(-.22, .56, 0), lean: 90, nod: n, arm: const Arm.to(V(-.02, .33, .08), chest: true, pole: V(.1, 0, 1)), leg: const Leg(0, 0, 4, ankle: 150)),
  ], m: 'neck;traps', az: 14, el: 12, props: (s, b, t) {
    bench(s, x0: -1.05, x1: .24, y: .44, hz: .15);
    plate(s, b.head.o - b.head.x * .15, b.head.x, r: .12);
  }),
  _st('cuello-disco-arriba', 'Lying Face Up Plate Neck Resistance', [
    for (final n in const [-30.0, 40.0])
      Pose(hip: const V(.24, .56, 0), lean: -90, nod: n, arm: const Arm.to(V(.19, .34, .09), chest: true, pole: V(.1, -.2, 1), hand: Hand.open), leg: const Leg.foot(V(.70, 0, .20), out: 10)),
  ], m: 'neck', az: 16, el: 14, props: (s, b, t) {
    bench(s, x0: -.22, x1: .56, y: .46, hz: .15);
    plate(s, b.head.o + b.head.x * .14, b.head.x, r: .12);
  }),
  _st('rodillo-cuello', 'Neck-SMR', [
    for (final dy in const [-.035, .035]) stand(Arm.to(V(-.11, 1.535 + dy, .17), pole: const V(.3, -.2, 1), thumb: const V(0, 0, -1)), nod: 10),
  ], m: 'neck;traps', az: -58, el: 8, from: .95, props: (s, b, t) => _foam(s, b.mid + const V(-.01, 0, 0), r: .045, len: .22)),
  _st('cuello-arnes', 'Seated Head Harness Neck Resistance', [
    for (final (n, l) in const [(40.0, 30.0), (-26.0, 24.0)])
      Pose(hip: const V(0, .55, 0), lean: l, nod: n, arm: _to(.34, .66, .18, pole: const V(-.4, -.4, 1)), leg: const Leg.foot(V(.34, 0, .28), out: 22)),
  ], m: 'neck;traps', az: 24, props: (s, b, t) {
    seatBench(s);
    final h = b.head;
    s.prop(() => s.torus(h.o + h.y * .035, h.y, .098, .012, m: Mats.grip));
    final c = V(h.o.x + .10, h.o.y - .42, 0);
    for (final k in const [-1.0, 1.0]) {
      chain(s, h.p(0, .035, .10 * k), c + up * .12);
    }
    plate(s, c, const V(1, 0, 0), r: .12);
  }),
  _st('estirar-cuello-lado', 'Side Neck Stretch', [
    stand(_relax),
    stand(const Arm.to(V(.02, 1.71, -.06), pole: V(-.2, -.1, 1), hand: Hand.open, thumb: V(1, 0, 0)), l: _relax).copy(cock: 30),
  ], m: 'neck;traps', az: 78, el: 6, props: null, from: .95),
  // ---- abductores ----
  _st('estirar-it-banda', 'IT Band and Glute Stretch', [
    for (final (e, pl) in const [(56.0, 4.0), (64.0, -48.0)])
      _sup(arm: _to(-.20, .38, -.08, pole: const V(-.2, -.2, 1), hand: Hand.fist), armL: const Arm(90, 90, 4, hand: Hand.flat), leg: Leg(e, pl, 3, ankle: 92), legL: _flat, twist: -pl * .2),
  ], m: 'abductors;glutes', az: 52, el: 34, props: (s, b, t) {
    _mat(s, b, t);
    _strapTo(s, b, _sole(b), both: false);
  }),
  _st('rodillo-it', 'Iliotibial Tract-SMR', [
    for (final y in const [.22, .27])
      _side(hipY: y, tilt: 80, arm: const Arm(46, -10, 90, hand: Hand.fist), armL: const Arm(30, -30, 80, hand: Hand.open), leg: const Leg(0, 0, 4), legL: const Leg(62, 0, 86)),
  ], m: 'abductors;quadriceps', az: 74, el: 20, props: (s, b, t) {
    _matZ(s, b, t);
    final a = b.leg[1]!;
    final p = V.lerp(a.a, a.b, .55);
    _foam(s, V(p.x, .075, p.z), axis: const V(1, 0, 0), len: .18);
  }),
  _st('estirar-cruce-acostado', 'Lying Crossover', () {
    Pose p(double e, double pl) => _sup(arm: const Arm(90, 90, 4, hand: Hand.flat), leg: _flat, legL: Leg(e, pl, 96), twist: -pl * .25);
    return [p(40, 2), p(86, -54)];
  }(), m: 'abductors;glutes,lower back', az: 54, el: 34),
  // ---- antebrazo ----
  _st('estirar-antebrazo-rodillas', 'Kneeling Forearm Stretch', [
    for (final (x, y, e) in const [(.0, .49, 80.0), (-.28, .40, 120.0)])
      Pose(hip: V(x, y, 0), lean: 80, nod: -10, arm: _floor(.44, .17, fingers: const V(-1, 0, 0), pole: const V(.4, 0, 1)), leg: Leg(e, 3, e + 10, ankle: 170)),
  ], m: 'forearms', az: 30, el: 18),
  Fig('circulos-munecas', 'Wrist Circles', az: 56, el: 8, m: 'forearms', key: .25, from: .5, cycle: (t) {
    final a = 2 * math.pi * t;
    final q = V(0, .045 * math.sin(a), .045 * math.cos(a));
    Arm arm(V d) => Arm.to(V(.02, 1.42, .72) + d, pole: const V(0, -1, .2), thumb: const V(1, 0, 0), wrist: 30 * math.sin(a));
    return stand(arm(q));
  }),
  // ---- espalda media ----
  _st('giro-tronco-de-pie', 'Middle Back Stretch', [
    for (final q in const [46.0, 0.0, -46.0]) stand(_hips, twist: q, turn: q * .4),
  ], m: 'middle back;obliques', az: 62, el: 8, props: null, key: 0),
  _st('rodillo-romboides', 'Rhomboids-SMR', [
    for (final x in const [-.06, .08])
      _sup(hip: V(x, .14, 0), lean: -104, arm: const Arm.to(V(.16, -.04, -.10), chest: true, pole: V(.3, -1, .6), hand: Hand.open), leg: _bent, nod: 16),
  ], m: 'middle back;traps', az: 18, props: (s, b, t) {
    _mat(s, b, t);
    _foam(s, const V(-.38, .075, 0));
  }),
  _st('giro-columna-silla', 'Spinal Stretch', [
    for (final q in const [0.0, 56.0]) sitting(_behind, twist: q, turn: q * .3, nod: 16),
  ], m: 'middle back;obliques,neck', az: 66, el: 10, props: (s, b, t) => _chair(s)),
  _st('estirar-espalda-alta', 'Upper Back Stretch', [
    stand(const Arm.to(V(.30, 1.30, .02), pole: V(0, -.6, 1), hand: Hand.open)),
    stand(const Arm.to(V(.54, 1.30, .02), pole: V(0, -.3, 1), hand: Hand.open), bend: 24, nod: 20, reach: .06),
  ], m: 'middle back;traps,shoulders', az: 24, el: 8, props: null, from: .5),
  // ---- tríceps ----
  _st('estirar-triceps-sentado', 'Overhead Triceps', [
    _sit(0, arm: const Arm(166, 14, 30, hand: Hand.open), armL: _relax, leg: const Leg.foot(V(.40, 0, .10), out: 30, pole: V(.2, .5, 1))),
    _sit(0, arm: const Arm(178, 14, 148, hand: Hand.open), armL: const Arm.to(V(-.04, .46, .02), chest: true, pole: V(.5, 0, 1), hand: Hand.open), leg: const Leg.foot(V(.40, 0, .10), out: 30, pole: V(.2, .5, 1))),
  ], m: 'triceps;lats', az: 40, el: 14),
  _st('estirar-triceps-cruzado', 'Tricep Side Stretch', [
    stand(const Arm(92, 20, 4, hand: Hand.open), l: _relax),
    stand(const Arm(100, -42, 50, hand: Hand.open), l: const Arm.to(V(.27, 1.40, .0), pole: V(-.2, -1, .6))),
  ], m: 'triceps;shoulders', az: 70, el: 8, props: null, from: .5),
  _st('estirar-triceps', 'Triceps Stretch', [
    stand(const Arm(168, 20, 40, hand: Hand.open), l: _relax),
    stand(const Arm(172, 20, 150, hand: Hand.open), l: const Arm.to(V(-.05, 1.80, -.03), pole: V(.4, .2, 1))),
  ], m: 'triceps;shoulders', az: -54, el: 10, props: null, from: .5),
  // ---- abdomen ----
  _st('estirar-sentado-arriba', 'Seated Overhead Stretch', [
    for (final (a, sd) in const [(40.0, 0.0), (192.0, 30.0)])
      _sit(0, side: sd, arm: _floor(.02, .36, fingers: const V(0, 0, 1), pole: const V(-.5, 0, 1)), armL: Arm(a, 90, 10, hand: Hand.open), leg: const Leg.foot(V(.34, 0, .04), out: 72, pole: V(0, .15, 1))),
  ], m: 'abdominals;obliques,lats', az: 74, el: 12),
];

