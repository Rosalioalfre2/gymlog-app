// Abdomen y lumbares: en el suelo, declinado, polea, colgado, plancha, de pie y extensiones.
import 'dart:math' as math;
import 'sdf.dart';
import 'body.dart';
import 'props.dart';
import 'fig.dart';
import 'figs_empuje.dart';
import 'figs_hombro.dart';
import 'figs_piernas.dart';
import 'figs_piernas3.dart';
import 'figs_triceps.dart';

const _abs = 'abdominals', _obl = 'obliques,abdominals', _low = 'lower back;glutes,hamstrings';
const _behind = Arm.to(V(-.06, .22, .09), chest: true, pole: V(.2, 0, 1), hand: Hand.open);
const _crossed = Arm.to(V(.15, -.06, -.07), chest: true, pole: V(.2, -1, .8), hand: Hand.open);
const _atChest = Arm.to(V(.17, -.09, .11), chest: true, pole: V(.1, -1, .9));
const _overhead = Arm(170, 6, 6, hand: Hand.open);
const _sky = Arm(90, 4, 4, hand: Hand.open);
const _side = Arm(16, 70, 6, hand: Hand.flat);
const _table = Leg(90, 0, 90);
const _bent = Leg.foot(V(.46, 0, .15), out: 6, pole: V(.2, 1, .1));
const _flat = Leg(2, 0, 2, ankle: 110);

/// Acostado boca arriba con la cabeza hacia -x.
Pose _sup(Arm a, {Arm? l, double bend = 0, double twist = 0, double side = 0, double nod = 4, double lean = -90, V hip = const V(0, .11, 0), Leg leg = _bent, Leg? legL}) =>
    Pose(hip: hip, lean: lean, bend: bend, twist: twist, side: side, nod: nod, arm: a, armL: l, leg: leg, legL: legL);

void _mat(Scene s, Body b, double t) => floorMat(s, x0: -.96, x1: .94);

/// Disco sujeto contra el pecho (o en las manos si están lejos).
void _plateHeld(Scene s, Body b) => plate(s, b.mid + b.chest.x * .03, b.chest.x, r: .14);

void _matZ(Scene s, Body b, double t) => s.prop(() => s.box(world.at(const V(0, .004, -.05)), .34, .008, .95, .006, m: Mats.mat));

Fig _core(String id, String names, List<Pose> poses, {String m = _abs, double az = 24, double el = 14, double key = 1, Props? props = _mat, double from = -1}) =>
    Fig(id, names, az: az, el: el, m: m, key: key, from: from, poses: poses, props: props);

// ---- declinado ----
Pose _dec(Arm a, {Arm? l, double lean = -105, double bend = 0, double twist = 0}) =>
    onDecline(a, l: l).copy(lean: lean, bend: bend, twist: twist);

// ---- balón ----
void _swissBall(Scene s, V c, [double r = .27]) => ballAt(s, c, r);

// ---- colgado ----
Arm _bar(double z, V thumb, {double y = 2.25}) => Arm.to(V(0, y, z), pole: const V(.15, -1, .9), thumb: thumb);
Pose _hang(Leg leg, {Leg? legL, double lean = 0, double y = 1.175, double x = 0, double bend = 0, double z = .27, V thumb = pro}) =>
    Pose(hip: V(x, y, 0), lean: lean, bend: bend, nod: -4, arm: _bar(z, thumb), leg: leg, legL: legL);
void _barProp(Scene s, Body b, double t) => pullBar(s, half: .62);

// ---- polea ----
Pose _kneel(Arm a, {double lean = 8, double bend = 0, double twist = 0}) =>
    Pose(hip: const V(-.06, .52, 0), lean: lean, bend: bend, twist: twist, nod: 8, arm: a, leg: Leg(lean + 2, 3, 92, ankle: 170));
const _ropeHead = Arm.to(V(.10, .07, .08), chest: true, pole: V(.3, -1, .8), thumb: V(0, 1, 0));
void _ropeTo(Scene s, Body b, double t, V pulley, {double h = 2.05, double out = .14}) {
  final k = b.mid + (pulley - b.mid).unit * out;
  ropeGrip(s, b, k);
  tower(s, pulley, k, h: h, lift: .2 * t);
}

/// Agarre de una o dos manos a un cable que viene de [p].
void _handleTo(Scene s, Body b, double t, V p, {double h = 2.05, V? face}) {
  final g = b.grip[1]!, q = b.grip[-1]!;
  final c = V.lerp(g.c, q.c, .5);
  final k = c + (p - c).unit * .12;
  s.prop(() {
    s.cone(g.c - g.axis * .06, g.c + g.axis * .06, .0145, .0145, m: Mats.grip);
    s.cone(g.c, k, .008, .008, m: Mats.steel);
    s.cone(q.c, k, .008, .008, m: Mats.steel);
  });
  tower(s, p, k, h: h, lift: .2 * t, face: face);
}

/// De lado a la torre (a su izquierda) con las dos manos en el agarre en [c].
Pose _twoHands(V c, {double twist = 0, double lean = 0, double y = .93, double side = 0, double spread = .24}) => Pose(
    hip: V(0, y, 0),
    lean: lean,
    twist: twist,
    side: side,
    turn: twist * .3,
    arm: Arm.to(c + const V(0, 0, .035), pole: const V(-.4, -.6, .8), thumb: const V(.4, 1, 0)),
    armL: Arm.to(V(c.x, c.y - .02, .035 - c.z), pole: const V(-.4, -.6, .8), thumb: const V(.4, 1, 0)),
    leg: Leg.foot(V(0, 0, spread), out: 16));

// ---- plancha ----
const _forearm = Arm.to(V(.80, .034, .15), pole: V(-.15, -1, .3), thumb: V(0, 0, -1));

/// Plancha lateral sobre el antebrazo derecho, de frente a la cámara.
Pose _sidePlank(double tilt, double hipY, {double side = 0, Arm top = const Arm(8, 90, 8, hand: Hand.open), Leg leg = const Leg(0, 0, 0, ankle: 90)}) =>
    Pose(hip: V(0, hipY, 0), tilt: tilt, side: side, arm: const Arm.to(V(.26, .034, .50), pole: V(-.3, -1, .1), thumb: V(0, 1, 0)), armL: top, leg: leg);

/// De rodillas rodando hacia el frente: manos en [x].
Pose _rollout(double x, double lean, V hip, {double y = .12}) => Pose(
    hip: hip,
    lean: lean,
    nod: -16,
    arm: Arm.to(V(x, y, .12), pole: const V(-.4, .2, 1), thumb: pro),
    leg: const Leg.foot(V(-.66, .06, .11), heel: 84, out: 0, pole: V(1, -.6, 0)));
void _wheel(Scene s, Body b) {
  final c = b.mid;
  s.prop(() {
    s.cyl(c - const V(0, 0, .035), c + const V(0, 0, .035), .10, rd: .02, m: Mats.iron);
    s.cyl(c - const V(0, 0, .19), c + const V(0, 0, .19), .0155, m: Mats.grip);
  });
}

// ---- de pie ----
const _wide = Leg.foot(V(0, 0, .26), out: 18);
Arm _up(double plane) => Arm(174, plane, 4, world: true, hand: Hand.open);

/// Pesa en la mano derecha arriba; la izquierda baja hacia el pie.
Pose _windmill(double q, {double deep = 62, Arm? low}) => Pose(
    hip: V(0, .93 - .02 * q, .09 * q),
    lean: 18 * q,
    side: -deep * q,
    nod: -6,
    turn: -20 * q,
    arm: const Arm(180, 90, 2, world: true),
    armL: low ?? const Arm(6, 80, 4, world: true, hand: Hand.open),
    leg: _wide);

void _hammer(Scene s, Body b, V head) {
  final m = b.mid;
  final d = (head - m).unit;
  rod(s, m - d * .10, head, .018, m: Mats.wood);
  s.prop(() => s.cyl(head - const V(0, 0, .09), head + const V(0, 0, .09), .062, rd: .012, m: Mats.iron));
}

void _tire(Scene s, V c) => s.prop(() {
      s.torus(c, up, .28, .09, m: Mats.iron);
    });

// ---- banco de hiperextensiones ----
void _roman(Scene s) {
  s.prop(() {
    const c = V(-.02, .73, 0);
    s.box(F(c, const V(.707, .707, 0), const V(-.707, .707, 0), const V(0, 0, 1)), .12, .045, .19, .034);
    s.cone(const V(-.02, .70, 0), const V(.02, .04, 0), .030, .030, m: Mats.frame);
    s.cone(const V(-.04, .66, 0), const V(-.66, .16, 0), .028, .028, m: Mats.frame);
    s.cone(const V(-.72, .04, 0), const V(.34, .04, 0), .030, .030, m: Mats.frame);
    s.box(F(const V(-.71, .10, 0), const V(-.707, .707, 0), const V(.707, .707, 0), const V(0, 0, 1)), .10, .022, .20, .012);
    s.cone(const V(-.72, .04, 0), const V(-.70, .10, 0), .026, .026, m: Mats.frame);
  });
  roller(s, const V(-.60, .33, 0), half: .20, r: .045);
}

Pose _ext(double lean, {Arm arm = _crossed}) => Pose(hip: const V(0, .86, 0), lean: lean, nod: -8, arm: arm, leg: Leg(lean - 45, 0, 4, ankle: 92));

/// Boca abajo en el suelo, cabeza hacia +x.
Pose _prone(Arm a, {double bend = 0, double nod = 0, Leg leg = const Leg(0, 0, 0, ankle: 150)}) =>
    Pose(hip: const V(-.08, .115, 0), lean: 90, bend: bend, nod: nod, arm: a, leg: leg);

final core = <Fig>[
  // ---- suelo ----
  _core('abdominal', 'Crunches', [_sup(_behind), _sup(_behind, bend: 42, nod: 16)]),
  _core('abdominal-manos-arriba', 'Crunch - Hands Overhead', [_sup(_overhead), _sup(_overhead, bend: 40, nod: 14)]),
  _core('abdominal-cruzado', 'Cross-Body Crunch', [
    _sup(_behind, bend: 36, twist: -36, legL: const Leg(112, -10, 112)), _sup(_behind), _sup(_behind, bend: 36, twist: 36, leg: const Leg(112, -10, 112), legL: _bent),
  ], m: _obl, key: 0),
  _core('codo-rodilla', 'Elbow to Knee', [
    _sup(_behind, leg: const Leg(62, 30, 96, rot: 70), legL: _bent), _sup(_behind, bend: 38, twist: 32, leg: const Leg(72, 24, 100, rot: 70), legL: _bent),
  ], m: _obl),
  _core('abdominal-oblicuo-mano', 'Oblique Crunches', [_sup(_behind, l: flatDown), _sup(_behind, l: flatDown, bend: 36, twist: -36, nod: 12)], m: _obl),
  _core('abdominal-oblicuo-lado', 'Oblique Crunches - On The Floor', [
    for (final (q, nod) in const [(0.0, 0.0), (-46.0, 6.0)])
      Pose(hip: const V(0, .19, 0), tilt: 86, side: q, nod: nod, arm: const Arm(60, -20, 80, hand: Hand.open), armL: _behind, leg: const Leg(34, 0, 62)),
  ], m: _obl, az: 78, el: 30, props: _matZ),
  _core('abdominal-bicicleta', 'Air Bike', [
    _sup(_behind, bend: 36, twist: -34, leg: const Leg(36, 0, 6), legL: const Leg(112, -6, 122)),
    _sup(_behind, bend: 30, leg: const Leg(76, 0, 70), legL: const Leg(76, 0, 70)),
    _sup(_behind, bend: 36, twist: 34, leg: const Leg(112, -6, 122), legL: const Leg(36, 0, 6)),
  ], m: _obl, key: 0),
  _core('tocar-talones', 'Alternate Heel Touchers', [
    for (final (q, k) in const [(-30.0, 26.0), (0.0, 20.0), (30.0, 26.0)])
      _sup(const Arm(12, 50, 6, hand: Hand.open), bend: k, side: q, nod: 14, leg: const Leg.foot(V(.34, 0, .24), out: 8, pole: V(.2, 1, .2))),
  ], m: _obl, az: 34, el: 40, key: 0),
  _core('abdominal-completo', 'Sit-Up|Janda Sit-Up', [_sup(_crossed), _sup(_crossed, lean: -22, bend: 24, nod: 10)]),
  _core('abdominal-tres-cuartos', '3/4 Sit-Up', [_sup(_behind), _sup(_behind, lean: -40, bend: 24, nod: 10)]),
  _core('abdominal-rana', 'Frog Sit-Ups', [
    for (final p in [_sup(_behind), _sup(_behind, bend: 42, lean: -76, nod: 12)]) p.copy(leg: const Leg.foot(V(.42, 0, .035), out: 74, pole: V(0, .22, 1))),
  ], el: 26),
  _core('abdominal-peso', 'Weighted Crunches', [_sup(_atChest), _sup(_atChest, bend: 42, nod: 16)], props: (s, b, t) {
    _mat(s, b, t);
    _plateHeld(s, b);
  }),
  _core('otis-up', 'Otis-Up', [
    _sup(_atChest), _sup(_atChest, lean: -26, bend: 18), _sup(const Arm.to(V(.08, .50, .15), chest: true, pole: V(0, -.3, 1)), lean: -24, bend: 10),
  ], props: (s, b, t) {
    _mat(s, b, t);
    _plateHeld(s, b);
  }),
  _core('abdominal-cocoon', 'Cocoons', [
    _sup(_overhead, leg: _flat), _sup(const Arm(72, 14, 10, hand: Hand.open), bend: 36, lean: -100, hip: const V(-.02, .16, 0), leg: const Leg(120, 0, 126), nod: 12),
  ]),
  _core('bicho-muerto', 'Dead Bug', [
    _sup(_overhead, l: _sky, leg: _table, legL: const Leg(14, 0, 8)),
    _sup(_sky, leg: _table, legL: _table),
    _sup(_sky, l: _overhead, leg: const Leg(14, 0, 8), legL: _table),
  ], key: 0),
  _core('navaja', 'Jackknife Sit-Up', [
    _sup(_overhead, leg: _flat), _sup(const Arm(106, 6, 6, hand: Hand.open), lean: -52, bend: 16, leg: const Leg(92, 0, 4, ankle: 110), nod: 6),
  ]),
  _core('tocar-pies', 'Toe Touchers', [
    _sup(const Arm(96, 6, 2, hand: Hand.open), leg: const Leg(90, 0, 4)), _sup(const Arm(112, 6, 2, hand: Hand.open), bend: 46, nod: 14, leg: const Leg(92, 0, 4)),
  ]),
  _core('abdominal-recogido', 'Tuck Crunch', [
    for (final (k, n) in const [(0.0, 4.0), (42.0, 16.0)]) _sup(_side, bend: k, nod: n, leg: const Leg(104, -7, 112)),
  ]),
  _core('abdominal-invertido', 'Reverse Crunch|Bent-Knee Hip Raise', [
    _sup(flatDown, leg: const Leg(78, 0, 92)), _sup(flatDown, lean: -116, hip: const V(-.08, .26, 0), leg: const Leg(128, 0, 108), nod: 22),
  ]),
  _core('bottoms-up', 'Bottoms Up', [
    _sup(flatDown, leg: _flat), _sup(flatDown, leg: const Leg(108, 0, 118)), _sup(flatDown, lean: -114, hip: const V(-.04, .28, 0), leg: const Leg(116, 0, 4), nod: 22),
  ]),
  _core('recogida-piernas', 'Leg Pull-In', [_sup(flatDown, leg: const Leg(14, 0, 8)), _sup(flatDown, leg: const Leg(112, 0, 122))]),
  _core('tijeras', 'Scissor Kick', [
    _sup(flatDown, leg: const Leg(40, 0, 4), legL: const Leg(10, 0, 4)), _sup(flatDown, leg: const Leg(10, 0, 4), legL: const Leg(40, 0, 4)),
  ], el: 10, az: 14),
  _core('elevacion-piernas-banco', 'Flat Bench Lying Leg Raise', [
    for (final e in const [2.0, 92.0])
      _sup(const Arm.to(V(-.72, .46, .16), pole: V(0, 1, .6), thumb: V(0, 0, -1)), hip: const V(.10, .54, 0), leg: Leg(e, 0, 4)),
  ], props: (s, b, t) => bench(s, x0: -.86, x1: .20)),
  _core('recogida-piernas-banco', 'Flat Bench Leg Pull-In', [
    for (final (e, k) in const [(8.0, 6.0), (116.0, 124.0)])
      _sup(const Arm.to(V(-.72, .46, .16), pole: V(0, 1, .6), thumb: V(0, 0, -1)), hip: const V(.10, .54, 0), leg: Leg(e, 0, k)),
  ], props: (s, b, t) => bench(s, x0: -.86, x1: .20)),
  _core('recogida-sentado', 'Seated Flat Bench Leg Pull-In|Seated Leg Tucks', [
    for (final (l, e, k) in const [(-44.0, 36.0, 8.0), (-30.0, 92.0, 118.0)])
      Pose(hip: const V(0, .55, 0), lean: l, nod: 22, arm: const Arm.to(V(-.14, .43, .21), pole: V(-1, .2, .5), thumb: V(1, 0, 0)), leg: Leg(e, 0, k)),
  ], props: (s, b, t) => bench(s, x0: -.62, x1: .14, hz: .18), az: 14),
  _core('giro-ruso', 'Russian Twist', [
    for (final z in const [.34, 0.0, -.34])
      Pose(
          hip: const V(0, .12, 0),
          lean: -40,
          nod: 14,
          bend: 10,
          twist: 90 * z,
          arm: Arm.to(V(.02, .46, z + .035), pole: const V(.1, -.6, 1), thumb: const V(0, 1, 0)),
          armL: Arm.to(V(.02, .46, .035 - z), pole: const V(.1, -.6, 1), thumb: const V(0, 1, 0)),
          leg: _bent),
  ], m: _obl, az: 56, el: 22, key: 0),
  _core('giro-disco', 'Plate Twist', [
    for (final z in const [.34, 0.0, -.34])
      Pose(
          hip: const V(0, .12, 0),
          lean: -28,
          nod: 8,
          bend: 10,
          twist: 90 * z,
          arm: Arm.to(V(.12, .44, z + .15), pole: const V(.1, -.6, 1), thumb: const V(1, 0, 0)),
          armL: Arm.to(V(.12, .44, .15 - z), pole: const V(.1, -.6, 1), thumb: const V(1, 0, 0)),
          leg: const Leg.foot(V(.82, 0, .14), out: 8, pole: V(0, 1, 0))),
  ], m: _obl, az: 56, el: 22, key: 0, props: (s, b, t) {
    _mat(s, b, t);
    plate(s, b.mid, const V(1, 0, 0), r: .16);
  }),
  _core('giro-barra-sentado', 'Seated Barbell Twist', [
    for (final q in const [50.0, 0.0, -50.0]) sitting(onBack, twist: q, turn: q * .25),
  ], m: _obl, az: 66, key: 0, props: (s, b, t) {
    seatBench(s);
    bar(s, b, r: .12, half: .62);
  }),
  // ---- declinado ----
  _core('abdominal-declinado', 'Decline Crunch', [_dec(_behind), _dec(_behind, lean: -74, bend: 36)], props: (s, b, t) => decBench(s)),
  _core('abdominal-declinado-oblicuo', 'Decline Oblique Crunch', [
    _dec(_behind, l: const Arm(20, 20, 70, hand: Hand.open)), _dec(_behind, l: const Arm(20, 20, 70, hand: Hand.open), lean: -66, bend: 30, twist: -38),
  ], m: _obl, az: 34, props: (s, b, t) => decBench(s)),
  _core('press-abdominal', 'Press Sit-Up', [
    _dec(_atChest), _dec(_atChest, lean: -46, bend: 16), _dec(const Arm.to(V(.10, .50, .22), chest: true, pole: V(0, -.3, 1), thumb: pro), lean: -44, bend: 8),
  ], props: (s, b, t) {
    decBench(s);
    bar(s, b, r: .12, half: .54);
  }),
  _core('abdominal-banda-declinado', 'Weighted Sit-Ups - With Bands', [
    _dec(const Arm.to(V(.14, .02, .20), chest: true, pole: V(.1, -1, .9))), _dec(const Arm.to(V(.14, .02, .20), chest: true, pole: V(.1, -1, .9)), lean: -44, bend: 18),
  ], props: (s, b, t) {
    decBench(s);
    for (final k in const [1, -1]) {
      band(s, V(-.30, .10, .24 * k), b.grip[k]!.c);
    }
  }),
  _core('abdominal-invertido-declinado', 'Decline Reverse Crunch', [
    for (final (l, h, e, k) in const [(-66.0, V(0, .50, 0), 30.0, 46.0), (-88.0, V(-.04, .62, 0), 116.0, 108.0)])
      Pose(hip: h, lean: l, nod: 14, arm: const Arm.to(V(-.64, .80, .17), pole: V(.3, -.3, 1), thumb: V(0, 0, -1)), leg: Leg(e, 0, k)),
  ], props: (s, b, t) {
    inclineBench(s, const V(.02, .43, 0), 24, len: .92, seatLen: 0);
  }),
  // ---- balón ----
  _core('abdominales-piernas-balon', 'Crunch - Legs On Exercise Ball', [_sup(_behind, leg: _table), _sup(_behind, leg: _table, bend: 40, nod: 14)], props: (s, b, t) {
    _mat(s, b, t);
    _swissBall(s, const V(.34, .24, 0), .235);
  }),
  _core('abdominal-balon', 'Exercise Ball Crunch', [
    for (final (l, k, n) in const [(-102.0, -8.0, 6.0), (-72.0, 30.0, 14.0)])
      Pose(hip: const V(.10, .57, 0), lean: l, bend: k, nod: n, arm: _behind, leg: const Leg.foot(V(.50, 0, .18), out: 10)),
  ], props: (s, b, t) => _swissBall(s, const V(-.22, .27, 0))),
  _core('recogida-balon', 'Exercise Ball Pull-In', [
    Pose(hip: const V(-.18, .56, 0), lean: 88, nod: -16, arm: palm(.34, 0, .19), leg: const Leg(-2, 0, 2, ankle: 170)),
    Pose(hip: const V(-.14, .72, 0), lean: 106, nod: -26, arm: palm(.34, 0, .19), leg: const Leg(121, 0, 130, ankle: 170)),
  ], az: 18, props: (s, b, t) {
    final a = b.leg[1]!.c, r = (a.y - .04) / 2;
    _swissBall(s, V(a.x + .02, r, 0), r);
  }),
  _core('flexion-balon-lateral', 'Weighted Ball Side Bend', [
    for (final q in const [20.0, -28.0])
      Pose(hip: const V(.04, .47, 0), tilt: 62, side: q, arm: const Arm(16, 90, 50, hand: Hand.open), armL: _atChest, leg: const Leg(0, 0, 4, ankle: 90)),
  ], m: _obl, az: 78, el: 12, props: (s, b, t) {
    _swissBall(s, const V(0, .24, .10), .24);
    plate(s, b.grip[-1]!.c, const V(1, 0, 0), r: .12);
  }),
  // ---- polea ----
  _core('abdominal-polea', 'Cable Crunch|Rope Crunch', [_kneel(_ropeHead, lean: 14), _kneel(_ropeHead, lean: 58, bend: 34)], az: 28, props: (s, b, t) {
    floorMat(s, x0: -.55, x1: .35);
    _ropeTo(s, b, t, const V(.62, 2.02, 0));
  }),
  _core('abdominal-polea-giro', 'Kneeling Cable Crunch With Alternating Oblique Twists', [
    _kneel(_ropeHead, lean: 52, bend: 30, twist: -34), _kneel(_ropeHead, lean: 14), _kneel(_ropeHead, lean: 52, bend: 30, twist: 34),
  ], m: _obl, az: 48, key: 0, props: (s, b, t) {
    floorMat(s, x0: -.55, x1: .35);
    _ropeTo(s, b, (t - .5).abs() * 2, const V(.62, 2.02, 0));
  }),
  _core('abdominal-polea-de-pie', 'Standing Rope Crunch', [
    for (final (l, k) in const [(2.0, 0.0), (36.0, 34.0)])
      stand(const Arm.to(V(.15, .02, .12), chest: true, pole: V(.3, -1, .6), thumb: V(0, 1, 0)), lean: l, bend: k, x: .05),
  ], az: 26, props: (s, b, t) => _ropeTo(s, b, t, const V(-.62, 1.98, 0), out: .18)),
  _core('abdominal-polea-sentado', 'Cable Seated Crunch', [
    sitting(const Arm.to(V(.15, .02, .12), chest: true, pole: V(.3, -1, .6), thumb: V(0, 1, 0)), lean: -4),
    sitting(const Arm.to(V(.15, .02, .12), chest: true, pole: V(.3, -1, .6), thumb: V(0, 1, 0)), lean: 22, bend: 36),
  ], az: 26, props: (s, b, t) {
    seatBench(s);
    _ropeTo(s, b, t, const V(-.66, 1.80, 0), h: 1.9, out: .18);
  }),
  _core('elevacion-cadera-polea', 'Cable Reverse Crunch', [
    _sup(flatDown, leg: const Leg(52, 0, 66)), _sup(flatDown, lean: -108, hip: const V(-.04, .20, 0), leg: const Leg(122, 0, 112), nod: 20),
  ], props: (s, b, t) {
    _mat(s, b, t);
    const p = V(1.12, .16, 0);
    for (final k in const [1, -1]) {
      ankleStrap(s, b.leg[k]!, p, steel: true);
    }
    tower(s, p, null, h: 1.3);
  }),
  _core('giro-ruso-polea', 'Cable Russian Twists', [
    for (final z in const [.42, 0.0, -.42])
      Pose(
          hip: const V(.08, .56, 0),
          lean: -66,
          nod: 30,
          twist: 80 * z,
          arm: Arm.to(V(-.26, 1.16, z + .035), pole: const V(0, -.6, 1), thumb: const V(0, 1, 0)),
          armL: Arm.to(V(-.26, 1.16, .035 - z), pole: const V(0, -.6, 1), thumb: const V(0, 1, 0)),
          leg: const Leg.foot(V(.50, 0, .20), out: 12)),
  ], m: _obl, az: 62, key: 0, props: (s, b, t) {
    _swissBall(s, const V(-.16, .27, 0));
    _handleTo(s, b, t, const V(-.28, .90, -1.25), h: 1.5);
  }),
  _core('llave-judo', 'Cable Judo Flip', [
    _twoHands(const V(.14, .86, -.40), twist: -40, lean: 14, y: .86, spread: .30),
    _twoHands(const V(.34, 1.42, -.02), y: .92, spread: .30),
    _twoHands(const V(.20, 1.30, .42), twist: 44, lean: 10, y: .90, spread: .30),
  ], m: _obl, az: 68, props: (s, b, t) => _handleTo(s, b, t, const V(0, .14, -1.25), h: 1.3)),
  _core('lenador', 'Standing Cable Wood Chop', [
    _twoHands(const V(.20, 1.62, -.40), twist: -38, spread: .28),
    _twoHands(const V(.42, 1.14, 0), y: .91, spread: .28),
    _twoHands(const V(.22, .80, .36), twist: 40, lean: 20, y: .86, spread: .28),
  ], m: _obl, az: 68, props: (s, b, t) => _handleTo(s, b, t, const V(0, 1.98, -1.25))),
  _core('elevacion-lenador', 'Standing Cable Lift', [
    _twoHands(const V(.22, .78, -.34), twist: -38, lean: 20, y: .86, spread: .28),
    _twoHands(const V(.42, 1.20, 0), y: .91, spread: .28),
    _twoHands(const V(.18, 1.66, .36), twist: 40, spread: .28),
  ], m: _obl, az: 68, props: (s, b, t) => _handleTo(s, b, t, const V(0, .14, -1.25), h: 1.3)),
  _core('press-pallof', 'Pallof Press', [
    _twoHands(const V(.17, 1.20, 0), y: .92), _twoHands(const V(.52, 1.24, 0), y: .92),
  ], m: _obl, az: 54, props: (s, b, t) => _handleTo(s, b, t, const V(0, 1.22, -1.25), h: 1.5)),
  _core('press-pallof-giro', 'Pallof Press With Rotation', [
    _twoHands(const V(.17, 1.20, 0), y: .92), _twoHands(const V(.52, 1.24, 0), y: .92), _twoHands(const V(.38, 1.24, .36), twist: 42, y: .92),
  ], m: _obl, az: 62, props: (s, b, t) => _handleTo(s, b, t, const V(0, 1.22, -1.25), h: 1.5)),
  _core('flexion-lateral-polea', 'One-Arm High-Pulley Cable Side Bends', [
    for (final (q, y) in const [(14.0, 1.68), (-34.0, 1.40)])
      stand(const Arm(20, 70, 90, rot: -40, hand: Hand.open), l: Arm.to(V(-.02, y, .34), pole: const V(-.2, -1, .8)), side: q),
  ], m: _obl, az: 78, props: (s, b, t) {
    const p = V(0, 1.98, -.92);
    final g = b.grip[-1]!;
    stirrup(s, g, p);
    tower(s, p, g.c + (p - g.c).unit * .115, lift: .2 * t);
  }),
  _core('bosu-polea', 'Bosu Ball Cable Crunch With Side Bends', [
    for (final (k, q) in const [(-6.0, 0.0), (36.0, 0.0), (30.0, 28.0)])
      _sup(const Arm.to(V(.13, -.02, .20), chest: true, pole: V(.1, -1, .9)), hip: const V(.02, .30, 0), lean: -84, bend: k, side: q, leg: _bent),
  ], m: _obl, az: 38, el: 24, props: (s, b, t) {
    s.prop(() => s.ball(const V(-.14, -.10, 0), .31, m: Mats.soft));
    floorMat(s, x0: -.96, x1: .70);
    for (final k in const [1, -1]) {
      final p = V(-.20, .12, .95 * k), g = b.grip[k]!;
      stirrup(s, g, p);
      tower(s, p, g.c + (p - g.c).unit * .115, h: 1.2, face: V(0, 0, -1.0 * k));
    }
  }),
  // ---- colgado ----
  _core('elevacion-piernas-colgado', 'Hanging Leg Raise', [_hang(const Leg(4, 0, 6, ankle: 120)), _hang(const Leg(96, 0, 6, ankle: 110), lean: -14, bend: 14)], az: 18, el: 8, from: .2, props: _barProp),
  _core('pica-colgado', 'Hanging Pike', [_hang(const Leg(4, 0, 6, ankle: 120)), _hang(const Leg(108, 0, 4, ankle: 110), lean: -56, bend: 14, x: .32, y: 1.45)], az: 34, el: 8, from: .2, props: _barProp),
  _core('dominada-crunch', 'Gorilla Chin/Crunch', [
    _hang(const Leg(4, 0, 60, ankle: 118), z: .14, thumb: sup), _hang(const Leg(98, 0, 100, ankle: 118), y: 1.56, lean: -12, bend: 20, z: .14, thumb: sup),
  ], m: 'abdominals;lats,biceps', az: 22, el: 8, from: .5, props: _barProp),
  _core('rodillas-alternas-colgado', 'Wind Sprints', [
    _hang(const Leg(104, 0, 116, ankle: 118), legL: const Leg(4, 0, 10, ankle: 118)), _hang(const Leg(4, 0, 10, ankle: 118), legL: const Leg(104, 0, 116, ankle: 118)),
  ], az: 30, el: 8, from: .2, props: _barProp),
  _core('rodillas-paralelas', 'Knee/Hip Raise On Parallel Bars', [
    for (final (e, k, l) in const [(6.0, 12.0, 0.0), (112.0, 108.0, -12.0)])
      Pose(hip: const V(0, 1.20, 0), lean: l, arm: const Arm.to(V(.02, 1.15, .27), pole: V(-1, 0, .3), thumb: V(1, 0, 0)), leg: Leg(e, 0, k, ankle: 118)),
  ], az: 30, props: (s, b, t) => dipBars(s)),
  // ---- plancha ----
  _core('plancha', 'Plank', [plank(82, _forearm)], az: 20, m: 'abdominals;obliques,lower back'),
  _core('plancha-lateral', 'Side Bridge', [
    _sidePlank(82, .17, side: -20), _sidePlank(72, .36),
  ], m: _obl, az: 76, el: 12, props: _matZ),
  _core('plancha-pica', 'Butt-Ups', [
    plank(82, _forearm), Pose(hip: const V(.05, .57, 0), lean: 117, nod: 0, arm: _forearm, leg: const Leg.foot(V(-.68, 0, .07), heel: 66, out: 0, pole: V(0, -1, 0))),
  ], az: 18),
  _core('navaja-lateral', 'Side Jackknife', [
    for (final (side, e, a) in const [(0.0, 0.0, 150.0), (-34.0, 42.0, 110.0)])
      Pose(hip: const V(0, .20, 0), tilt: 84, side: side, arm: const Arm(70, -10, 30, hand: Hand.open), armL: Arm(a, 90, 20, hand: Hand.open), leg: Leg(e, -90, 4), legL: Leg(e + 4, 90, 4)),
  ], m: _obl, az: 80, el: 16, props: _matZ),
  _core('rueda-abdominal', 'Ab Roller', [
    _rollout(.02, 66, const V(-.30, .55, 0)), _rollout(.82, 88, const V(-.10, .28, 0)),
  ], m: 'abdominals;lats,shoulders', az: 34, el: 18, props: (s, b, t) {
    floorMat(s, x0: -.95, x1: .25);
    _wheel(s, b);
  }),
  _core('rueda-barra', 'Barbell Ab Rollout - On Knees', [
    _rollout(.04, 66, const V(-.30, .55, 0), y: .165), _rollout(.70, 86, const V(-.14, .30, 0), y: .165),
  ], m: 'abdominals;lats,shoulders', az: 26, props: (s, b, t) {
    floorMat(s, x0: -.95, x1: .25);
    bar(s, b, half: .55);
  }),
  _core('rueda-barra-pie', 'Barbell Ab Rollout', [
    plank(63, const Arm.to(V(.42, .165, .17), pole: V(-.4, 0, 1), thumb: pro)),
    Pose(hip: const V(-.61, .87, 0), lean: 133, nod: -20, arm: const Arm.to(V(.16, .165, .17), pole: V(-.4, 0, 1), thumb: pro), leg: const Leg.foot(V(-1.0, 0, .07), heel: 80, out: 0, pole: V(0, -1, 0))),
  ], m: 'abdominals;lats,shoulders', az: 22, props: (s, b, t) => bar(s, b, half: .55)),
  _core('rueda-desde-banco', 'Barbell Rollout from Bench', [
    Pose(hip: const V(-.30, .96, 0), lean: 122, nod: -30, arm: const Arm.to(V(.10, .165, .17), pole: V(-.4, 0, 1), thumb: pro), leg: const Leg.foot(V(-.66, .50, .11), heel: 84, out: 0, pole: V(1, -.6, 0))),
    Pose(hip: const V(-.06, .70, 0), lean: 98, nod: -24, arm: const Arm.to(V(.82, .165, .17), pole: V(-.4, .4, 1), thumb: pro), leg: const Leg.foot(V(-.66, .50, .11), heel: 84, out: 0, pole: V(1, -.6, 0))),
  ], m: 'abdominals;lats,shoulders', az: 26, props: (s, b, t) {
    bench(s, x0: -.88, x1: -.10, y: .44, hz: .20);
    bar(s, b, half: .55);
  }),
  _core('rodillas-suspension', 'Suspended Reverse Crunch', [
    Pose(hip: const V(-.02, .55, 0), lean: 88, nod: -14, arm: palm(.50, 0, .20), leg: const Leg(-2, 0, 4, ankle: 170)),
    Pose(hip: const V(0, .70, 0), lean: 105, nod: -26, arm: palm(.50, 0, .20), leg: const Leg(120, 0, 130, ankle: 170)),
  ], az: 30, props: (s, b, t) {
    for (final k in const [1, -1]) {
      final a = b.leg[k]!.c;
      band(s, V(-.55, 2.1, .10 * k), a, r: .008);
      s.prop(() => s.torus(a, const V(1, 0, 0), .055, .012, m: Mats.grip));
    }
    post(s, -.90, h: 2.15);
    rod(s, const V(-.90, 2.12, 0), const V(-.55, 2.12, 0), .022);
    rod(s, const V(-.55, 2.12, -.12), const V(-.55, 2.12, .12), .022);
  }),
  _core('caida-suspension', 'Suspended Fallout', [
    for (final (l, hx, hy) in const [(24.0, .22, .92), (56.0, .76, .62)])
      plank(l, Arm.to(V(hx, hy, .20), pole: const V(-.4, -.2, 1), thumb: const V(0, 0, -1))),
  ], m: 'abdominals;lats,shoulders', az: 22, props: (s, b, t) {
    for (final k in const [1, -1]) {
      strap(s, b.grip[k]!, V(.10, 2.35, .14 * k));
    }
    post(s, -.30, z: -.55, h: 2.4);
    rod(s, const V(-.30, 2.35, -.55), const V(.10, 2.35, 0), .022);
    rod(s, const V(.10, 2.35, -.16), const V(.10, 2.35, .16), .022);
  }),
  // ---- de pie ----
  _core('flexion-lateral-barra', 'Barbell Side Bend', [
    for (final q in const [30.0, 0.0, -30.0]) stand(onBack, side: q),
  ], m: _obl, az: 82, el: 6, key: 0, props: (s, b, t) => bar(s, b, r: .13, half: .62)),
  _core('flexion-lateral-mancuerna', 'Dumbbell Side Bend', [
    for (final q in const [32.0, -24.0]) stand(const Arm(5, 90, 4, world: true), l: _behind, side: q),
  ], m: _obl, az: 80, el: 6, props: (s, b, t) => dbs(s, b, only: 1)),
  _core('estiramiento-lateral', 'Standing Lateral Stretch', [
    stand(const Arm(20, 70, 90, rot: -40, hand: Hand.open), l: _up(90), leg: _wide),
    stand(const Arm(20, 70, 90, rot: -40, hand: Hand.open), l: const Arm(188, 90, 14, hand: Hand.open), side: 36, leg: _wide),
  ], m: 'obliques,abdominals;lats', az: 80, el: 6, props: null),
  _core('estiramiento-arriba', 'Overhead Stretch', [
    stand(const Arm.to(V(.22, 1.30, .03), pole: V(0, -1, 1), hand: Hand.open)),
    stand(const Arm.to(V(-.10, 2.08, .03), pole: V(.3, 0, 1), hand: Hand.open), lean: -6, bend: -12, nod: -10),
  ], m: 'abdominals;shoulders,lats', az: 44, el: 6, props: null),
  _core('rotacion-balon', 'Torso Rotation', [
    for (final q in const [56.0, 0.0, -56.0]) _twoHands(V(.50 * math.cos(q * math.pi / 180), 1.28, .50 * math.sin(q * math.pi / 180)), twist: q, spread: .22),
  ], m: _obl, az: 66, key: 0, props: (s, b, t) => _swissBall(s, b.mid + V(.02, 0, 0), .16)),
  _core('rotacion-balon-medicinal', 'Medicine Ball Full Twist', [
    for (final q in const [72.0, 0.0, -72.0]) _twoHands(V(.34 * math.cos(q * math.pi / 180), 1.18, .34 * math.sin(q * math.pi / 180)), twist: q, spread: .24),
  ], m: _obl, az: 62, key: 0, props: (s, b, t) => _swissBall(s, b.mid, .12)),
  _core('landmine-180', "Landmine 180's", [
    for (final z in const [.46, 0.0, -.46]) _twoHands(V(.46 - z.abs() * .3, 1.40 - z.abs() * .55, z), twist: 70 * z, spread: .26),
  ], m: _obl, az: 56, key: 0, props: (s, b, t) => landmine(s, b.mid)),
  _core('vacio-abdominal', 'Stomach Vacuum', [
    stand(const Arm(24, 68, 92, rot: -50, hand: Hand.open)),
    stand(const Arm(24, 68, 92, rot: -50, hand: Hand.open), bend: -8, shrug: .022),
  ], az: 64, el: 6, props: null),
  _core('mazo', 'Sledgehammer Swings', [
    for (final (x, y, l, k) in const [(-.04, 1.78, -8.0, -10.0), (.34, 1.56, 6.0, 0.0), (.36, .78, 40.0, 20.0)])
      Pose(hip: V(-.02, .90, 0), lean: l, bend: k, nod: 6, arm: Arm.to(V(x, y, .05), pole: const V(.2, -.6, 1), thumb: const V(0, 1, 0)), armL: Arm.to(V(x + .03, y - .06, .03), pole: const V(.2, -.6, 1), thumb: const V(0, 1, 0)), leg: const Leg.foot(V(.18, 0, .18), out: 8), legL: const Leg.foot(V(-.26, 0, .18), out: 16)),
  ], m: 'abdominals,obliques;lats,shoulders', az: 34, key: 0, props: (s, b, t) {
    final head = t < .5 ? V.lerp(const V(-.62, 1.52, 0), const V(.42, 2.14, 0), t * 2) : V.lerp(const V(.42, 2.14, 0), const V(.86, .44, 0), t * 2 - 1);
    _hammer(s, b, head);
    _tire(s, const V(.92, .09, 0));
  }),
  _core('hechicero', 'Spell Caster', [
    for (final (q, x, y, z, l) in const [(-42.0, .06, .80, -.36, 16.0), (0.0, .46, 1.20, 0.0, 0.0), (42.0, .06, .80, .36, 16.0)])
      Pose(hip: V(0, .91, 0), lean: l, twist: q, turn: q * .3, arm: Arm.to(V(x, y, z + .09), pole: const V(-.4, -.6, .8), thumb: const V(1, 0, 0)), armL: Arm.to(V(x, y, .09 - z), pole: const V(-.4, -.6, .8), thumb: const V(1, 0, 0)), leg: _wide),
  ], m: _obl, az: 64, key: 0, props: (s, b, t) => dbs(s, b)),
  Fig('pesa-ocho', 'Kettlebell Figure 8', az: 66, el: 22, m: 'abdominals;forearms,hamstrings', key: .25, cycle: (t) {
    final z = .34 * math.sin(2 * math.pi * t), x = .02 + .17 * math.sin(4 * math.pi * t);
    final hand = Arm.to(V(x, .44, z.abs() + .02), pole: const V(-.4, .3, 1), thumb: const V(1, 0, 0));
    const rest = Arm.to(V(.05, .52, .30), pole: V(-.4, .3, 1), hand: Hand.open);
    return Pose(hip: const V(-.22, .74, 0), lean: 56, nod: -30, arm: z >= -.07 ? hand : rest, armL: z <= .07 ? Arm.to(V(x, .44, -z + .02), pole: const V(-.4, .3, 1), thumb: const V(1, 0, 0)) : rest, leg: const Leg.foot(V(0, 0, .28), out: 20));
  }, props: (s, b, t) {
    final z = .34 * math.sin(2 * math.pi * t), x = .02 + .17 * math.sin(4 * math.pi * t);
    kettlebell(s, V(x, .44, z), const V(1, 0, 0), const V(0, -1, 0));
  }),
  Fig('pesa-entre-piernas', 'Kettlebell Pass Between The Legs', az: 66, el: 22, m: 'abdominals;forearms,hamstrings', key: .25, cycle: (t) {
    final q = math.cos(2 * math.pi * t);
    final z = .30 * q, x = .02 - .10 * (1 - q * q);
    const rest = Arm.to(V(.05, .52, .30), pole: V(-.4, .3, 1), hand: Hand.open);
    return Pose(
        hip: const V(-.22, .74, 0),
        lean: 56,
        nod: -30,
        arm: z >= -.07 ? Arm.to(V(x, .44, z.abs() + .02), pole: const V(-.4, .3, 1), thumb: const V(1, 0, 0)) : rest,
        armL: z <= .07 ? Arm.to(V(x, .44, -z + .02), pole: const V(-.4, .3, 1), thumb: const V(1, 0, 0)) : rest,
        leg: const Leg.foot(V(0, 0, .28), out: 20));
  }, props: (s, b, t) {
    final q = math.cos(2 * math.pi * t);
    kettlebell(s, V(.02 - .10 * (1 - q * q), .44, .30 * q), const V(1, 0, 0), const V(0, -1, 0));
  }),
  _core('molino', 'Kettlebell Windmill|Advanced Kettlebell Windmill', [_windmill(0), _windmill(1)], m: 'obliques;shoulders,hamstrings,glutes', az: 82, el: 8, props: (s, b, t) => kettlebell(s, b.grip[1]!.c, b.grip[1]!.axis, const V(0, -1, 0))),
  _core('molino-doble', 'Double Kettlebell Windmill', [
    _windmill(0, low: const Arm(6, 80, 4, world: true)), _windmill(1, low: const Arm(6, 80, 4, world: true)),
  ], m: 'obliques;shoulders,hamstrings,glutes', az: 82, el: 8, props: (s, b, t) {
    kettlebell(s, b.grip[1]!.c, b.grip[1]!.axis, const V(0, -1, 0));
    kettlebell(s, b.grip[-1]!.c, b.grip[-1]!.axis, const V(0, -1, 0));
  }),
  _core('bent-press', 'Bent Press', [
    stand(const Arm(24, 40, 142, rot: 10), l: const Arm(10, 80, 10, hand: Hand.open), leg: _wide),
    _windmill(1, deep: 50).copy(lean: 40, hip: const V(-.06, .84, .10)),
    _windmill(0),
  ], m: 'obliques;shoulders,triceps', az: 78, el: 8, key: .5, props: (s, b, t) => kettlebell(s, b.grip[1]!.c, b.grip[1]!.axis, const V(0, -1, 0))),
  // ---- máquinas y otros ----
  _core('maquina-abdominal', 'Ab Crunch Machine', [
    sitting(const Arm.to(V(.16, .10, .20), chest: true, pole: V(.3, -1, .5), thumb: V(0, 1, 0)), lean: -12),
    sitting(const Arm.to(V(.16, .10, .20), chest: true, pole: V(.3, -1, .5), thumb: V(0, 1, 0)), lean: 14, bend: 36),
  ], az: 30, props: (s, b, t) {
    seat(s, y: .45, rest: false);
    for (final k in const [1, -1]) {
      final g = b.grip[k]!;
      rod(s, g.c - g.axis * .06, g.c + g.axis * .06, .0155, m: Mats.grip);
      rod(s, g.c, V(-.20, .82, .34 * k), .018);
      rod(s, V(-.20, .82, .34 * k), V(-.22, .04, .34 * k), .026);
    }
    roller(s, const V(.46, .10, 0), half: .22, r: .045);
    stack(s, const V(-.62, 0, 0), h: 1.25, lift: .2 * t);
  }),
  _core('elevacion-cadera-smith', 'Smith Machine Hip Raise', [
    for (final (l, h, e, k) in const [(-90.0, V(0, .54, 0), 98.0, 84.0), (-118.0, V(-.04, .72, 0), 120.0, 8.0)])
      _sup(const Arm.to(V(-.64, .46, .20), pole: V(0, 1, .6), thumb: V(0, 0, -1)), lean: l, hip: h, leg: Leg(e, 0, k, ankle: 100), nod: 18),
  ], props: (s, b, t) {
    bench(s, x0: -.86, x1: .14);
    final q = V.lerp(b.sole[1]!.o, b.sole[-1]!.o, .5);
    final c = V(q.x, q.y + .09, 0);
    bar(s, b, at: c, axis: const V(0, 0, 1), half: .78);
    smith(s, x: q.x, z: .60, h: 2.0);
  }),
  _core('lanzamiento-una-mano', 'Supine One-Arm Overhead Throw', [
    _sup(const Arm(172, 8, 14, hand: Hand.open), l: _side), _sup(const Arm(80, 8, 8, hand: Hand.open), l: _side, bend: 30, lean: -70),
  ], m: 'abdominals;lats,shoulders', props: (s, b, t) {
    _mat(s, b, t);
    _swissBall(s, b.grip[1]!.c + b.grip[1]!.palm * .10, .11);
  }),
  _core('lanzamiento-dos-manos', 'Supine Two-Arm Overhead Throw', [
    _sup(const Arm.to(V(-.04, .72, .10), chest: true, pole: V(.4, 0, 1), hand: Hand.open)),
    _sup(const Arm.to(V(.46, .34, .10), chest: true, pole: V(0, -.4, 1), hand: Hand.open), bend: 30, lean: -70),
  ], m: 'abdominals;lats,shoulders', props: (s, b, t) {
    _mat(s, b, t);
    _swissBall(s, b.mid, .12);
  }),
  // ---- lumbares ----
  _core('superman', 'Superman', [
    _prone(const Arm(174, 0, 4, hand: Hand.open), nod: -8), _prone(const Arm(160, 180, 4, hand: Hand.open), bend: -30, nod: -24, leg: const Leg(-24, 0, 4, ankle: 150)),
  ], m: _low, az: 16),
  _core('lumbar-suelo', 'Lower Back Curl', [
    _prone(const Arm(92, 90, 8, hand: Hand.open), nod: -6), _prone(const Arm(92, 110, 8, hand: Hand.open), bend: -40, nod: -20),
  ], m: _low, az: 20),
  _core('hiperextension', 'Hyperextensions (Back Extensions)', [_ext(128), _ext(46)], m: _low, az: 16, props: (s, b, t) => _roman(s)),
  _core('hiperextension-banco', 'Hyperextensions With No Hyperextension Bench', [
    for (final l in const [146.0, 90.0]) Pose(hip: const V(0, .56, 0), lean: l, nod: -10, arm: _behind, leg: Leg(l - 90, 0, 4, ankle: 130)),
  ], m: _low, az: 16, props: (s, b, t) => bench(s, x0: -.96, x1: -.04)),
  _core('hiperextension-inversa', 'Reverse Hyperextension', [
    for (final e in const [86.0, -8.0])
      Pose(hip: const V(0, .90, 0), lean: 90, nod: -14, arm: const Arm.to(V(.56, .74, .24), pole: V(-.3, -.4, 1), thumb: V(1, 0, 0)), leg: Leg(e, 0, 6, ankle: 120)),
  ], m: 'glutes,hamstrings;lower back', az: 18, props: (s, b, t) => bench(s, x0: -.04, x1: .76, y: .80, hz: .20)),
  _core('hiperextension-balon', 'Weighted Ball Hyperextension', [
    for (final (l, k) in const [(96.0, 16.0), (62.0, -16.0)])
      Pose(hip: const V(-.08, .64, 0), lean: l, bend: k, nod: -10, arm: _atChest, leg: const Leg.foot(V(-.82, 0, .18), heel: 74, out: 0, pole: V(0, -1, 0))),
  ], m: _low, az: 22, props: (s, b, t) {
    _swissBall(s, const V(.02, .27, 0));
    _plateHeld(s, b);
  }),
  _core('pelvis-de-pie', 'Standing Pelvic Tilt', [
    stand(const Arm(24, 68, 92, rot: -50, hand: Hand.open), bend: 20, lean: -8, leg: const Leg.foot(V(.06, 0, .14), out: 10)),
    stand(const Arm(24, 68, 92, rot: -50, hand: Hand.open), bend: -22, lean: 12, leg: const Leg.foot(V(.06, 0, .14), out: 10)),
  ], m: 'lower back;abdominals', az: 14, el: 6, props: null),
  _core('zancada-atras-giro', 'Crossover Reverse Lunge', [
    stand(const Arm.to(V(.36, 1.24, .05), pole: V(-.3, -1, .8), thumb: V(0, 1, 0))),
    Pose(
        hip: const V(-.22, .62, 0),
        lean: 10,
        twist: 50,
        turn: 12,
        arm: const Arm.to(V(.02, .98, .46), pole: V(-.3, -1, .8), thumb: V(0, 1, 0)),
        armL: const Arm.to(V(.08, .98, -.38), pole: V(-.3, -1, .8), thumb: V(0, 1, 0)),
        leg: const Leg.foot(V(.16, 0, .12), out: 4),
        legL: const Leg.foot(V(-.64, 0, .12), heel: 62, out: 0, pole: V(.5, -1, 0))),
  ], m: 'lower back,abdominals;glutes,quadriceps', az: 26, props: null),
];
