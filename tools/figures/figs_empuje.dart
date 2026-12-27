// Pecho y press: bancas, aperturas, poleas, máquinas, flexiones, fondos y lanzamientos.
import 'dart:math' as math;
import 'sdf.dart';
import 'body.dart';
import 'props.dart';
import 'fig.dart';
import 'figs_piernas.dart';

const neutralUp = V(-1, 0, 0); // acostado: pulgares hacia la cabeza, palmas enfrentadas
const benchLeg = Leg.foot(V(.44, 0, .22), out: 10);
const floorLeg = Leg.foot(V(.46, 0, .15), out: 6, pole: V(.2, 1, .1));

/// Acostado boca arriba en banco plano.
Pose onBench(Arm a, {Arm? l, Leg leg = benchLeg}) => Pose(hip: const V(0, .54, 0), lean: -90, nod: 4, arm: a, armL: l, leg: leg);
Pose onFloor(Arm a, {Arm? l, Leg leg = floorLeg}) => Pose(hip: const V(0, .11, 0), lean: -90, nod: 4, arm: a, armL: l, leg: leg);
Pose onIncline(Arm a, {Arm? l}) => Pose(hip: const V(0, .54, 0), lean: -52, nod: 8, arm: a, armL: l, leg: const Leg.foot(V(.44, 0, .22), out: 10));
Pose onDecline(Arm a, {Arm? l}) => Pose(hip: const V(0, .60, 0), lean: -105, nod: 6, arm: a, armL: l, leg: const Leg.foot(V(.50, .35, .12), tip: 20, out: 0, pole: V(0, 1, 0)));
Arm press(double x, double y, double z, {V thumb = pro, V pole = const V(.4, -1, .9)}) => Arm.to(V(x, y, z), pole: pole, thumb: thumb);

void flatBench(Scene s) => bench(s, x0: -.86, x1: .20);
void incBench(Scene s) => inclineBench(s, const V(-.085, .44, 0), 38);
void decBench(Scene s) => declineBench(s, const V(0, .60, 0), -105);
void _mat(Scene s) => floorMat(s, x0: -.92, x1: .70);

/// Tabla: talones arriba, cuerpo recto a [lean]°.
Pose plank(double lean, Arm arm, {Arm? l, double x = -1.0, double y = 0, double z = .07, double nod = -14}) {
  final a = lean * math.pi / 180;
  return Pose(hip: V(x + .18 + .87 * math.sin(a), y + .137 + .87 * math.cos(a), 0), lean: lean, nod: nod, arm: arm, armL: l, leg: Leg.foot(V(x, y, z), heel: 80, out: 0, pole: const V(0, -1, 0)));
}

Arm palm(double x, double y, double z, {V fingers = const V(1, 0, 0), V pole = const V(-1, .3, .8)}) => Arm.to(V(x, y, z), hand: Hand.flat, fingers: fingers, pole: pole);
List<Pose> pushup(double z, {V pole = const V(-1, .3, .8), V fingers = const V(1, 0, 0), double x = .47, double y = 0, double up = 70.7, double down = 87.3, double fy = 0}) =>
    [for (final l in [up, down]) plank(l, palm(x, y, z, pole: pole, fingers: fingers), y: fy)];

const _fly0 = Arm(90, 6, 18, rot: -84, thumb: neutralUp), _fly1 = Arm(90, 86, 26, rot: -4, thumb: neutralUp);
void _stirrups(Scene s, Body b, V Function(int k) p, {bool towers = true, double h = 2.05, V Function(int k)? face, double back = .13}) {
  for (final k in const [1, -1]) {
    final g = b.grip[k]!, q = p(k);
    final e = g.c + (q - g.c).unit * .115;
    stirrup(s, g, q);
    towers ? tower(s, q, e, h: h, face: face?.call(k), back: back) : cable(s, q, e);
  }
}

// aparato de press sentado
Pose _sit(Arm a, {double lean = -8, Leg leg = const Leg.foot(V(.42, 0, .20), out: 10)}) => Pose(hip: const V(0, .55, 0), lean: lean, nod: 2, arm: a, leg: leg);
const _hugKnees = Leg(8, 6, 84, ankle: 130);

final pecho = <Fig>[
  Fig('press-banca', 'Barbell Bench Press - Medium Grip', az: 44, el: 16, key: .5, m: 'chest;shoulders,triceps', poses: [onBench(press(-.47, 1.13, .30)), onBench(press(-.39, .70, .32))], props: (s, b, t) {
    flatBench(s);
    bar(s, b);
  }),
  Fig('press-banca-ancho', 'Wide-Grip Barbell Bench Press', az: 50, el: 16, key: .5, m: 'chest;shoulders,triceps', poses: [onBench(press(-.47, 1.07, .44)), onBench(press(-.42, .70, .44))], props: (s, b, t) {
    flatBench(s);
    bar(s, b, half: .72);
  }),
  Fig('press-banca-cuello', 'Barbell Guillotine Bench Press|Neck Press', az: 44, el: 16, key: 1, m: 'chest;shoulders,triceps', poses: [onBench(press(-.50, 1.12, .32)), onBench(press(-.58, .72, .34, pole: const V(-.1, -1, 1)))], props: (s, b, t) {
    flatBench(s);
    bar(s, b);
  }),
  Fig('press-banca-bandas', 'Bench Press - With Bands', az: 44, el: 16, key: 0, m: 'chest;shoulders,triceps', poses: [onBench(press(-.47, 1.10, .22)), onBench(press(-.40, .74, .36))], props: (s, b, t) {
    flatBench(s);
    for (final k in const [1, -1]) {
      band(s, b.grip[k]!.c, V(-.72, .05, .08 * k));
      rod(s, b.grip[k]!.c - b.grip[k]!.axis * .06, b.grip[k]!.c + b.grip[k]!.axis * .06, .015, m: Mats.grip);
    }
  }),
  Fig('press-banca-triceps', 'Bench Press - Powerlifting|Reverse Band Bench Press', az: 36, el: 14, key: .5, m: 'triceps;chest,shoulders', poses: [onBench(press(-.47, 1.13, .28)), onBench(press(-.38, .70, .30, pole: const V(.8, -1, .6)))], props: (s, b, t) {
    flatBench(s);
    bar(s, b);
  }),
  Fig('press-banca-cadenas', 'Bench Press with Chains', az: 40, el: 14, key: .5, m: 'triceps;chest,shoulders', poses: [onBench(press(-.47, 1.13, .28)), onBench(press(-.38, .70, .30, pole: const V(.8, -1, .6)))], props: (s, b, t) {
    flatBench(s);
    bar(s, b);
    for (final k in const [1.0, -1.0]) {
      final e = b.mid + b.barAxis * (.44 * k);
      chain(s, e, V(e.x, .03, e.z));
      chain(s, V(e.x + .02, .02, e.z), V(e.x + .22, .02, e.z + .03 * k));
    }
  }),
  Fig('press-cerrado', 'Close-Grip Barbell Bench Press|Close-Grip EZ-Bar Press', az: 38, el: 15, key: .5, m: 'triceps;chest,shoulders', poses: [onBench(press(-.46, 1.14, .13)), onBench(press(-.36, .71, .13, pole: const V(1, -.7, .4)))], props: (s, b, t) {
    flatBench(s);
    bar(s, b);
  }),
  Fig('press-cerrado-smith', 'Smith Machine Close-Grip Bench Press', az: 44, el: 14, key: .5, m: 'triceps;chest,shoulders', poses: [onBench(press(-.42, 1.14, .13)), onBench(press(-.42, .71, .13, pole: const V(1, -.7, .4)))], props: (s, b, t) {
    flatBench(s);
    bar(s, b, half: .80);
    smith(s, x: -.42, h: 1.55, z: .60);
  }),
  Fig('press-supino', 'Reverse Triceps Bench Press', az: 38, el: 15, key: .5, m: 'triceps;chest,shoulders', poses: [onBench(press(-.44, 1.13, .20, thumb: sup)), onBench(press(-.32, .72, .20, thumb: sup, pole: const V(1, -.7, .3)))], props: (s, b, t) {
    flatBench(s);
    bar(s, b);
  }),
  Fig('press-jm', 'JM Press', az: 34, el: 14, key: .5, m: 'triceps;chest,shoulders', poses: [onBench(press(-.48, 1.13, .16)), onBench(press(-.60, .80, .16, pole: const V(1, -.1, .3)))], props: (s, b, t) {
    flatBench(s);
    bar(s, b);
  }),
  Fig('press-tabla', 'Board Press', az: 40, el: 14, key: 1, m: 'triceps;chest,shoulders', poses: [onBench(press(-.47, 1.13, .28)), onBench(press(-.38, .79, .30, pole: const V(.7, -1, .7)))], props: (s, b, t) {
    flatBench(s);
    bar(s, b);
    box(s, const V(-.36, .712, 0), .15, .045, .065, m: Mats.wood);
  }),
  Fig('press-pines', 'Pin Presses', az: 42, el: 14, key: 0, m: 'triceps;chest,shoulders', poses: [onBench(press(-.42, .78, .28, pole: const V(.7, -1, .7))), onBench(press(-.46, 1.13, .28))], props: (s, b, t) {
    flatBench(s);
    bar(s, b, half: .72);
    for (final k in const [-1.0, 1.0]) {
      box(s, V(-.42, .752, .46 * k), .28, .014, .020, m: Mats.frame);
      for (final x in const [-.68, -.16]) {
        box(s, V(x, .60, .46 * k), .022, .60, .022, m: Mats.frame);
      }
    }
  }),
  // ---- suelo ----
  Fig('press-suelo', 'Floor Press|Floor Press with Chains', az: 40, el: 17, key: .5, m: 'triceps;chest,shoulders', poses: [onFloor(press(-.46, .70, .27)), onFloor(press(-.40, .335, .30, pole: const V(.5, -.6, 1)))], props: (s, b, t) {
    _mat(s);
    bar(s, b);
  }),
  Fig('press-suelo-mancuernas', 'Dumbbell Floor Press', az: 40, el: 17, key: .5, m: 'triceps;chest,shoulders', poses: [onFloor(press(-.46, .70, .20)), onFloor(press(-.42, .335, .34, pole: const V(.5, -.6, 1)))], props: (s, b, t) {
    _mat(s);
    dbs(s, b);
  }),
  Fig('press-suelo-una-barra', 'One Arm Floor Press', az: 38, el: 17, key: .5, m: 'triceps;chest,shoulders', poses: [
    for (final (y, z) in const [(.70, .20), (.335, .32)]) onFloor(press(-.44, y, z, thumb: neutralUp, pole: const V(.5, -.6, 1)), l: const Arm(30, 90, 6, hand: Hand.flat, sup: -90)),
  ], props: (s, b, t) {
    _mat(s);
    bar(s, b, at: b.grip[1]!.c, axis: const V(1, 0, 0), half: .60, r: .13);
  }),
  Fig('press-suelo-pesa', 'One-Arm Kettlebell Floor Press|Extended Range One-Arm Kettlebell Floor Press|Leg-Over Floor Press', az: 38, el: 17, key: 1, m: 'chest;triceps,shoulders', poses: [
    for (final (y, z) in const [(.36, .33), (.71, .20)]) onFloor(press(-.44, y, z, pole: const V(.5, -.6, 1)), l: const Arm(38, 90, 6, hand: Hand.flat, sup: -90)),
  ], props: (s, b, t) {
    _mat(s);
    kbs(s, b, only: 1, rack: true);
  }),
  Fig('press-suelo-alterno', 'Alternating Floor Press', az: 40, el: 17, key: 0, m: 'chest;triceps,shoulders', poses: [
    for (final (y, z, y2, z2) in const [(.36, .33, .71, .20), (.71, .20, .36, .33)]) onFloor(press(-.44, y, z, pole: const V(.5, -.6, 1)), l: press(-.44, y2, z2, pole: const V(.5, -.6, 1))),
  ], props: (s, b, t) {
    _mat(s);
    kbs(s, b, rack: true);
  }),
  // ---- mancuernas y Smith ----
  Fig('press-mancuernas', 'Dumbbell Bench Press', az: 44, el: 16, key: .5, m: 'chest;shoulders,triceps', poses: [onBench(press(-.47, 1.12, .18)), onBench(press(-.42, .72, .40))], props: (s, b, t) {
    flatBench(s);
    dbs(s, b);
  }),
  Fig('press-mancuernas-neutro', 'Dumbbell Bench Press with Neutral Grip', az: 42, el: 16, key: .5, m: 'chest;shoulders,triceps', poses: [onBench(press(-.47, 1.12, .19, thumb: neutralUp)), onBench(press(-.38, .72, .27, thumb: neutralUp, pole: const V(.8, -1, .35)))], props: (s, b, t) {
    flatBench(s);
    dbs(s, b);
  }),
  Fig('press-mancuernas-juntas', 'Close-Grip Dumbbell Press', az: 40, el: 16, key: .5, m: 'triceps;chest,shoulders', poses: [onBench(press(-.47, 1.13, .056, thumb: neutralUp)), onBench(press(-.37, .75, .056, thumb: neutralUp, pole: const V(.6, -.8, 1)))], props: (s, b, t) {
    flatBench(s);
    dbs(s, b);
  }),
  Fig('press-mancuerna-una', 'One Arm Dumbbell Bench Press', az: 42, el: 16, key: .5, m: 'chest;shoulders,triceps', poses: [
    for (final (y, z) in const [(1.12, .19), (.72, .40)]) onBench(press(-.45, y, z), l: const Arm(14, 40, 88, hand: Hand.open, sup: -90)),
  ], props: (s, b, t) {
    flatBench(s);
    dbs(s, b, only: 1);
  }),
  Fig('press-banca-smith', 'Smith Machine Bench Press', az: 46, el: 14, key: .5, m: 'chest;shoulders,triceps', poses: [onBench(press(-.42, 1.12, .30)), onBench(press(-.42, .70, .32))], props: (s, b, t) {
    flatBench(s);
    bar(s, b, half: .80);
    smith(s, x: -.42, h: 1.55, z: .60);
  }),
  // ---- inclinado y declinado ----
  Fig('press-inclinado-barra', 'Barbell Incline Bench Press - Medium Grip', az: 42, el: 12, key: .5, m: 'chestU;shoulders,triceps', poses: [onIncline(press(-.34, 1.42, .30)), onIncline(press(-.24, .95, .32))], props: (s, b, t) {
    incBench(s);
    bar(s, b);
  }),
  Fig('press-inclinado-smith', 'Smith Machine Incline Bench Press', az: 46, el: 12, key: .5, m: 'chestU;shoulders,triceps', poses: [onIncline(press(-.29, 1.41, .30)), onIncline(press(-.25, .95, .32))], props: (s, b, t) {
    incBench(s);
    bar(s, b, half: .80);
    smith(s, x: -.27, h: 1.75, z: .60);
  }),
  Fig('press-inclinado-mancuernas', 'Incline Dumbbell Press', az: 42, el: 12, key: .5, m: 'chestU;shoulders,triceps', poses: [onIncline(press(-.34, 1.40, .18)), onIncline(press(-.26, .97, .40))], props: (s, b, t) {
    incBench(s);
    dbs(s, b);
  }),
  Fig('press-inclinado-neutro', 'Incline Dumbbell Bench With Palms Facing In|Hammer Grip Incline DB Bench Press', az: 42, el: 12, key: .5, m: 'chestU;shoulders,triceps', poses: [
    onIncline(press(-.34, 1.40, .19, thumb: const V(-.8, .5, 0))), onIncline(press(-.22, .97, .27, thumb: const V(-.8, .5, 0), pole: const V(.8, -1, .35))),
  ], props: (s, b, t) {
    incBench(s);
    dbs(s, b);
  }),
  Fig('press-declinado-barra', 'Decline Barbell Bench Press|Wide-Grip Decline Barbell Bench Press', az: 42, el: 14, key: .5, m: 'chestL;shoulders,triceps', poses: [onDecline(press(-.45, 1.09, .32)), onDecline(press(-.36, .69, .34))], props: (s, b, t) {
    decBench(s);
    bar(s, b);
  }),
  Fig('press-declinado-smith', 'Decline Smith Press|Smith Machine Decline Press', az: 46, el: 14, key: .5, m: 'chestL;shoulders,triceps', poses: [onDecline(press(-.42, 1.09, .32)), onDecline(press(-.38, .69, .34))], props: (s, b, t) {
    decBench(s);
    bar(s, b, half: .80);
    smith(s, x: -.40, h: 1.55, z: .60);
  }),
  Fig('press-declinado-mancuernas', 'Decline Dumbbell Bench Press', az: 42, el: 14, key: .5, m: 'chestL;shoulders,triceps', poses: [onDecline(press(-.45, 1.08, .18)), onDecline(press(-.38, .70, .40))], props: (s, b, t) {
    decBench(s);
    dbs(s, b);
  }),
  Fig('press-cadenas', 'Chain Press', az: 44, el: 15, key: 0, m: 'chest;shoulders,triceps', poses: [onBench(press(-.47, 1.12, .20)), onBench(press(-.42, .74, .38))], props: (s, b, t) {
    flatBench(s);
    for (final k in const [1, -1]) {
      final g = b.grip[k]!;
      stirrup(s, g, g.c - up);
      chain(s, g.c - up * .12, V(g.c.x, .03, g.c.z));
      chain(s, V(g.c.x + .02, .02, g.c.z), V(g.c.x + .24, .02, g.c.z + .04 * k));
    }
  }),
  // ---- aperturas ----
  Fig('aperturas', 'Dumbbell Flyes', az: 48, el: 18, m: 'chest;shoulders', poses: [onBench(_fly0), onBench(_fly1)], props: (s, b, t) {
    flatBench(s);
    dbs(s, b);
  }),
  Fig('aperturas-una', 'One-Arm Flat Bench Dumbbell Flye', az: 48, el: 18, m: 'chest;shoulders', poses: [for (final a in const [_fly0, _fly1]) onBench(a, l: const Arm(14, 40, 88, hand: Hand.open, sup: -90))], props: (s, b, t) {
    flatBench(s);
    dbs(s, b, only: 1);
  }),
  Fig('aperturas-inclinadas', 'Incline Dumbbell Flyes|Incline Dumbbell Flyes - With A Twist', az: 48, el: 14, m: 'chestU;shoulders', poses: [onIncline(const Arm(104, 6, 18, rot: -84, thumb: V(-.8, .5, 0))), onIncline(const Arm(96, 86, 26, rot: -4, thumb: V(-.8, .5, 0)))], props: (s, b, t) {
    incBench(s);
    dbs(s, b);
  }),
  Fig('aperturas-declinadas', 'Decline Dumbbell Flyes', az: 48, el: 16, m: 'chestL;shoulders', poses: [onDecline(const Arm(78, 6, 18, rot: -84, thumb: neutralUp)), onDecline(const Arm(80, 86, 26, rot: -4, thumb: neutralUp))], props: (s, b, t) {
    decBench(s);
    dbs(s, b);
  }),
  Fig('aperturas-polea', 'Flat Bench Cable Flyes', az: 52, el: 16, m: 'chest;shoulders', poses: [onBench(_fly1), onBench(_fly0)], props: (s, b, t) {
    flatBench(s);
    _stirrups(s, b, (k) => V(-.46, .16, .98 * k), h: 1.3);
  }),
  Fig('aperturas-inclinadas-polea', 'Incline Cable Flye', az: 52, el: 14, m: 'chestU;shoulders', poses: [onIncline(const Arm(96, 86, 26, rot: -4, thumb: V(-.8, .5, 0))), onIncline(const Arm(104, 6, 18, rot: -84, thumb: V(-.8, .5, 0)))], props: (s, b, t) {
    incBench(s);
    _stirrups(s, b, (k) => V(-.34, .16, .98 * k), h: 1.5);
  }),
  Fig('cruce-poleas', 'Cable Crossover', az: 64, m: 'chest;shoulders', poses: [
    for (final (x, y, z) in const [(.02, 1.46, .70), (.44, .98, .045)])
      Pose(hip: const V(0, .90, 0), lean: 16, nod: -8, arm: Arm.to(V(x, y, z), pole: const V(-.6, .4, 1), thumb: const V(.8, .5, 0)), leg: const Leg.foot(V(.22, 0, .10), out: 6), legL: const Leg.foot(V(-.30, 0, .12), out: 8, heel: 20)),
  ], props: (s, b, t) => _stirrups(s, b, (k) => V(-.10, 1.96, 1.02 * k))),
  Fig('cruce-poleas-bajo', 'Low Cable Crossover', az: 64, m: 'chestU;shoulders', poses: [
    for (final (x, y, z) in const [(-.06, .86, .52), (.46, 1.40, .045)])
      Pose(hip: const V(0, .92, 0), lean: 6, arm: Arm.to(V(x, y, z), pole: const V(-.6, -.6, 1), thumb: V(.8, -.2 + (y > 1 ? 1 : 0), .3)), leg: const Leg.foot(V(.20, 0, .10), out: 6), legL: const Leg.foot(V(-.26, 0, .12), out: 8, heel: 18)),
  ], props: (s, b, t) => _stirrups(s, b, (k) => V(-.24, .16, 1.0 * k), h: 1.9)),
  Fig('cruce-polea-una', 'Single-Arm Cable Crossover', az: 64, m: 'chest;shoulders', poses: [
    for (final (x, y, z) in const [(.02, 1.46, .70), (.44, 1.02, .02)])
      Pose(hip: const V(0, .90, 0), lean: 14, nod: -6, twist: z > .1 ? 6 : -8, arm: Arm.to(V(x, y, z), pole: const V(-.6, .4, 1), thumb: const V(.8, .5, 0)), armL: const Arm(24, 60, 88, rot: -40, hand: Hand.open), leg: const Leg.foot(V(.22, 0, .10), out: 6), legL: const Leg.foot(V(-.30, 0, .12), out: 8, heel: 20)),
  ], props: (s, b, t) {
    final g = b.grip[1]!;
    const p = V(-.10, 1.96, 1.02);
    stirrup(s, g, p);
    tower(s, p, g.c + (p - g.c).unit * .115);
  }),
  Fig('cruz-polea', 'Cable Iron Cross', az: 72, m: 'chest;shoulders,lats', poses: [
    for (final a in const [Arm(98, 86, 8, sup: -90), Arm(14, 80, 6, sup: -70)]) Pose(hip: const V(0, .94, 0), arm: a, leg: const Leg.foot(V(0, 0, .15), out: 10)),
  ], props: (s, b, t) => _stirrups(s, b, (k) => V(-.04, 1.96, 1.12 * k))),
  Fig('cruce-bandas', 'Cross Over - With Bands', az: 60, m: 'chest;shoulders', poses: [
    for (final a in const [Arm(86, 84, 14, rot: 0, thumb: up), Arm(84, 2, 10, rot: 0, thumb: up)]) Pose(hip: const V(0, .92, 0), lean: 5, arm: a, leg: const Leg.foot(V(.18, 0, .10), out: 6), legL: const Leg.foot(V(-.24, 0, .12), out: 8, heel: 16)),
  ], props: (s, b, t) {
    post(s, -.86, h: 1.6);
    for (final k in const [1, -1]) {
      band(s, V(-.83, 1.36, .02 * k), b.grip[k]!.c);
      rod(s, b.grip[k]!.c - b.grip[k]!.axis * .06, b.grip[k]!.c + b.grip[k]!.axis * .06, .015, m: Mats.grip);
    }
  }),
  Fig('contractora', 'Butterfly', az: 56, el: 12, m: 'chest;shoulders', poses: [for (final p in const [82.0, 14.0]) _sit(Arm(86, p, 90, rot: 90, sup: -90), lean: -4)], props: (s, b, t) {
    seat(s, y: .45, back: 4, h: .78);
    for (final k in const [1, -1]) {
      final l = b.arm[k]!, f = (l.c - l.b).unit, u = (l.b - l.a).unit;
      final inn = f.cross(u).unit * (k == 1 ? 1.0 : -1.0); // cara que empuja
      final c = V.lerp(l.b, l.c, .52) + inn * .062;
      s.prop(() {
        s.box(F(c, f, inn, f.cross(inn)), .125, .022, .060, .018);
        s.cone(c - inn * -.03 - f * .10, V(-.16, 1.72, .12 * k), .018, .020, m: Mats.frame);
      });
    }
    s.prop(() {
      s.box(world.at(const V(-.30, .88, 0)), .030, .88, .045, .012, m: Mats.frame);
      s.box(world.at(const V(-.22, 1.74, 0)), .10, .030, .17, .012, m: Mats.frame);
    });
  }),
  Fig('vuelta-al-mundo', 'Around The Worlds', az: 52, el: 30, m: 'chest;shoulders', poses: [
    onBench(const Arm(12, 90, 10, thumb: V(0, 0, 1))), onBench(const Arm(90, 88, 10, thumb: V(-1, 0, 0))), onBench(const Arm(166, 90, 10, thumb: V(0, 0, -1))),
  ], key: .5, props: (s, b, t) {
    flatBench(s);
    dbs(s, b);
  }),
  Fig('aperturas-suelo', 'Bodyweight Flyes', az: 52, el: 14, m: 'chest;shoulders,abdominals', poses: [
    plank(66.5, const Arm.to(V(.45, .10, .16), pole: V(-1, .3, .6), thumb: V(1, 0, 0))), plank(76, const Arm.to(V(.48, .10, .52), pole: V(-1, .6, .3), thumb: V(1, 0, 0))),
  ], props: (s, b, t) {
    for (final k in const [1, -1]) {
      bar(s, b, at: b.grip[k]!.c, axis: const V(1, 0, 0), half: .30, r: .10, small: true);
    }
  }),
  // ---- pullover ----
  Fig('pullover-mancuerna', 'Bent-Arm Dumbbell Pullover|Straight-Arm Dumbbell Pullover', az: 34, el: 14, m: 'chest;lats,triceps', poses: [
    for (final (x, y) in const [(-.47, 1.10), (-1.04, .66)]) onBench(Arm.to(V(x, y, .040), pole: const V(-.3, .5, 1), hand: Hand.open, thumb: V(0, x < -1 ? 1 : 0, x < -1 ? -.4 : -1))),
  ], props: (s, b, t) {
    flatBench(s);
    final d = V.lerp((b.arm[1]!.c - b.arm[1]!.b).unit, (b.arm[-1]!.c - b.arm[-1]!.b).unit, .5).unit;
    dumbbell(s, b.mid + d * .02, d, r: .060);
  }),
  Fig('pullover-barra', 'Bent-Arm Barbell Pullover', az: 34, el: 14, m: 'lats;chest,triceps', poses: [
    for (final (x, y) in const [(-.47, 1.04), (-1.00, .64)]) onBench(Arm.to(V(x, y, .20), pole: const V(-.4, .6, .9), thumb: pro)),
  ], props: (s, b, t) {
    flatBench(s);
    bar(s, b, r: .13, half: .56);
  }),
  Fig('pullover-declinado', 'Wide-Grip Decline Barbell Pullover', az: 34, el: 14, m: 'chest;lats,triceps', poses: [
    for (final (x, y) in const [(-.45, 1.06), (-1.02, .52)]) onDecline(Arm.to(V(x, y, .34), pole: const V(-.4, .6, 1), thumb: pro)),
  ], props: (s, b, t) {
    decBench(s);
    bar(s, b, r: .13, half: .62);
  }),
  Fig('elevacion-pullover', 'Front Raise And Pullover', az: 32, el: 14, key: .75, m: 'chest;shoulders,lats', poses: [
    for (final (x, y) in const [(.06, .72), (-.46, 1.14), (-1.03, .64)]) onBench(Arm.to(V(x, y, .19), pole: const V(-.1, .3, 1), thumb: pro)),
  ], props: (s, b, t) {
    flatBench(s);
    bar(s, b, r: .13, half: .56);
  }),
  // ---- poleas y máquinas ----
  Fig('press-polea-sentado', 'Cable Chest Press', az: 40, m: 'chest;shoulders,triceps', poses: [for (final (x, z) in const [(.16, .32), (.56, .13)]) _sit(Arm.to(V(x, .98, z), pole: const V(-.3, -.5, 1), thumb: pro))], props: (s, b, t) {
    seat(s, y: .45, back: 8, h: .62);
    _stirrups(s, b, (k) => V(-.62, 1.00, .46 * k), h: 1.6, face: (k) => const V(1, 0, 0));
  }),
  Fig('press-polea-inclinado', 'Incline Cable Chest Press', az: 40, m: 'chestU;shoulders,triceps', poses: [for (final (x, y, z) in const [(.10, .98, .32), (.40, 1.30, .13)]) _sit(Arm.to(V(x, y, z), pole: const V(.1, -1, .9), thumb: pro), lean: -24)], props: (s, b, t) {
    seat(s, y: .45, back: 24, h: .66);
    _stirrups(s, b, (k) => V(-.62, .30, .46 * k), h: 1.6, face: (k) => const V(1, 0, 0));
  }),
  Fig('press-polea-pie', 'Standing Cable Chest Press', az: 40, m: 'chest;shoulders,triceps', poses: [
    for (final (x, z) in const [(.18, .33), (.62, .12)]) Pose(hip: const V(0, .90, 0), lean: 12, nod: -6, arm: Arm.to(V(x, 1.30, z), pole: const V(-.4, -.4, 1), thumb: pro), leg: const Leg.foot(V(.26, 0, .10), out: 6), legL: const Leg.foot(V(-.30, 0, .12), out: 8, heel: 22)),
  ], props: (s, b, t) => _stirrups(s, b, (k) => V(-.68, 1.40, .40 * k), h: 1.8, face: (k) => const V(1, 0, 0))),
  for (final (id, name, m, y0, y1, lean) in const [
    ('press-maquina', 'Leverage Chest Press|Machine Bench Press', 'chest;shoulders,triceps', .97, 1.00, -10.0),
    ('press-maquina-inclinado', 'Leverage Incline Chest Press', 'chestU;shoulders,triceps', 1.02, 1.28, -22.0),
    ('press-maquina-declinado', 'Leverage Decline Chest Press', 'chestL;shoulders,triceps', .86, .76, -10.0),
  ])
    Fig(id, name, az: 40, m: m, poses: [_sit(Arm.to(V(lean < -12 ? .06 : .14, y0, .31), pole: const V(-.4, -.5, 1), thumb: pro), lean: lean), _sit(Arm.to(V(lean < -12 ? .34 : .54, y1, .22), pole: const V(-.4, -.6, 1), thumb: pro), lean: lean)], props: (s, b, t) {
      seat(s, y: .45, back: -lean, h: .66);
      for (final k in const [1, -1]) {
        lever(s, b.grip[k]!, V(-.24, id == 'press-maquina-inclinado' ? .30 : 1.60, .40 * k));
        rod(s, V(-.24, id == 'press-maquina-inclinado' ? .30 : 1.60, .40 * k), V(-.40, .03, .34 * k), .024);
      }
      rod(s, V(-.24, id == 'press-maquina-inclinado' ? .30 : 1.60, -.40), V(-.24, id == 'press-maquina-inclinado' ? .30 : 1.60, .40), .022);
    }),
  // ---- flexiones ----
  Fig('flexiones', 'Pushups|Pushups (Close and Wide Hand Positions)', az: 34, el: 12, m: 'chest;shoulders,triceps', poses: pushup(.24)),
  Fig('flexiones-anchas', 'Push-Up Wide', az: 46, el: 14, m: 'chest;shoulders,triceps', poses: pushup(.40, pole: const V(-.4, .5, 1), up: 72.6)),
  Fig('flexiones-diamante', 'Push-Ups - Close Triceps Position', az: 42, el: 14, m: 'triceps;chest,shoulders', poses: pushup(.05, fingers: const V(1, 0, -.6), pole: const V(-1, .1, .5), x: .42)),
  Fig('flexiones-una-mano', 'Single-Arm Push-Up', az: 40, el: 12, m: 'chest;shoulders,triceps,abdominals', poses: [
    for (final l in const [70.7, 85.0]) plank(l, palm(.47, 0, .13), l: const Arm.to(V(-.115, -.34, .03), chest: true, pole: V(-.3, 0, 1), hand: Hand.open, thumb: V(0, 1, 0)), z: .26),
  ]),
  Fig('flexiones-pies-elevados', 'Decline Push-Up|Push-Ups With Feet Elevated', az: 32, el: 12, m: 'chestU;shoulders,triceps', poses: pushup(.24, up: 89.6, down: 105, fy: .44, x: .52), props: (s, b, t) => bench(s, x0: -1.45, x1: -.72)),
  Fig('flexiones-balon', 'Push-Ups With Feet On An Exercise Ball', az: 32, el: 12, m: 'chest;shoulders,triceps,abdominals', poses: pushup(.24, up: 92, down: 107.5, fy: .50, x: .52), props: (s, b, t) => ballAt(s, const V(-.92, .25, 0), .25)),
  for (final (id, name, z, m) in const [
    ('flexiones-inclinadas', 'Incline Push-Up|Incline Push-Up Medium', .22, 'chest;shoulders,triceps'),
    ('flexiones-inclinadas-anchas', 'Incline Push-Up Wide', .38, 'chest;shoulders,triceps'),
    ('flexiones-inclinadas-cerradas', 'Incline Push-Up Close-Grip', .09, 'triceps;chest,shoulders'),
  ])
    Fig(id, name, az: 34, el: 12, m: m, poses: pushup(z, y: .44, up: 49, down: 67, x: .20, pole: z < .1 ? const V(-1, -.2, .4) : const V(-1, .3, .9)), props: (s, b, t) => box(s, const V(.30, .22, 0), .20, .22, .48, r: .02)),
  Fig('flexiones-inclinadas-supinas', 'Incline Push-Up Reverse Grip', az: 34, el: 12, m: 'chest;shoulders,biceps', poses: [
    for (final l in const [46.0, 60.0]) plank(l, const Arm.to(V(.19, .56, .21), pole: V(-1, -.4, .3), thumb: sup)),
  ], props: (s, b, t) {
    bar(s, b, half: .74, r: .13);
    smith(s, x: .19, h: 1.3, z: .54);
  }),
  Fig('flexiones-mancuerna', 'Close-Grip Push-Up off of a Dumbbell', az: 36, el: 12, m: 'triceps;chest,shoulders', poses: [
    for (final l in const [65.5, 82.0]) plank(l, const Arm.to(V(.44, .125, .035), pole: V(-1, .1, .5), hand: Hand.flat, fingers: V(1, 0, -.4))),
  ], props: (s, b, t) => dumbbell(s, const V(.46, .062, 0), const V(0, 0, 1), r: .062)),
  Fig('flexiones-salto', 'Plyo Push-up|Clock Push-Up', az: 34, el: 12, m: 'chest;shoulders,triceps', poses: [
    pushup(.24).last, pushup(.24).first, plank(64, const Arm.to(V(.52, .13, .24), pole: V(-1, .3, .8), hand: Hand.flat)),
  ]),
  Fig('flexiones-cajas', 'Drop Push|Incline Push-Up Depth Jump', az: 40, el: 14, key: 0, m: 'chest;shoulders,triceps', poses: [
    plank(66.5, palm(.42, .16, .44)), plank(70, const Arm.to(V(.46, .12, .28), pole: V(-1, .3, .8), hand: Hand.flat)), plank(86, palm(.47, 0, .22)),
  ], props: (s, b, t) {
    for (final k in const [-1.0, 1.0]) {
      box(s, V(.44, .08, .46 * k), .17, .08, .13, r: .015, m: Mats.wood);
    }
  }),
  Fig('flexiones-pesa', 'Plyo Kettlebell Pushups', az: 40, el: 14, m: 'chest;shoulders,triceps', poses: [
    for (final l in const [71.0, 83.0]) plank(l, const Arm.to(V(.45, .215, .16), pole: V(-1, .3, .8), thumb: V(1, 0, 0)), l: palm(.45, 0, .30)),
  ], props: (s, b, t) => kettlebell(s, b.grip[1]!.c, b.grip[1]!.axis, const V(0, -1, 0), r: .082)),
  Fig('flexiones-trx', 'Suspended Push-Up', az: 34, el: 10, m: 'chest;shoulders,triceps,abdominals', poses: [
    for (final l in const [54.0, 72.0]) plank(l, const Arm.to(V(.28, .36, .25), pole: V(-1, .2, .8), thumb: pro)),
  ], props: (s, b, t) {
    for (final k in const [1, -1]) {
      strap(s, b.grip[k]!, V(.18, 1.95, .12 * k));
    }
    pullBar(s, x: .18, y: 1.96, half: .42, posts: false);
  }),
  Fig('flexion-plancha-lateral', 'Push Up to Side Plank', az: 40, el: 14, m: 'chest;shoulders,obliques,triceps', poses: [
    pushup(.24).last, pushup(.24).first,
    plank(70.7, const Arm(94, 90, 4, hand: Hand.open), l: palm(.47, 0, .0)).copy(spin: 84, hip: const V(0, .44, 0), leg: const Leg(0, 0, 0, ankle: 92)),
  ]),
  Fig('limpiaparabrisas-flexion', 'Isometric Wipers', az: 62, el: 14, m: 'chest;triceps,abdominals,shoulders', poses: [
    for (final z in const [-.10, .10]) plank(77, palm(.47, 0, .30 - z), l: palm(.47, 0, .30 + z)).copy(hip: V(.028, .333, z)),
  ]),
  // ---- fondos ----
  Fig('fondos', 'Dips - Chest Version', az: 36, from: .55, m: 'chestL;triceps,shoulders', poses: [
    for (final (x, y, l) in const [(-.12, 1.30, 24.0), (-.20, 1.02, 40.0)]) Pose(hip: V(x, y, 0), lean: l, nod: -6, arm: const Arm.to(V(.05, 1.15, .27), pole: V(-.6, .2, 1), thumb: V(1, 0, 0)), leg: _hugKnees),
  ], props: (s, b, t) => dipBars(s)),
  Fig('fondos-triceps', 'Dips - Triceps Version|Parallel Bar Dip', az: 32, from: .55, m: 'triceps;chest,shoulders', poses: [
    for (final (x, y, l) in const [(.0, 1.31, 3.0), (-.0, 1.01, 10.0)]) Pose(hip: V(x, y, 0), lean: l, arm: const Arm.to(V(.0, 1.15, .25), pole: V(-1, .2, .15), thumb: V(1, 0, 0)), leg: _hugKnees),
  ], props: (s, b, t) => dipBars(s, z: .25)),
  Fig('fondos-anillas', 'Ring Dips', az: 36, m: 'triceps;chest,shoulders', poses: [
    for (final (y, l) in const [(1.21, 4.0), (.90, 18.0)]) Pose(hip: V(-.02, y, 0), lean: l, arm: const Arm.to(V(.02, 1.05, .26), pole: V(-1, .2, .3), thumb: V(1, 0, 0)), leg: _hugKnees),
  ], props: (s, b, t) {
    for (final k in const [1, -1]) {
      strap(s, b.grip[k]!, V(.02, 2.25, .27 * k), ring: true);
    }
    pullBar(s, x: .02, y: 2.26, half: .46, posts: false);
  }),
  Fig('maquina-fondos', 'Dip Machine', az: 38, m: 'triceps;chest,shoulders', poses: [
    for (final y in const [.93, .60]) _sit(Arm.to(V(.04, y, .30), pole: const V(-1, .1, .25), thumb: const V(1, 0, 0)), lean: 0),
  ], props: (s, b, t) {
    seat(s, y: .45, back: 2, h: .62);
    for (final k in const [1, -1]) {
      lever(s, b.grip[k]!, V(-.56, .74, .36 * k), disc: false);
      rod(s, V(-.56, .74, .36 * k), V(-.56, .03, .30 * k), .024);
    }
    stack(s, const V(-.58, 0, 0), h: 1.35, lift: .22 * t);
  }),
  Fig('fondos-banco', 'Bench Dips', az: 28, m: 'triceps;chest,shoulders', poses: [
    for (final (y, l) in const [(.53, -4.0), (.25, 2.0)]) Pose(hip: V(.10, y, 0), lean: l, arm: const Arm.to(V(-.10, .44, .19), pole: V(-1, .2, .1), hand: Hand.flat), leg: const Leg.foot(V(.86, .0, .09), tip: 38, out: 4)),
  ], props: (s, b, t) {
    box(s, const V(-.20, .40, 0), .17, .04, .46, r: .026);
    for (final k in const [-1.0, 1.0]) {
      box(s, V(-.20, .18, .36 * k), .03, .18, .03, m: Mats.frame);
      box(s, V(-.20, .02, .36 * k), .16, .02, .03, m: Mats.frame);
    }
  }),
  Fig('fondos-banco-peso', 'Weighted Bench Dip', az: 28, m: 'triceps;chest,shoulders', poses: [
    for (final (y, l) in const [(.55, -4.0), (.27, 2.0)]) Pose(hip: V(.10, y, 0), lean: l, arm: const Arm.to(V(-.10, .44, .19), pole: V(-1, .2, .1), hand: Hand.flat), leg: const Leg.foot(V(.86, .44, .09), tip: 38, out: 4)),
  ], props: (s, b, t) {
    for (final x in const [-.20, .92]) {
      box(s, V(x, .40, 0), .15, .04, .40, r: .026);
      for (final k in const [-1.0, 1.0]) {
        box(s, V(x, .18, .32 * k), .03, .18, .03, m: Mats.frame);
        box(s, V(x, .02, .32 * k), .16, .02, .03, m: Mats.frame);
      }
    }
    final l = b.leg[1]!, r = b.leg[-1]!;
    final c = V.lerp(V.lerp(l.a, l.b, .62), V.lerp(r.a, r.b, .62), .5), d = (l.b - l.a).unit;
    plate(s, c + d.cross(const V(0, 0, 1)) * -.095, d.cross(const V(0, 0, 1)), r: .17);
  }),
  // ---- lanzamientos y empujes ----
  Fig('pase-pecho', 'Medicine Ball Chest Pass|Chest Push (multiple response)|Chest Push (single response)|Chest Push with Run Release|Chest Push from 3 point stance|Return Push from Stance', az: 32, m: 'chest;shoulders,triceps', poses: [
    for (final (x, y, l) in const [(.17, -.05, 4.0), (.50, .0, 14.0)]) Pose(hip: V(-.04, .86, 0), lean: l, nod: -4, arm: Arm.to(V(x, y, .115), chest: true, pole: const V(-.4, -1, .8), hand: Hand.open, thumb: const V(-.1, 1, 0)), leg: const Leg.foot(V(.20, 0, .12), out: 6), legL: const Leg.foot(V(-.30, 0, .12), out: 8, heel: 20)),
  ], props: (s, b, t) => ballAt(s, b.mid + b.chest.x * (.05 + .55 * math.pow(math.max(0, t - .7) / .3, 1.3)), .115)),
  Fig('lanzamiento-supino', 'Supine Chest Throw', az: 34, el: 14, m: 'triceps;chest,shoulders', poses: [
    onFloor(press(-.42, .36, .11, thumb: neutralUp, pole: const V(.8, -.4, 1))), onFloor(press(-.45, .70, .11, thumb: neutralUp)),
  ], props: (s, b, t) {
    _mat(s);
    ballAt(s, b.mid + up * (.05 + .32 * math.pow(math.max(0, t - .7) / .3, 1.3)), .115);
  }),
  Fig('empuje-saco', 'Heavy Bag Thrust', az: 28, m: 'chest;shoulders,abdominals,triceps', poses: [
    for (final (x, tw, l) in const [(.34, 26.0, 4.0), (.72, -22.0, 12.0)]) Pose(hip: V(x > .5 ? .06 : -.06, .84, 0), lean: l, twist: tw, turn: -tw * .7, arm: Arm.to(V(x, 1.18, .12), pole: const V(-.4, -.6, 1), hand: Hand.flat, fingers: const V(0, 1, .2), palm: const V(1, 0, 0)), armL: const Arm(30, 10, 100, rot: -20), leg: const Leg.foot(V(-.34, 0, .14), out: 14, heel: 18), legL: const Leg.foot(V(.24, 0, .12), out: 6)),
  ], props: (s, b, t) {
    final x = b.grip[1]!.c.x + .175;
    final d = V(.52 + .0 - x, 2.15 - 1.12, 0).unit;
    final c = V(x, 1.12, 0);
    s.prop(() => s.cyl(c - d * .46, c + d * .46, .17, rd: .05, m: Mats.pad));
    chain(s, c + d * .47, const V(.52, 2.15, 0));
    box(s, const V(.52, 2.17, 0), .16, .02, .05, m: Mats.frame);
  }),
  Fig('trineo-press', 'Forward Drag with Press', az: 30, m: 'chest;shoulders,quadriceps,triceps', poses: [
    for (final (x, z) in const [(.18, .27), (.50, .16)]) Pose(hip: const V(.10, .84, 0), lean: 24, nod: -12, arm: Arm.to(V(x, -.04, z), chest: true, pole: const V(-.4, -.6, 1), thumb: pro), leg: const Leg.foot(V(.44, 0, .10), out: 4), legL: const Leg.foot(V(-.30, 0, .12), out: 4, heel: 30)),
  ], props: (s, b, t) {
    sled(s, -1.0, posts: false);
    for (final k in const [1, -1]) {
      final g = b.grip[k]!;
      rod(s, g.c - g.axis * .06, g.c + g.axis * .06, .015, m: Mats.grip);
      band(s, g.c, V(-.62, .08, .18 * k));
    }
  }),
  Fig('press-svend', 'Svend Press', az: 40, from: .7, m: 'chest;shoulders,triceps', poses: [
    for (final x in const [.19, .52]) Pose(hip: const V(0, .94, 0), arm: Arm.to(V(x, -.05, .040), chest: true, pole: const V(-.3, -.7, 1), hand: Hand.open, thumb: const V(-.2, 1, 0)), leg: const Leg.foot(V(0, 0, .13), out: 8)),
  ], props: (s, b, t) => plate(s, b.mid + b.chest.x * .06, const V(0, 0, 1), r: .115)),
  Fig('isometrico-pecho', 'Isometric Chest Squeezes', az: 52, from: .7, m: 'chest;shoulders,triceps', poses: [
    for (final z in const [.040, .024]) Pose(hip: const V(0, .94, 0), arm: Arm.to(V(.27, -.06, z), chest: true, pole: const V(-.2, -.2, 1), hand: Hand.open, thumb: const V(-.3, 1, 0)), leg: const Leg.foot(V(0, 0, .13), out: 8)),
  ]),
];
