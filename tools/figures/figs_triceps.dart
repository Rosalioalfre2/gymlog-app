// Tríceps: extensiones acostado, sobre la cabeza, en polea, patadas y máquina.
import 'dart:math' as math;
import 'sdf.dart';
import 'body.dart';
import 'props.dart';
import 'fig.dart';
import 'figs_empuje.dart';
import 'figs_piernas.dart';

const standFeet = Leg.foot(V(0, 0, .13), out: 8);

/// De pie; pies a la anchura de la cadera.
Pose stand(Arm a, {Arm? l, double lean = 0, double x = 0, double y = .942, double twist = 0, double nod = 0, double bend = 0, double side = 0, double turn = 0, double shrug = 0, double reach = 0, Leg leg = standFeet, Leg? legL}) =>
    Pose(hip: V(x, y, 0), lean: lean, twist: twist, nod: nod, bend: bend, side: side, turn: turn, shrug: shrug, reach: reach, arm: a, armL: l, leg: leg, legL: legL);

/// Sentado en banco o asiento de máquina.
Pose sitting(Arm a, {Arm? l, double lean = 0, double nod = 0, double bend = 0, double shrug = 0, double side = 0, double twist = 0, double turn = 0, Leg leg = const Leg.foot(V(.42, 0, .19), out: 10), Leg? legL}) =>
    Pose(hip: const V(0, .55, 0), lean: lean, nod: nod, bend: bend, shrug: shrug, side: side, twist: twist, turn: turn, arm: a, armL: l, leg: leg, legL: legL);
void seatBench(Scene s) => bench(s, x0: -.52, x1: .20, hz: .16);

const elbowUp = V(.3, 1, .2);
const _hold = Arm(24, 60, 88, rot: -40, hand: Hand.open);
Arm _ov(double x, double y, double z, {V thumb = pro}) => Arm.to(V(x, y, z), pole: const V(.7, 1, .3), thumb: thumb);
const _pushUpR = V(.44, 1.98, 0);
Pose _pd(Arm a, {Arm? l}) => stand(a, l: l, lean: 10, x: -.04, nod: -4, leg: const Leg.foot(V(.06, 0, .11), out: 6), legL: const Leg.foot(V(-.12, 0, .11), out: 6));
const _kick0 = Arm(6, 180, 88, sup: 0), _kick1 = Arm(10, 180, 6, sup: 0);
Pose _bent(Arm a, {Arm? l, double lean = 68}) => Pose(hip: const V(-.20, .85, 0), lean: lean, nod: -18, arm: a, armL: l, leg: const Leg.foot(V(0, 0, .12), out: 6));
Pose _bentSit(Arm a, {Arm? l}) => Pose(hip: const V(0, .55, 0), lean: 62, nod: -14, arm: a, armL: l, leg: const Leg.foot(V(.36, 0, .13), out: 6));

final triceps = <Fig>[
  Fig('press-frances', 'EZ-Bar Skullcrusher|Lying Triceps Press', az: 34, el: 14, m: 'triceps', poses: [onBench(press(-.48, 1.13, .10)), onBench(press(-.74, .81, .10, pole: elbowUp))], props: (s, b, t) {
    flatBench(s);
    ezBar(s, b);
  }),
  Fig('press-frances-tras-cabeza', 'Lying Close-Grip Barbell Triceps Extension Behind The Head', az: 34, el: 14, m: 'triceps', poses: [onBench(press(-.56, 1.12, .10)), onBench(press(-.94, .72, .10, pole: elbowUp))], props: (s, b, t) {
    flatBench(s);
    bar(s, b, r: .12, half: .54);
  }),
  Fig('press-frances-menton', 'Lying Close-Grip Barbell Triceps Press To Chin', az: 34, el: 14, m: 'triceps', poses: [onBench(press(-.46, 1.13, .10)), onBench(press(-.60, .79, .10, pole: const V(1, .5, .2)))], props: (s, b, t) {
    flatBench(s);
    bar(s, b, r: .12, half: .54);
  }),
  Fig('press-frances-banda', 'Band Skull Crusher', az: 34, el: 14, m: 'triceps', poses: [onBench(press(-.74, .81, .13, pole: elbowUp)), onBench(press(-.48, 1.13, .13))], props: (s, b, t) {
    flatBench(s);
    for (final k in const [1, -1]) {
      band(s, b.grip[k]!.c, V(-1.10, .06, .05 * k));
      rod(s, b.grip[k]!.c - b.grip[k]!.axis * .06, b.grip[k]!.c + b.grip[k]!.axis * .06, .015, m: Mats.grip);
    }
    dumbbell(s, const V(-1.12, .06, 0), const V(0, 0, 1), r: .06);
  }),
  Fig('press-frances-mancuernas', 'Lying Dumbbell Tricep Extension|Dumbbell Tricep Extension -Pronated Grip', az: 36, el: 14, m: 'triceps', poses: [onBench(const Arm(94, 0, 8, sup: 0)), onBench(const Arm(100, 0, 112, sup: 0))], props: (s, b, t) {
    flatBench(s);
    dbs(s, b);
  }),
  Fig('press-frances-mancuerna-una', 'One Arm Pronated Dumbbell Triceps Extension|One Arm Supinated Dumbbell Triceps Extension', az: 36, el: 14, m: 'triceps', poses: [
    for (final a in const [Arm(94, 0, 8, sup: -90), Arm(100, 0, 112, sup: -90)]) onBench(a, l: const Arm.to(V(-.44, .98, .02), pole: V(.3, .2, 1), hand: Hand.open, thumb: V(0, 1, 0))),
  ], props: (s, b, t) {
    flatBench(s);
    dbs(s, b, only: 1);
  }),
  Fig('press-frances-cadenas', 'Chain Handle Extension', az: 36, el: 14, m: 'triceps', poses: [onBench(const Arm(100, 0, 108, sup: -60)), onBench(const Arm(94, 0, 8, sup: -60))], props: (s, b, t) {
    flatBench(s);
    for (final k in const [1, -1]) {
      final g = b.grip[k]!;
      rod(s, g.c - g.axis * .06, g.c + g.axis * .06, .015, m: Mats.grip);
      chain(s, g.c - up * .02, V(g.c.x, .03, g.c.z));
      chain(s, V(g.c.x - .02, .02, g.c.z), V(g.c.x - .20, .02, g.c.z + .04 * k));
    }
  }),
  Fig('press-frances-polea', 'Cable Lying Triceps Extension', az: 32, el: 14, m: 'triceps', poses: [onBench(press(-.74, .81, .12, pole: elbowUp)), onBench(press(-.50, 1.13, .12))], props: (s, b, t) {
    flatBench(s);
    handleBar(s, b, half: .20);
    tower(s, const V(-1.22, .18, 0), b.mid, h: 1.5);
  }),
  Fig('press-frances-cuerda', 'Low Cable Triceps Extension', az: 32, el: 14, m: 'triceps', poses: [onBench(press(-.76, .82, .07, pole: elbowUp, thumb: const V(0, -1, 0))), onBench(press(-.48, 1.12, .10, thumb: neutralUp))], props: (s, b, t) {
    flatBench(s);
    final k = b.mid + (const V(-1.22, .18, 0) - b.mid).unit * .15;
    ropeGrip(s, b, k);
    tower(s, const V(-1.22, .18, 0), k, h: 1.5);
  }),
  Fig('press-frances-declinado-mancuernas', 'Decline Dumbbell Triceps Extension', az: 36, el: 14, m: 'triceps', poses: [onDecline(const Arm(84, 0, 8, sup: 0)), onDecline(const Arm(92, 0, 112, sup: 0))], props: (s, b, t) {
    decBench(s);
    dbs(s, b);
  }),
  Fig('press-frances-declinado', 'Decline EZ Bar Triceps Extension|Decline Close-Grip Bench To Skull Crusher', az: 36, el: 14, m: 'triceps', poses: [onDecline(press(-.46, 1.09, .10)), onDecline(press(-.72, .74, .10, pole: elbowUp))], props: (s, b, t) {
    decBench(s);
    ezBar(s, b);
  }),
  Fig('press-frances-inclinado', 'Incline Barbell Triceps Extension', az: 34, el: 12, m: 'triceps', poses: [onIncline(press(-.48, 1.44, .10)), onIncline(press(-.70, 1.04, .10, pole: const V(-.2, 1, .2)))], props: (s, b, t) {
    incBench(s);
    ezBar(s, b);
  }),
  Fig('press-frances-inclinado-polea', 'Cable Incline Triceps Extension', az: 32, el: 12, m: 'triceps', poses: [onIncline(press(-.70, 1.04, .10, pole: const V(-.2, 1, .2))), onIncline(press(-.44, 1.44, .10))], props: (s, b, t) {
    incBench(s);
    handleBar(s, b, half: .18);
    tower(s, const V(-1.12, .18, 0), b.mid, h: 1.6);
  }),
  Fig('press-tate', 'Tate Press', az: 52, el: 16, m: 'triceps;chest,shoulders', poses: [onBench(press(-.46, 1.11, .15)), onBench(press(-.42, .80, .055, pole: const V(.1, .7, 1), thumb: const V(0, -1, 0)))], props: (s, b, t) {
    flatBench(s);
    dbs(s, b);
  }),
  // ---- sobre la cabeza ----
  Fig('extension-triceps-barra', 'Standing Overhead Barbell Triceps Extension', az: 30, from: .62, m: 'triceps', poses: [stand(_ov(-.02, 2.02, .12)), stand(_ov(-.25, 1.52, .12))], props: (s, b, t) => bar(s, b, r: .12, half: .52)),
  Fig('extension-triceps-mancuerna', 'Standing Dumbbell Triceps Extension', az: 30, from: .62, m: 'triceps', poses: [stand(_ov(-.02, 1.98, .045, thumb: const V(-1, 0, -.6)).open()), stand(_ov(-.23, 1.54, .045, thumb: const V(0, -.2, -1)).open())], props: _oneDb),
  Fig('extension-triceps-sentado', 'Seated Triceps Press', az: 32, m: 'triceps', poses: [sitting(_ov(-.02, 1.60, .045, thumb: const V(-1, 0, -.6)).open()), sitting(_ov(-.23, 1.16, .045, thumb: const V(0, -.2, -1)).open())], props: (s, b, t) {
    seat(s, y: .45, back: 3, h: .42);
    _oneDb(s, b, t);
  }),
  Fig('extension-triceps-una', 'Standing One-Arm Dumbbell Triceps Extension|Dumbbell One-Arm Triceps Extension', az: 30, from: .62, m: 'triceps', poses: [
    for (final a in [_ov(-.02, 2.00, .15, thumb: const V(-1, 0, 0)), _ov(-.22, 1.55, .10, thumb: const V(0, -.4, -1))]) stand(a, l: _hold),
  ], props: (s, b, t) => dbs(s, b, only: 1)),
  Fig('extension-triceps-pesa', 'Kettlebell Overhead Triceps Extension', az: 30, from: .62, m: 'triceps', poses: [stand(_ov(-.02, 1.96, .05, thumb: const V(-.4, 0, -1))), stand(_ov(-.23, 1.56, .05, thumb: const V(0, .3, -1)))], props: (s, b, t) {
    final f = V.lerp((b.arm[1]!.c - b.arm[1]!.b).unit, (b.arm[-1]!.c - b.arm[-1]!.b).unit, .5);
    kettlebell(s, b.mid, const V(0, 0, 1), f);
  }),
  Fig('extension-triceps-cuerda', 'Cable Rope Overhead Triceps Extension|Triceps Overhead Extension with Rope', az: 28, m: 'triceps', poses: [
    for (final (x, y, z) in const [(-.24, 1.58, .06), (.06, 1.99, .12)]) stand(_ov(x, y, z, thumb: V(-.6, y > 1.7 ? .3 : -1, 0)), lean: 8, leg: const Leg.foot(V(.18, 0, .10), out: 4), legL: const Leg.foot(V(-.20, 0, .12), out: 8, heel: 18)),
  ], props: (s, b, t) {
    final k = b.mid + (const V(-.80, .18, 0) - b.mid).unit * .15;
    ropeGrip(s, b, k);
    tower(s, const V(-.80, .18, 0), k, h: 1.9);
  }),
  Fig('extension-triceps-polea-una', 'Standing Low-Pulley One-Arm Triceps Extension', az: 28, m: 'triceps', poses: [
    for (final (x, y, z) in const [(-.23, 1.57, .12), (.02, 1.99, .16)]) stand(_ov(x, y, z, thumb: V(-.6, y > 1.7 ? .3 : -1, -.4)), l: _hold, lean: 4),
  ], props: (s, b, t) {
    const p = V(-.80, .18, .08);
    final g = b.grip[1]!;
    stirrup(s, g, p);
    tower(s, p, g.c + (p - g.c).unit * .115, h: 1.9);
  }),
  Fig('extension-triceps-toalla', 'Standing Towel Triceps Extension', az: 24, from: .4, m: 'triceps', poses: [stand(_ov(-.24, 1.57, .035, thumb: const V(0, -1, 0))), stand(_ov(-.03, 1.99, .035, thumb: const V(-1, .2, 0)))], props: (s, b, t) {
    s.prop(() => s.cone(b.mid, V(-.34, .92, 0), .020, .026, m: Mats.sole));
  }),
  Fig('extension-triceps-banda', 'Speed Band Overhead Triceps', az: 28, m: 'triceps', poses: [stand(_ov(-.24, 1.56, .10)), stand(_ov(-.02, 2.00, .10))], props: (s, b, t) {
    for (final k in const [1, -1]) {
      band(s, b.grip[k]!.c, V(-.10, .02, .08 * k));
    }
    handleBar(s, b, half: .16);
  }),
  Fig('trineo-triceps', 'Sled Overhead Triceps Extension', az: 28, m: 'triceps;shoulders', poses: [
    for (final (x, y) in const [(-.20, 1.60), (.16, 1.94)]) stand(_ov(x, y, .06, thumb: V(-.6, y > 1.7 ? .3 : -1, 0)), lean: 12, leg: const Leg.foot(V(.22, 0, .10), out: 4), legL: const Leg.foot(V(-.22, 0, .12), out: 8, heel: 20)),
  ], props: (s, b, t) {
    sled(s, -1.05, posts: false);
    for (final k in const [1, -1]) {
      final g = b.grip[k]!;
      rod(s, g.c - g.axis * .06, g.c + g.axis * .06, .015, m: Mats.grip);
      band(s, g.c, V(-.67, .08, .16 * k));
    }
  }),
  Fig('extension-triceps-arrodillado', 'Kneeling Cable Triceps Extension', az: 32, el: 13, m: 'triceps', poses: [
    for (final (x, y, p) in const [(.36, .90, V(1, -.4, .2)), (.74, .56, V(.2, -1, .2))]) Pose(hip: const V(-.30, .52, 0), lean: 60, nod: -4, arm: Arm.to(V(x, y, .12), pole: p, thumb: pro), leg: const Leg(62, 0, 92, ankle: 165)),
  ], props: (s, b, t) {
    bench(s, x0: .20, x1: .52, hz: .50);
    handleBar(s, b, half: .18);
    tower(s, const V(-1.05, 1.86, 0), b.mid, h: 1.98);
    floorMat(s, x0: -.92, x1: .10);
  }),
  // ---- polea alta ----
  Fig('jalon-triceps', 'Triceps Pushdown', az: 20, from: .55, m: 'triceps', poses: [_pd(const Arm.to(V(.33, 1.16, .12), pole: V(-1, -.6, .15), thumb: pro)), _pd(const Arm.to(V(.21, .79, .12), pole: V(-1, -.4, .15), thumb: pro))], props: (s, b, t) {
    handleBar(s, b, half: .22, from: _pushUpR);
    tower(s, _pushUpR, b.mid, back: .22, lift: .2 * t);
  }),
  Fig('jalon-triceps-cuerda', 'Triceps Pushdown - Rope Attachment', az: 20, from: .55, m: 'triceps', poses: [_pd(const Arm.to(V(.33, 1.14, .055), pole: V(-1, -.6, .15), thumb: V(.2, 1, 0))), _pd(const Arm.to(V(.18, .78, .19), pole: V(-1, -.4, .15), thumb: V(.7, 1, 0)))], props: (s, b, t) {
    final k = V(mix(.36, .27, t), mix(1.28, 1.0, t), 0);
    ropeGrip(s, b, k);
    tower(s, _pushUpR, k, back: .22, lift: .2 * t);
  }),
  Fig('jalon-triceps-v', 'Triceps Pushdown - V-Bar Attachment', az: 20, from: .55, m: 'triceps', poses: [_pd(const Arm.to(V(.33, 1.14, .085), pole: V(-1, -.6, .15), thumb: V(.3, .8, -1))), _pd(const Arm.to(V(.21, .78, .085), pole: V(-1, -.4, .15), thumb: V(.8, .4, -1)))], props: (s, b, t) {
    final k = b.mid + (_pushUpR - b.mid).unit * .09;
    s.prop(() {
      for (final q in const [1, -1]) {
        final g = b.grip[q]!;
        s.cone(k, g.c - g.axis * .05, .015, .015, k: .006, m: Mats.steel);
      }
    });
    tower(s, _pushUpR, k, back: .22, lift: .2 * t);
  }),
  Fig('jalon-triceps-supino', 'Reverse Grip Triceps Pushdown', az: 20, from: .55, m: 'triceps', poses: [_pd(const Arm.to(V(.33, 1.16, .13), pole: V(-1, -.6, .15), thumb: sup)), _pd(const Arm.to(V(.23, .79, .13), pole: V(-1, -.4, .15), thumb: sup))], props: (s, b, t) {
    handleBar(s, b, half: .22, from: _pushUpR);
    tower(s, _pushUpR, b.mid, back: .22, lift: .2 * t);
  }),
  Fig('jalon-triceps-una', 'Cable One Arm Tricep Extension', az: 20, from: .55, m: 'triceps', poses: [
    for (final (x, y) in const [(.33, 1.16), (.20, .79)]) _pd(Arm.to(V(x, y, .15), pole: const V(-1, -.5, .15), thumb: sup), l: _hold),
  ], props: (s, b, t) {
    const p = V(.44, 1.98, .10);
    final g = b.grip[1]!;
    stirrup(s, g, p);
    tower(s, p, g.c + (p - g.c).unit * .115, back: .22, lift: .2 * t, face: const V(-1, 0, 0));
  }),
  // ---- patadas ----
  Fig('patada-triceps', 'Tricep Dumbbell Kickback|Standing Bent-Over Two-Arm Dumbbell Triceps Extension', az: 28, m: 'triceps', poses: [_bent(_kick0), _bent(_kick1)], props: (s, b, t) => dbs(s, b)),
  Fig('patada-triceps-una', 'Standing Bent-Over One-Arm Dumbbell Triceps Extension', az: 28, m: 'triceps', poses: [
    for (final a in const [_kick0, _kick1]) _bent(a, l: const Arm.to(V(.05, .56, .13), pole: V(-.2, 0, 1), hand: Hand.open, thumb: pro)),
  ], props: (s, b, t) => dbs(s, b, only: 1)),
  Fig('patada-triceps-sentado', 'Seated Bent-Over Two-Arm Dumbbell Triceps Extension', az: 28, m: 'triceps', poses: [_bentSit(_kick0), _bentSit(_kick1)], props: (s, b, t) {
    seatBench(s);
    dbs(s, b);
  }),
  Fig('patada-triceps-sentado-una', 'Seated Bent-Over One-Arm Dumbbell Triceps Extension', az: 28, m: 'triceps', poses: [
    for (final a in const [_kick0, _kick1]) _bentSit(a, l: const Arm.to(V(.36, .56, .13), pole: V(-.2, 0, 1), hand: Hand.open, thumb: pro)),
  ], props: (s, b, t) {
    seatBench(s);
    dbs(s, b, only: 1);
  }),
  // ---- máquina y peso corporal ----
  Fig('maquina-triceps', 'Machine Triceps Extension', az: 36, m: 'triceps', poses: [
    for (final e in const [118.0, 14.0]) sitting(Arm(58, 0, e, sup: -20), lean: 6, nod: -4),
  ], props: (s, b, t) {
    seat(s, y: .45, back: 0, h: .30);
    final u = (b.arm[1]!.b - b.arm[1]!.a).unit, n = u.cross(const V(0, 0, 1));
    final c = V(b.arm[1]!.b.x, b.arm[1]!.b.y, 0) - u * .08 + n * .075;
    s.prop(() => s.box(F(c, u, -n, const V(0, 0, 1)), .13, .030, .25, .022));
    rod(s, c + n * .03, V(c.x + .06, .04, 0), .030);
    box(s, V(c.x + .06, .022, 0), .20, .022, .20, m: Mats.frame);
    for (final k in const [1, -1]) {
      final g = b.grip[k]!, e = b.arm[k]!.b;
      final o = V(0, 0, .07 * k);
      rod(s, g.c - g.axis * .055, g.c + g.axis * .055, .0155, m: Mats.grip);
      rod(s, g.c + o * .8, e + o, .017);
      rod(s, g.c, g.c + o * .8, .014);
    }
    stack(s, const V(-.42, 0, 0), h: 1.35, lift: .22 * t);
  }),
  Fig('plancha-a-flexion', 'Body-Up', az: 32, el: 12, m: 'triceps;abdominals,chest,shoulders', poses: [
    plank(81.5, const Arm.to(V(.80, .012, .19), pole: V(-.2, -1, 0), hand: Hand.flat)), plank(70.7, palm(.47, 0, .20)),
  ]),
  Fig('press-triceps-barra-fija', 'Body Tricep Press', az: 30, m: 'triceps;shoulders,abdominals', poses: [
    for (final l in const [36.0, 44.0]) plank(l, const Arm.to(V(.36, 1.0, .19), pole: V(.4, -1, .4), thumb: pro)),
  ], props: (s, b, t) {
    pullBar(s, x: .36, y: 1.0, half: .50);
  }),
];

void _oneDb(Scene s, Body b, double t) {
  final f = V.lerp((b.arm[1]!.c - b.arm[1]!.b).unit, (b.arm[-1]!.c - b.arm[-1]!.b).unit, .5).unit;
  dumbbell(s, b.mid + f * .02, f, r: .060);
}

extension ArmX on Arm {
  Arm open() => Arm.to(to!, chest: chest, pole: pole, thumb: thumb, hand: Hand.open);
}

/// Ángulo en radianes.
double rad(double d) => d * math.pi / 180;
