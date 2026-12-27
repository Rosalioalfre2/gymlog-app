// Espalda: dominadas, jalones, remos y cuerda.
import 'dart:math' as math;
import 'sdf.dart';
import 'body.dart';
import 'props.dart';
import 'fig.dart';
import 'figs_empuje.dart';
import 'figs_hombro.dart';
import 'figs_piernas.dart';
import 'figs_triceps.dart';

const hangLegs = Leg(14, 4, 92, ankle: 118);
const _back = 'lats;middle back,biceps';
const _mid = 'middle back;lats,biceps';
const _barY = 2.25;

/// Colgado de una barra: cadera a la altura [y].
Pose hanging(Arm a, {required double y, double lean = 0, double nod = -6, double x = 0, double z = 0, double side = 0, double shrug = 0, Leg leg = hangLegs, Arm? l}) =>
    Pose(hip: V(x, y, z), lean: lean, nod: nod, side: side, shrug: shrug, arm: a, armL: l, leg: leg);
Arm _grip(double z, V thumb, {double x = 0, double y = _barY, V pole = const V(.15, -1, .9)}) => Arm.to(V(x, y, z), pole: pole, thumb: thumb);

void _pullBar(Scene s, Body b, double t) => pullBar(s, half: .66);

/// Agarre en V colgado de la barra o de un cable.
void vHandle(Scene s, Body b, V top) => s.prop(() {
      for (final k in const [1, -1]) {
        final g = b.grip[k]!;
        s.cone(g.c - g.axis * .07, g.c + g.axis * .07, .0155, .0155, m: Mats.grip);
        s.cone(g.c + g.axis * .07, top, .010, .010, m: Mats.steel);
        s.cone(g.c - g.axis * .07, top, .010, .010, m: Mats.steel);
      }
    });

List<Pose> _pullups(double z, V thumb, {double lean = -6, double top = 1.585}) => [hanging(_grip(z, thumb), y: 1.175), hanging(_grip(z, thumb), y: top, lean: lean, nod: -16)];

// ---- jalones ----
const _pulleyHi = V(.14, 2.06, 0);
Pose _seated(Arm a, {double lean = -10, double nod = -6, Arm? l}) => Pose(hip: const V(0, .56, 0), lean: lean, nod: nod, arm: a, armL: l, leg: const Leg.foot(V(.40, 0, .17), out: 8));
void _latStation(Scene s) {
  seat(s, y: .47, rest: false);
  roller(s, const V(.24, .715, 0), half: .24, r: .055);
  rod(s, const V(.24, .70, 0), const V(.56, .45, 0), .022);
  rod(s, const V(.56, .45, 0), const V(.64, .02, 0), .024);
}

void _latTower(Scene s, V to, double t) => tower(s, _pulleyHi, to, back: .62, h: 2.12, lift: .22 * t, face: const V(-1, 0, 0));
Props _pulldown({double half = .52}) => (s, b, t) {
      _latStation(s);
      handleBar(s, b, half: half, from: _pulleyHi);
      _latTower(s, b.mid, t);
    };
List<Pose> _pulls(double z, V thumb, {double y1 = 1.13, double x1 = .15, V pole = const V(.1, -1, .8)}) => [
      _seated(Arm.to(V(.12, 1.58, z), pole: const V(.1, 0, 1), thumb: thumb), lean: -4),
      _seated(Arm.to(V(x1, y1, z * .95), pole: pole, thumb: thumb), lean: -16, nod: -10),
    ];

// ---- remos ----
/// Remo inclinado de pie.
Pose bentOver(Arm a, {Arm? l, double lean = 62, double y = .86, double nod = -20, double twist = 0}) =>
    Pose(hip: V(-.22, y, 0), lean: lean, nod: nod, twist: twist, arm: a, armL: l, leg: Leg.foot(V(0, y - .86, .14), out: 6));
List<Pose> _rowPoses(double z, V thumb, {double lean = 62, double y = 0}) => [
      bentOver(Arm.to(V(.24, .46 + y, z), pole: const V(-.3, 0, 1), thumb: thumb), lean: lean, y: .86 + y),
      bentOver(Arm.to(V(.05, .84 + y, z + .02), pole: const V(-1, .6, .5), thumb: thumb), lean: lean, y: .86 + y),
    ];

/// Remo a una mano con rodilla y mano en el banco.
Pose _onKnee(Arm a) => Pose(hip: const V(-.14, .94, 0), lean: 80, nod: -12, arm: a, armL: const Arm.to(V(.47, .47, .15), pole: V(-.2, 0, 1), hand: Hand.flat), leg: const Leg.foot(V(-.02, 0, .30), out: 4), legL: const Leg(78, 0, 90, ankle: 160));
const _oneDown = Arm.to(V(.24, .52, .24), pole: V(-.3, 0, 1), thumb: V(1, 0, 0)), _oneUp = Arm.to(V(.07, .93, .25), pole: V(-1, .7, .3), thumb: V(1, 0, 0));
void _kneeBench(Scene s) => bench(s, x0: -.44, x1: .66, y: .44, hz: .15);

/// Remo sentado en polea baja, pies en la plataforma.
Pose cableRow(Arm a, {Arm? l, double lean = 6, double y = .54}) => Pose(hip: V(0, y, 0), lean: lean, arm: a, armL: l, leg: Leg.foot(const V(.78, .34, .12), tip: 60, out: 4, pole: const V(0, 1, .2)));
const _rowFar = Arm.to(V(.66, .98, .055), pole: V(0, -.3, 1), thumb: V(0, 1, 0)), _rowNear = Arm.to(V(.13, .87, .11), pole: V(-1, -.2, .7), thumb: V(0, 1, 0));
void _lowTower(Scene s, V to, double t) => tower(s, const V(1.12, .52, 0), to, h: 1.35, back: .16, lift: .2 * t);

/// Cuerpo recto boca arriba: talones en [x0] y el cuerpo a [a] grados del suelo.
Pose _under(double a, Arm arm, {double x0 = .95, double nod = 6, Arm? l}) {
  final r = a * math.pi / 180;
  return Pose(hip: V(x0 - .87 * math.cos(r), .075 + .87 * math.sin(r), 0), lean: -(90 - a), nod: nod, arm: arm, armL: l, leg: const Leg(0, 2, 2, ankle: 96));
}

/// Barra larga anclada en una esquina, detrás de la persona.
void _tBar(Scene s, V hand) {
  const e = V(-1.30, .05, 0);
  final d = (hand - e).unit;
  s.prop(() {
    s.cyl(e, hand + d * .30, .0165, m: Mats.steel);
    s.box(world.at(e), .07, .05, .07, .02, m: Mats.frame);
  });
  s.prop(() {
    s.cyl(hand + d * .13, hand + d * .175, .155, rd: .01, m: Mats.iron);
    s.cyl(hand + d * .175, hand + d * .24, .024, m: Mats.steel);
  });
}

const _longLow = Arm.to(V(.20, .50, .05), pole: V(-.3, 0, 1), thumb: V(1, 0, 0)), _longHigh = Arm.to(V(.02, .80, .09), pole: V(-1, .5, .6), thumb: V(1, 0, 0));

final traccion = <Fig>[
  // ---- dominadas ----
  Fig('dominadas', 'Pullups', az: -34, from: .85, m: _back, poses: _pullups(.34, pro), props: _pullBar),
  Fig('dominadas-supinas', 'Chin-Up', az: -30, from: .85, m: 'lats;biceps,middle back', poses: _pullups(.13, sup), props: _pullBar),
  Fig('dominadas-mixtas', 'Mixed Grip Chin', az: -32, from: .85, m: _mid, poses: [
    for (final (y, l) in const [(1.175, -0.0), (1.575, -6.0)]) hanging(_grip(.19, sup), l: _grip(.19, pro), y: y, lean: l),
  ], props: _pullBar),
  Fig('dominadas-una-mano', 'One Arm Chin-Up', az: -30, from: .85, m: _mid, poses: [
    for (final (y, hy, hz) in const [(1.18, 1.98, .03), (1.56, 2.02, .03)])
      hanging(_grip(.03, sup, pole: const V(.6, -1, .3)), l: Arm.to(V(.0, hy, hz), pole: const V(.1, -1, .8), thumb: V(1, 0, 0)), y: y),
  ], props: _pullBar),
  Fig('dominadas-anchas-tras-nuca', 'Wide-Grip Rear Pull-Up', az: -30, from: .85, m: 'lats;middle back,biceps', poses: [
    hanging(_grip(.44, pro), y: 1.20), hanging(_grip(.44, pro, x: -.02), y: 1.55, x: .09, nod: 32, lean: 6),
  ], props: _pullBar),
  Fig('dominadas-v', 'V-Bar Pullup', az: -34, from: .85, m: _back, poses: [
    hanging(_grip(.05, const V(-1, 0, 0), y: 2.14), y: 1.08), hanging(_grip(.05, const V(-1, 0, 0), y: 2.14), y: 1.50, lean: -22, nod: -20),
  ], props: (s, b, t) {
    pullBar(s, half: .66);
    vHandle(s, b, const V(0, _barY, 0));
  }),
  Fig('dominadas-esternon', 'Gironda Sternum Chins', az: -8, from: .85, m: 'lats;middle back,biceps', poses: [
    hanging(_grip(.19, sup), y: 1.19, lean: -12), hanging(_grip(.19, sup, pole: const V(-.2, -1, .9)), y: 1.60, x: .20, lean: -48, nod: -8, leg: const Leg(30, 4, 70, ankle: 118)),
  ], props: _pullBar),
  Fig('dominadas-lado-a-lado', 'Side To Side Chins', az: -74, from: .85, m: _back, poses: [
    for (final z in const [.15, 0.0, -.15])
      hanging(_grip(.42 - z, pro), l: _grip(.42 + z, pro), y: z == 0 ? 1.34 : 1.53, z: z),
  ], key: 0, props: (s, b, t) => pullBar(s, half: .76)),
  Fig('dominadas-rocky', 'Rocky Pull-Ups/Pulldowns', az: -34, from: .85, m: _back, poses: [
    hanging(_grip(.40, pro), y: 1.56, lean: -10, nod: -16), hanging(_grip(.40, pro), y: 1.20), hanging(_grip(.40, pro, x: -.02), y: 1.55, x: .09, nod: 30, lean: 6),
  ], key: 0, props: _pullBar),
  Fig('dominadas-lastradas', 'Weighted Pull Ups', az: -30, from: .5, m: _back, poses: _pullups(.30, pro), props: (s, b, t) {
    pullBar(s, half: .66);
    final p = b.pelvis;
    final c = p.o - up * .52 + p.x * .05;
    plate(s, c, const V(1, 0, 0), r: .14);
    chain(s, p.p(.07, .06, .10), c + up * .13);
    chain(s, p.p(.07, .06, -.10), c + up * .13);
  }),
  Fig('dominadas-asistidas-banda', 'Band Assisted Pull-Up', az: -24, from: .5, m: _back, poses: [
    hanging(_grip(.28, pro), y: 1.175, leg: const Leg(18, 2, 80, ankle: 118)), hanging(_grip(.28, pro), y: 1.585, leg: const Leg(18, 2, 80, ankle: 118), nod: -16),
  ], props: (s, b, t) {
    pullBar(s, half: .66);
    for (final k in const [1, -1]) {
      band(s, V(0, _barY, .06 * k), b.leg[k]!.b - up * .035, r: .012);
    }
    band(s, b.leg[1]!.b - up * .035, b.leg[-1]!.b - up * .035, r: .012);
  }),
  Fig('dominadas-escapulares', 'Scapular Pull-Up', az: -52, from: .9, m: 'traps;lats,middle back', poses: [
    hanging(_grip(.27, pro), y: 1.170, shrug: .045), hanging(_grip(.27, pro), y: 1.255, shrug: -.035),
  ], props: _pullBar),
  Fig('dominadas-remo-tumbado', 'Bodyweight Mid Row', az: 6, el: 6, from: 1.0, m: _mid, poses: [
    for (final (y, x) in const [(1.66, .42), (1.90, .30)])
      Pose(hip: V(x, y, 0), lean: -90, nod: 14, arm: _grip(.30, pro, pole: const V(.3, -1, .8)), leg: const Leg(136, 6, 116, ankle: 110)),
  ], props: _pullBar),
  Fig('muscle-up', 'Muscle Up', az: 34, from: .7, m: 'lats;triceps,chest,biceps', poses: _muscleUp(false), key: 1, props: _rings),
  Fig('muscle-up-impulso', 'Kipping Muscle Up', az: 22, from: .7, m: 'lats;triceps,abdominals,biceps', poses: _muscleUp(true), key: 1, props: _rings),
  Fig('trepa-cuerda', 'Rope Climb', az: 22, from: .5, m: 'lats;biceps,forearms,middle back', poses: [
    Pose(hip: const V(-.20, 1.08, 0), lean: 6, nod: -22, arm: const Arm.to(V(.08, 2.10, .016), pole: V(-.2, -1, 1), thumb: V(0, 1, 0)), armL: const Arm.to(V(.08, 1.90, .016), pole: V(-.2, -1, 1), thumb: V(0, 1, 0)), leg: const Leg(84, -2, 96, ankle: 100)),
    Pose(hip: const V(-.20, 1.34, 0), lean: 4, nod: -18, arm: const Arm.to(V(.08, 2.14, .016), pole: V(-.2, -1, 1), thumb: V(0, 1, 0)), armL: const Arm.to(V(.08, 1.94, .016), pole: V(-.2, -1, 1), thumb: V(0, 1, 0)), leg: const Leg(58, -2, 76, ankle: 100)),
  ], props: (s, b, t) {
    s.offFrame(() => s.prop(() => s.cyl(const V(.08, 0, 0), const V(.08, 3.2, 0), .022, m: Mats.wood)));
  }),
  Fig('puentes-londres', 'London Bridges', az: 16, m: 'lats;biceps,middle back', poses: [
    for (final (a, h) in const [(14.0, V(.33, 1.58, .03)), (50.0, V(.02, 1.50, .03))])
      Pose(hip: V(.55 - .87 * math.sin(a * math.pi / 180), .42 + .87 * math.cos(a * math.pi / 180), 0), lean: -a, nod: 8, arm: Arm.to(h, pole: const V(-.3, -1, .8), thumb: V(0, 1, 0)), leg: const Leg(0, 2, 2, ankle: 84)),
  ], props: (s, b, t) {
    rod(s, const V(.57, .34, -.40), const V(.57, .34, .40), .020, m: Mats.steel);
    box(s, const V(.70, .16, 0), .12, .16, .45, m: Mats.frame);
    final m = b.mid;
    s.offFrame(() => s.prop(() {
          s.cyl(m, const V(.20, 3.1, 0), .020, m: Mats.wood);
          s.cyl(m, m - up * .55, .020, m: Mats.wood);
        }));
  }),
  // ---- jalones ----
  Fig('jalon-pecho-ancho', 'Wide-Grip Lat Pulldown', az: -36, m: _back, poses: _pulls(.40, pro), props: _pulldown()),
  Fig('jalon-pecho-cerrado', 'Close-Grip Front Lat Pulldown', az: -30, m: _back, poses: _pulls(.16, pro), props: _pulldown(half: .30)),
  Fig('jalon-supino', 'Underhand Cable Pulldowns', az: 30, m: 'lats;biceps,middle back', poses: _pulls(.16, sup, pole: const V(.3, -1, .5)), props: _pulldown(half: .26)),
  Fig('jalon-v', 'V-Bar Pulldown', az: -30, m: _back, poses: _pulls(.055, const V(-1, 0, 0), x1: .17), props: (s, b, t) {
    _latStation(s);
    final k = b.mid + (_pulleyHi - b.mid).unit * .13;
    vHandle(s, b, k);
    _latTower(s, k, t);
  }),
  Fig('jalon-tras-nuca', 'Wide-Grip Pulldown Behind The Neck', az: -28, m: _back, poses: [
    _seated(const Arm.to(V(.12, 1.58, .42), pole: V(.1, 0, 1), thumb: pro), lean: 4, nod: 10),
    _seated(const Arm.to(V(-.04, 1.16, .40), pole: V(-.1, -1, .7), thumb: pro), lean: 10, nod: 34),
  ], props: _pulldown()),
  Fig('jalon-dos-poleas', 'Full Range-Of-Motion Lat Pulldown', az: -64, m: _back, poses: [
    _seated(const Arm.to(V(.08, 1.60, .12), pole: V(.1, 0, 1), thumb: V(1, 0, 0)), lean: -2),
    _seated(const Arm.to(V(.08, 1.14, .36), pole: V(.1, -1, .8), thumb: V(1, 0, 0)), lean: -8),
  ], props: (s, b, t) {
    _latStation(s);
    for (final k in const [1, -1]) {
      final p = V(.10, 2.10, -.55 * k), g = b.grip[k]!;
      stirrup(s, g, p);
      tower(s, p, g.c + (p - g.c).unit * .115, h: 2.16, face: V(0, 0, 1.0 * k), lift: .2 * t);
    }
  }),
  Fig('jalon-una-mano', 'One Arm Lat Pulldown', az: -36, m: _back, poses: [
    for (final (x, y, z, l) in const [(.12, 1.58, .26, -2.0), (.12, 1.10, .30, -8.0)])
      _seated(Arm.to(V(x, y, z), pole: const V(.1, -.6, 1), thumb: V(1, 0, 0)), l: const Arm.to(V(.28, .72, .16), pole: V(-.3, 0, 1), hand: Hand.open, thumb: V(0, 0, -1)), lean: l),
  ], props: (s, b, t) {
    _latStation(s);
    const p = V(.14, 2.06, .10);
    final g = b.grip[1]!;
    stirrup(s, g, p);
    tower(s, p, g.c + (p - g.c).unit * .115, back: .62, h: 2.12, lift: .2 * t, face: const V(-1, 0, 0));
  }),
  Fig('pullover-polea-barra', 'Straight-Arm Pulldown', az: -28, m: 'lats;triceps,middle back', poses: _straight(.24), props: (s, b, t) {
    handleBar(s, b, half: .34, from: const V(.86, 2.0, 0));
    tower(s, const V(.86, 2.0, 0), b.mid, h: 2.08, lift: .2 * t);
  }),
  Fig('pullover-polea-cuerda', 'Rope Straight-Arm Pulldown', az: -28, m: 'lats;triceps,middle back', poses: [
    for (final p in _straight(.19, lean: 30)) p,
  ], props: (s, b, t) {
    final k = b.mid + (const V(.86, 2.0, 0) - b.mid).unit * .16;
    ropeGrip(s, b, k);
    tower(s, const V(.86, 2.0, 0), k, h: 2.08, lift: .2 * t);
  }),
  Fig('pullover-polea-inclinado', 'Cable Incline Pushdown', az: 30, m: 'lats;triceps', poses: [
    onIncline(const Arm.to(V(-.55, 1.48, .20), pole: V(.4, 0, 1), thumb: pro)), onIncline(const Arm.to(V(.16, .82, .24), pole: V(0, 0, 1), thumb: pro)),
  ], props: (s, b, t) {
    incBench(s);
    const p = V(-1.22, 2.0, 0);
    handleBar(s, b, half: .30, from: p);
    tower(s, p, b.mid, h: 2.08, lift: .2 * t);
  }),
  Fig('remo-polea-alta-arrodillado', 'Kneeling High Pulley Row', az: -28, m: 'lats;middle back,biceps', poses: _kneelRow(true), props: (s, b, t) {
    floorMat(s, x0: -.55, x1: .35);
    final k = b.mid + (const V(1.05, 1.92, 0) - b.mid).unit * .16;
    ropeGrip(s, b, k);
    tower(s, const V(1.05, 1.92, 0), k, h: 2.0, lift: .2 * t);
  }),
  Fig('remo-polea-alta-arrodillado-una', 'Kneeling Single-Arm High Pulley Row', az: -30, m: 'lats;middle back,biceps', poses: _kneelRow(false), props: (s, b, t) {
    floorMat(s, x0: -.55, x1: .35);
    const p = V(1.05, 1.92, .10);
    final g = b.grip[1]!;
    stirrup(s, g, p);
    tower(s, p, g.c + (p - g.c).unit * .115, h: 2.0, lift: .2 * t);
  }),
  // ---- remos en polea ----
  Fig('remo-polea-sentado', 'Seated Cable Rows', az: 22, m: _mid, poses: [cableRow(_rowFar, lean: 14), cableRow(_rowNear, lean: -6)], props: (s, b, t) {
    rowStation(s);
    final k = b.mid + (const V(1.12, .52, 0) - b.mid).unit * .12;
    vHandle(s, b, k);
    _lowTower(s, k, t);
  }),
  Fig('remo-polea-sentado-elevado', 'Elevated Cable Rows', az: 22, m: 'lats;middle back,biceps', poses: [
    cableRow(const Arm.to(V(.66, 1.02, .055), pole: V(0, -.3, 1), thumb: V(0, 1, 0)), lean: 14, y: .64),
    cableRow(const Arm.to(V(.13, .93, .11), pole: V(-1, -.2, .7), thumb: V(0, 1, 0)), lean: -6, y: .64),
  ], props: (s, b, t) {
    rowStation(s);
    box(s, const V(-.02, .48, 0), .17, .05, .19, r: .02, m: Mats.soft);
    final k = b.mid + (const V(1.12, .52, 0) - b.mid).unit * .12;
    vHandle(s, b, k);
    _lowTower(s, k, t);
  }),
  Fig('remo-polea-sentado-una', 'Seated One-arm Cable Pulley Rows', az: 22, m: _mid, poses: [
    for (final (a, l) in const [(_rowFar, 14.0), (_rowNear, -4.0)])
      cableRow(a, l: const Arm.to(V(.36, .72, .15), pole: V(-.3, 0, 1), hand: Hand.open, thumb: V(0, 0, -1)), lean: l),
  ], props: (s, b, t) {
    rowStation(s);
    const p = V(1.12, .52, 0);
    final g = b.grip[1]!;
    stirrup(s, g, p);
    _lowTower(s, g.c + (p - g.c).unit * .115, t);
  }),
  Fig('remo-polea-baja-zancada', 'Shotgun Row', az: 22, m: 'lats;middle back,biceps', poses: [
    const Pose(hip: V(-.14, .80, 0), lean: 24, nod: -14, twist: -12, arm: Arm.to(V(.54, .94, .10), pole: V(0, -.3, 1), thumb: V(0, 1, 0)), armL: Arm(34, 20, 70, rot: -20, hand: Hand.open), leg: Leg.foot(V(-.52, 0, .14), heel: 30, out: 8), legL: Leg.foot(V(.14, 0, .14), out: 6)),
    const Pose(hip: V(-.16, .82, 0), lean: 14, nod: -8, twist: 16, arm: Arm.to(V(-.02, 1.00, .22), pole: V(-1, -.3, .5), thumb: V(0, 1, 0)), armL: Arm(34, 20, 70, rot: -20, hand: Hand.open), leg: Leg.foot(V(-.52, 0, .14), heel: 30, out: 8), legL: Leg.foot(V(.14, 0, .14), out: 6)),
  ], props: (s, b, t) {
    const p = V(1.12, .30, .08);
    final g = b.grip[1]!;
    stirrup(s, g, p);
    tower(s, p, g.c + (p - g.c).unit * .115, h: 1.35, back: .16, lift: .2 * t);
  }),
  Fig('remo-maquina-alto', 'Leverage High Row', az: -34, m: 'lats;middle back,biceps', poses: [
    _seated(const Arm.to(V(.50, 1.46, .30), pole: V(0, -1, 1), thumb: V(0, .6, -1)), lean: 2),
    _seated(const Arm.to(V(.10, 1.10, .36), pole: V(-.6, -1, .7), thumb: V(0, .6, -1)), lean: -8),
  ], props: (s, b, t) {
    _latStation(s);
    for (final k in const [1, -1]) {
      lever(s, b.grip[k]!, V(.10, 2.04, .46 * k), z: .12);
      rod(s, V(.10, 2.04, .46 * k), V(.66, .03, .46 * k), .026);
    }
    rod(s, const V(.10, 2.04, -.46), const V(.10, 2.04, .46), .022);
  }),
  Fig('remo-maquina-iso', 'Leverage Iso Row', az: -34, m: 'lats;middle back,biceps', poses: [
    sitting(const Arm.to(V(.56, .98, .22), pole: V(0, -.5, 1), thumb: V(0, 1, 0)), lean: 12),
    sitting(const Arm.to(V(.08, .92, .28), pole: V(-1, -.3, .5), thumb: V(0, 1, 0)), lean: 2),
  ], props: (s, b, t) {
    seat(s, y: .45, rest: false);
    box(s, b.chest.p(.155, .02, 0), .034, .20, .13, r: .026, deg: -8);
    rod(s, b.chest.p(.19, -.05, 0), const V(.52, .03, 0), .026);
    for (final k in const [1, -1]) {
      lever(s, b.grip[k]!, V(.74, .10, .32 * k), z: .08);
    }
  }),
  // ---- remo libre ----
  Fig('remo-barra', 'Bent Over Barbell Row', az: -30, m: _mid, poses: _rowPoses(.25, pro), props: (s, b, t) => bar(s, b)),
  Fig('remo-barra-supino', 'Reverse Grip Bent-Over Rows', az: 30, m: _mid, poses: _rowPoses(.20, sup, lean: 56), props: (s, b, t) => bar(s, b)),
  Fig('remo-smith', 'Smith Machine Bent Over Row', az: -30, m: _mid, poses: _rowPoses(.26, pro), props: (s, b, t) {
    bar(s, b, half: .80);
    smith(s, x: b.mid.x, z: .60);
  }),
  Fig('remo-mancuernas', 'Bent Over Two-Dumbbell Row', az: -30, m: _mid, poses: _rowPoses(.27, pro), props: (s, b, t) => dbs(s, b)),
  Fig('remo-mancuernas-neutro', 'Bent Over Two-Dumbbell Row With Palms In', az: 34, m: _mid, poses: _rowPoses(.24, const V(1, 0, 0)), props: (s, b, t) => dbs(s, b)),
  Fig('remo-pesas', 'Two-Arm Kettlebell Row', az: 34, m: _mid, poses: _rowPoses(.22, const V(1, 0, 0)), props: (s, b, t) => kbs(s, b)),
  Fig('remo-pesas-alterno', 'Alternating Kettlebell Row', az: 34, m: _mid, poses: [
    for (final (r, l) in const [(true, false), (false, false), (false, true)])
      bentOver(_kbArm(r), l: _kbArm(l), twist: r ? 8 : (l ? -8 : 0)),
  ], key: 0, props: (s, b, t) => kbs(s, b)),
  Fig('remo-renegado', 'Alternating Renegade Row', az: 36, el: 14, m: 'middle back;lats,abdominals,triceps', poses: [
    for (final (r, l) in const [(true, false), (false, false), (false, true)]) plank(60, _renegade(r), l: _renegade(l), z: .16),
  ], key: 0, props: (s, b, t) {
    for (final k in const [1, -1]) {
      kettlebell(s, b.grip[k]!.c, const V(1, 0, 0), const V(0, -1, 0), r: .082);
    }
  }),
  Fig('remo-una-mancuerna', 'One-Arm Dumbbell Row', az: 26, m: _mid, poses: [_onKnee(_oneDown), _onKnee(_oneUp)], props: (s, b, t) {
    _kneeBench(s);
    dbs(s, b, only: 1);
  }),
  Fig('remo-una-pesa', 'One-Arm Kettlebell Row', az: 26, m: _mid, poses: [_onKnee(_oneDown), _onKnee(_oneUp)], props: (s, b, t) {
    _kneeBench(s);
    kbs(s, b, only: 1);
  }),
  Fig('remo-inclinado-mancuernas', 'Dumbbell Incline Row', az: -34, el: 14, m: _mid, poses: [
    proneIncline(const Arm.to(V(.34, .28, .24), pole: V(0, 0, 1), thumb: V(1, 0, 0))), proneIncline(const Arm.to(V(.10, .74, .27), pole: V(-.4, 1, .5), thumb: V(1, 0, 0))),
  ], props: (s, b, t) {
    proneBench(s);
    dbs(s, b);
  }),
  Fig('remo-inclinado-barra', 'Incline Bench Pull', az: -34, el: 14, m: _mid, poses: [
    proneIncline(const Arm.to(V(.36, .28, .28), pole: V(0, 0, 1), thumb: pro)), proneIncline(const Arm.to(V(.30, .66, .34), pole: V(0, 1, 1), thumb: pro)),
  ], props: (s, b, t) {
    proneBench(s);
    bar(s, b, r: .12, half: .56);
  }),
  Fig('remo-banco-plano', 'Lying Cambered Barbell Row', az: -34, el: 16, m: _mid, poses: [
    proneFlat(const Arm.to(V(.34, .36, .30), pole: V(0, 0, 1), thumb: pro), y: .82), proneFlat(const Arm.to(V(.30, .63, .34), pole: V(0, 1, 1), thumb: pro), y: .82),
  ], props: (s, b, t) {
    proneFlatBench(s, y: .70);
    bar(s, b, r: .12, half: .56);
  }),
  Fig('encogimiento-espalda-media', 'Middle Back Shrug', az: -48, el: 16, m: 'middle back;traps', poses: [
    for (final (r, x, y) in const [(.07, .40, .28), (-.065, .30, .34)]) proneIncline(Arm.to(V(x, y, .25), pole: const V(0, 0, 1), thumb: const V(1, 0, 0)), reach: r),
  ], props: (s, b, t) {
    proneBench(s);
    dbs(s, b);
  }),
  Fig('remo-t-tumbado', 'Lying T-Bar Row', az: -30, el: 14, m: _mid, poses: [
    proneIncline(const Arm.to(V(.34, .34, .13), pole: V(0, 0, 1), thumb: V(1, 0, 0))), proneIncline(const Arm.to(V(.16, .66, .17), pole: V(-.4, 1, .6), thumb: V(1, 0, 0))),
  ], props: (s, b, t) {
    proneBench(s);
    final m = b.mid;
    final e = V(-1.0, .06, 0), d = (m - e).unit;
    s.prop(() {
      s.cyl(e, m + d * .22, .018, m: Mats.steel);
      s.box(world.at(e), .07, .05, .07, .02, m: Mats.frame);
      for (final k in const [-1.0, 1.0]) {
        s.cone(m, b.grip[k > 0 ? 1 : -1]!.c, .014, .014, m: Mats.frame);
      }
      s.cyl(m + d * .08, m + d * .14, .13, rd: .01, m: Mats.iron);
    });
  }),
  Fig('remo-barra-t', 'T-Bar Row with Handle|Bent Over Two-Arm Long Bar Row', az: 40, m: _mid, poses: [
    bentOver(_longLow, lean: 58), bentOver(_longHigh, lean: 58),
  ], props: (s, b, t) {
    final m = b.mid - up * .03;
    _tBar(s, m);
    vHandle(s, b, m);
  }),
  Fig('remo-barra-una-punta', 'Bent Over One-Arm Long Bar Row|One-Arm Long Bar Row', az: 40, m: _mid, poses: [
    for (final (a, q) in const [(_longLow, 0.0), (_longHigh, 1.0)])
      bentOver(a, l: const Arm.to(V(.16, .70, .16), pole: V(-.3, 0, 1), hand: Hand.open, thumb: V(0, 0, -1)), lean: 58, twist: 8 * q),
  ], props: (s, b, t) => _tBar(s, b.grip[1]!.c)),
  Fig('remo-de-pie-en-banco', 'Straight Bar Bench Mid Rows', az: -30, m: _mid, poses: _rowPoses(.25, pro, y: .44), props: (s, b, t) {
    bar(s, b, r: .12, half: .60);
    bench(s, x0: -.50, x1: .34, y: .44, hz: .26);
  }),
  // ---- remo con el propio peso ----
  Fig('remo-invertido', 'Inverted Row', az: 20, el: 12, m: _mid, poses: [
    for (final a in const [20.0, 41.0]) _under(a, Arm.to(const V(-.17, 1.10, .33), pole: const V(.3, -1, .9), thumb: pro)),
  ], props: (s, b, t) => pullBar(s, x: -.17, y: 1.10, half: .60)),
  Fig('remo-invertido-anillas', 'Inverted Row with Straps', az: 20, el: 12, m: _mid, poses: [
    for (final a in const [22.0, 40.0]) _under(a, Arm.to(const V(-.17, 1.10, .23), pole: const V(.2, -1, 1), thumb: V(-.4, 0, -1))),
  ], props: (s, b, t) {
    for (final k in const [1, -1]) {
      strap(s, b.grip[k]!, V(-.30, 2.3, .23 * k));
    }
    pullBar(s, x: -.30, y: 2.3, half: .50);
  }),
  Fig('remo-suspension', 'Suspended Row', az: 22, m: _mid, poses: [
    _under(52, Arm.to(const V(-.04, 1.28, .20), pole: const V(.1, -1, 1), thumb: V(0, 1, 0))),
    _under(68, Arm.to(const V(-.04, 1.28, .20), pole: const V(-.4, -1, .8), thumb: V(0, 1, 0))),
  ], props: (s, b, t) {
    for (final k in const [1, -1]) {
      strap(s, b.grip[k]!, V(-.62, 2.35, .14 * k));
    }
    post(s, -.98, h: 2.4);
    rod(s, const V(-.98, 2.35, 0), const V(-.62, 2.35, 0), .022);
    rod(s, const V(-.62, 2.35, -.16), const V(-.62, 2.35, .16), .022);
  }),
  Fig('remo-trineo', 'Sled Row', az: 24, m: 'middle back;lats,biceps,quadriceps', poses: [
    for (final (x, y, l, e) in const [(.37, 1.02, 14.0, V(0, -.4, 1)), (.0, .98, -2.0, V(-1, -.3, .5))])
      Pose(hip: const V(-.34, .72, 0), lean: l, nod: 2, arm: Arm.to(V(x, y, .16), pole: e, thumb: V(0, 1, 0)), leg: const Leg.foot(V(-.02, 0, .16), out: 10)),
  ], props: (s, b, t) {
    sled(s, 1.22, posts: false);
    for (final k in const [1, -1]) {
      final g = b.grip[k]!;
      band(s, g.c, V(.82, .08, .08 * k));
      rod(s, g.c - g.axis * .06, g.c + g.axis * .06, .015, m: Mats.grip);
    }
  }),
  Fig('azote-balon', 'Overhead Slam|One-Arm Medicine Ball Slam', az: 36, m: 'lats;abdominals,shoulders', poses: [
    const Pose(hip: V(0, .95, 0), lean: -8, arm: Arm.to(V(-.06, 2.04, .11), pole: V(.3, -.2, 1), hand: Hand.open, thumb: V(-1, 0, 0)), leg: Leg.foot(V(0, 0, .18), out: 14, heel: 30)),
    const Pose(hip: V(-.24, .62, 0), lean: 58, nod: -26, arm: Arm.to(V(.30, .34, .11), pole: V(-.2, 0, 1), hand: Hand.open, thumb: V(1, 0, 0)), leg: Leg.foot(V(0, 0, .18), out: 14)),
  ], props: (s, b, t) => ballAt(s, b.mid + V(.02, 0, 0), .115)),
];

Arm _kbArm(bool up_) => up_
    ? const Arm.to(V(.05, .84, .24), pole: V(-1, .6, .4), thumb: V(1, 0, 0))
    : const Arm.to(V(.24, .48, .22), pole: V(-.3, 0, 1), thumb: V(1, 0, 0));
Arm _renegade(bool up_) => up_
    ? const Arm.to(V(.14, .58, .22), pole: V(-1, 1, .3), thumb: V(1, 0, 0))
    : const Arm.to(V(.36, .235, .20), pole: V(-1, .1, .5), thumb: V(1, 0, 0));

List<Pose> _straight(double z, {double lean = 20}) => [
      for (final (x, y) in const [(.56, 1.52), (.14, .88)])
        Pose(hip: const V(-.16, .90, 0), lean: lean, nod: -12, arm: Arm.to(V(x, y, z), pole: const V(-.1, -.2, 1), thumb: pro), leg: const Leg.foot(V(0, 0, .15), out: 8)),
    ];

List<Pose> _kneelRow(bool both_) => [
      for (final (x, y, l, p) in const [(.56, 1.42, 16.0, V(0, -.4, 1)), (.13, 1.06, 6.0, V(-.6, -1, .5))])
        Pose(
          hip: const V(-.06, .52, 0),
          lean: l,
          arm: Arm.to(V(x, y, both_ ? .06 : .16), pole: p, thumb: V(0, 1, 0)),
          armL: both_ ? null : const Arm(10, 74, 14, hand: Hand.open),
          leg: Leg(l + 2, 3, 92, ankle: 170),
        ),
    ];

List<Pose> _muscleUp(bool kip) {
  const low = 1.92, z = .25;
  Arm at(V pole, {V thumb = const V(0, 0, -1)}) => Arm.to(const V(0, low, z), pole: pole, thumb: thumb);
  return [
    Pose(hip: V(kip ? -.16 : 0, .84, 0), lean: kip ? 10 : 0, arm: at(const V(.2, -1, 1)), leg: kip ? const Leg(-22, 4, 50, ankle: 120) : hangLegs),
    Pose(hip: V(.12, 1.36, 0), lean: kip ? -38 : -6, nod: kip ? -20 : -12, arm: at(const V(0, -1, .8)), leg: kip ? const Leg(68, 4, 30, ankle: 120) : hangLegs),
    Pose(hip: const V(-.22, 1.74, 0), lean: 30, nod: -16, arm: at(const V(-.6, 1, .6), thumb: const V(1, 0, 0)), leg: kip ? const Leg(46, 4, 50, ankle: 118) : hangLegs),
    Pose(hip: const V(-.02, 2.06, 0), lean: 6, nod: -6, arm: at(const V(-.3, 1, .6), thumb: const V(1, 0, 0)), leg: hangLegs),
  ];
}

void _rings(Scene s, Body b, double t) {
  for (final k in const [1, -1]) {
    final g = b.grip[k]!;
    s.offFrame(() => strap(s, g, V(g.c.x, 3.5, g.c.z), ring: true));
  }
}
