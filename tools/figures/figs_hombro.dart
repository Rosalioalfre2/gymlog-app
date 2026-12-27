// Hombro y trapecio: press, elevaciones, posterior, remos al mentón, rotaciones y pesas rusas.
import 'dart:math' as math;
import 'sdf.dart';
import 'body.dart';
import 'props.dart';
import 'fig.dart';
import 'figs_empuje.dart';
import 'figs_piernas.dart';
import 'figs_triceps.dart';

const _hp = V(.2, -1, .45); // codo abajo y algo afuera
Arm _p(double x, double y, double z, {V thumb = pro, V pole = _hp}) => Arm.to(V(x, y, z), pole: pole, thumb: thumb);
const _hold = Arm(24, 60, 88, rot: -40, hand: Hand.open);
const thumbUp = V(0, 1, 0), thumbBack = V(-1, 0, 0), thumbFwd = V(1, 0, 0);

// press de pie / sentado (sentado = .392 m más abajo)
List<Pose> _press(double z, {bool seated = false, double x0 = .13, double x1 = .0, double y0 = 1.42, double y1 = 2.03, V t0 = pro, V t1 = pro, V pole = _hp}) {
  final d = seated ? .392 : 0.0;
  final a = _p(x0, y0 - d, z, thumb: t0, pole: pole), b = _p(x1, y1 - d, z < .24 ? z : z * .94, thumb: t1, pole: pole);
  return seated ? [sitting(a, lean: -4), sitting(b, lean: -4)] : [stand(a, lean: -2), stand(b)];
}

void _back(Scene s) => seat(s, y: .45, back: 5, h: .66);
const _dip = Leg.foot(V(0, 0, .15), out: 12);
Pose _dipped(Arm a, {Arm? l}) => Pose(hip: const V(-.08, .82, 0), lean: 5, arm: a, armL: l, leg: _dip);
Pose _tall(Arm a, {Arm? l}) => Pose(hip: const V(-.01, .94, 0), arm: a, armL: l, leg: _dip);

// elevaciones
const _lat0 = Arm(8, 84, 10, rot: 0, sup: 0), _lat1 = Arm(88, 82, 12, rot: 0, sup: 0);
const _front0 = Arm(8, 10, 5, sup: -90), _front1 = Arm(92, 2, 5, sup: -90);

// tronco inclinado para deltoides posterior
Pose _over(Arm a, {Arm? l, double lean = 74}) => Pose(hip: const V(-.22, .86, 0), lean: lean, nod: -20, arm: a, armL: l, leg: const Leg.foot(V(0, 0, .13), out: 6));
const _rear0 = Arm(84, 6, 14, rot: -84, thumb: thumbFwd), _rear1 = Arm(90, 88, 16, rot: 0, thumb: thumbFwd);

/// Boca abajo en banco inclinado a 40°.
Pose proneIncline(Arm a, {Arm? l, double shrug = 0, double reach = 0}) => Pose(hip: const V(-.10, .60, 0), lean: 50, nod: -14, shrug: shrug, reach: reach, arm: a, armL: l, leg: const Leg.foot(V(-.72, 0, .15), heel: 42, out: 4, pole: V(.4, -1, 0)));
void proneBench(Scene s) => inclineBench(s, const V(-.10, .44, 0), 40, flip: true, seatLen: 0, len: .80);

/// Boca abajo en banco plano.
Pose proneFlat(Arm a, {Arm? l, double y = .56}) => Pose(hip: V(-.18, y, 0), lean: 90, nod: -8, arm: a, armL: l, leg: const Leg(4, 4, 6, ankle: 150));
void proneFlatBench(Scene s, {double y = .44}) => bench(s, x0: -.60, x1: .62, y: y);

// rotaciones
const _rotIn = Arm(6, 30, 90, rot: -52, sup: 0), _rotOut = Arm(6, 30, 90, rot: 44, sup: 0);

// pesas rusas: agarre en rack y arriba
const kbRack = Arm.to(V(.150, -.060, -.045), chest: true, pole: V(-.1, -1, .30), thumb: V(-.3, .2, -1));
const kbTop = Arm.to(V(-.01, 2.02, .19), pole: V(.1, -1, .5), thumb: V(-.5, 0, -1));
const _kbHang = Pose(hip: V(-.22, .76, 0), lean: 50, nod: -22, arm: Arm.to(V(-.10, .56, .10), pole: V(0, .3, 1), thumb: V(0, .3, -1)), leg: Leg.foot(V(0, 0, .20), out: 16));
void _kb(Scene s, Body b, double t, {int? only, double sw = .55}) {
  // la pesa cuelga al inicio y pasa al dorso del antebrazo al subir
  for (final k in only == null ? const [1, -1] : [only]) {
    final g = b.grip[k]!;
    final r = g.dir * -.55 - g.palm * .85;
    kettlebell(s, g.c, g.axis, t < sw ? V.lerp(g.dir, r, (t / sw * 1.6 - .6).clamp(0, 1)) : r);
  }
}

const splitFront = Leg.foot(V(.34, 0, .10), out: 0), splitRear = Leg.foot(V(-.50, 0, .12), heel: 44, out: 0, pole: V(.6, -1, 0));
void _log(Scene s, Body b) => s.prop(() {
      final c = b.mid;
      s.cyl(c - const V(0, 0, .62), c + const V(0, 0, .62), .125, rd: .03, m: Mats.wood);
      for (final k in const [-1.0, 1.0]) {
        s.cyl(c + V(0, 0, .64 * k), c + V(0, 0, .70 * k), .19, rd: .01, m: Mats.iron);
        s.cyl(c + V(0, 0, .62 * k), c + V(0, 0, .74 * k), .025, m: Mats.steel);
      }
    });

final hombro = <Fig>[
  // ---- press con barra ----
  Fig('press-militar', 'Barbell Shoulder Press|Standing Military Press', az: 40, from: .55, key: .6, m: 'shoulders;triceps,chestU', poses: _press(.25), props: (s, b, t) => bar(s, b)),
  Fig('press-militar-sentado', 'Seated Barbell Military Press', az: 40, key: .6, m: 'shoulders;triceps,chestU', poses: _press(.25, seated: true), props: (s, b, t) {
    _back(s);
    bar(s, b);
  }),
  Fig('press-tras-nuca', 'Standing Barbell Press Behind Neck', az: 40, from: .55, key: .3, m: 'shoulders;triceps', poses: _press(.36, x0: -.11, x1: -.03, y0: 1.48, y1: 1.97, pole: const V(0, -1, .4)), props: (s, b, t) => bar(s, b)),
  Fig('press-bradford', 'Bradford/Rocky Presses', az: 38, m: 'shoulders;triceps', poses: [
    for (final (x, y) in const [(.13, 1.06), (.0, 1.38), (-.12, 1.09)]) sitting(_p(x, y, .32, pole: const V(0, -1, .5)), lean: -2),
  ], props: (s, b, t) {
    seatBench(s);
    bar(s, b);
  }),
  Fig('press-bradford-pie', 'Standing Bradford Press', az: 38, from: .55, m: 'shoulders;triceps', poses: [
    for (final (x, y) in const [(.13, 1.45), (.0, 1.78), (-.12, 1.48)]) stand(_p(x, y, .32, pole: const V(0, -1, .5))),
  ], props: (s, b, t) => bar(s, b)),
  Fig('push-press', 'Push Press', az: 38, m: 'shoulders;quadriceps,triceps', poses: [_tall(rack), _dipped(rack), _tall(overBar2)], props: (s, b, t) => bar(s, b)),
  Fig('push-press-tras-nuca', 'Push Press - Behind the Neck', az: 38, m: 'shoulders;quadriceps,triceps', poses: [_tall(onBack), _dipped(onBack), _tall(const Arm.to(V(-.03, 1.99, .32), pole: V(0, -1, .4), thumb: pro))], props: (s, b, t) => bar(s, b)),
  Fig('cargada-y-press', 'Clean and Press', az: 40, key: 1, m: 'shoulders;quadriceps,hamstrings,triceps', poses: _clean(overBar2), props: (s, b, t) => bar(s, b, r: .215)),
  Fig('cargada-y-envion', 'Clean and Jerk', az: 38, key: 1, m: 'shoulders;quadriceps,hamstrings,triceps', poses: [
    ..._clean(rack).take(3),
    const Pose(hip: V(-.06, .78, 0), lean: 0, arm: Arm.to(V(-.05, 1.86, .27), pole: V(.3, -.3, 1), thumb: pro), leg: splitFront, legL: splitRear),
  ], props: (s, b, t) => bar(s, b, r: .215)),
  Fig('entrega-rack', 'Rack Delivery', az: 40, from: .45, m: 'shoulders;forearms,traps', poses: [
    stand(const Arm.to(V(.17, 1.08, .28), pole: V(-.1, 1, 1), thumb: pro)), stand(rack),
  ], props: (s, b, t) => bar(s, b)),
  Fig('press-tronco', 'Log Lift', az: 40, key: 1, m: 'shoulders;triceps,quadriceps,middle back', poses: [
    const Pose(hip: V(-.28, .58, 0), lean: 62, nod: -28, arm: Arm.to(V(.16, .30, .25), pole: V(-.3, 0, 1), thumb: V(1, .1, 0)), leg: Leg.foot(V(-.06, 0, .15), out: 12)),
    const Pose(hip: V(-.10, .84, 0), lean: 2, arm: Arm.to(V(.27, 1.26, .25), pole: V(.1, -1, .5), thumb: V(-.2, 1, 0)), leg: Leg.foot(V(0, 0, .15), out: 12)),
    const Pose(hip: V(0, .94, 0), arm: Arm.to(V(.03, 2.00, .25), pole: V(.3, -1, .4), thumb: V(-1, 0, 0)), leg: Leg.foot(V(0, 0, .15), out: 12)),
  ], props: (s, b, t) => _log(s, b)),
  Fig('press-antigravedad', 'Anti-Gravity Press', az: 36, m: 'shoulders;triceps,middle back', poses: [
    proneIncline(const Arm.to(V(.12, -.01, .12), chest: true, pole: V(-.2, -1, .5), thumb: pro)), proneIncline(const Arm.to(V(.06, .56, .20), chest: true, pole: V(.2, -.4, 1), thumb: pro)),
  ], props: (s, b, t) {
    proneBench(s);
    bar(s, b, r: .12, half: .54);
  }),
  Fig('press-smith-hombro', 'Smith Machine Overhead Shoulder Press', az: 44, key: .6, m: 'shoulders;triceps,chestU', poses: _press(.26, seated: true, x0: .10, x1: .10), props: (s, b, t) {
    _back(s);
    bar(s, b, half: .80);
    smith(s, x: .10, z: .60);
  }),
  // ---- press con mancuernas ----
  Fig('press-hombro-mancuernas', 'Dumbbell Shoulder Press|Seated Dumbbell Press', az: 46, key: .5, m: 'shoulders;triceps', poses: _press(.36, seated: true, x0: .02, y0: 1.46, y1: 1.98, pole: const V(0, -1, .6)).map((p) => p.copy(arm: p.arm)).toList()..[1] = sitting(_p(.0, 1.62, .15), lean: -4), props: (s, b, t) {
    _back(s);
    dbs(s, b);
  }),
  Fig('press-hombro-mancuernas-pie', 'Standing Dumbbell Press', az: 46, from: .55, key: .4, m: 'shoulders;triceps', poses: [stand(_p(.02, 1.46, .36, pole: const V(0, -1, .6))), stand(_p(.0, 2.02, .15))], props: (s, b, t) => dbs(s, b)),
  Fig('press-hombro-neutro', 'Standing Palms-In Dumbbell Press|Standing Palm-In One-Arm Dumbbell Press', az: 40, from: .55, key: .4, m: 'shoulders;triceps', poses: [stand(_p(.12, 1.43, .20, thumb: thumbBack, pole: const V(.3, -1, .1))), stand(_p(.0, 2.02, .19, thumb: thumbBack))], props: (s, b, t) => dbs(s, b)),
  Fig('press-hombro-alterno', 'Standing Alternating Dumbbell Press|See-Saw Press (Alternating Side Press)', az: 46, from: .55, key: 0, m: 'shoulders;triceps,obliques', poses: [
    for (final (y, z, y2, z2) in const [(1.44, .32, 2.02, .16), (2.02, .16, 1.44, .32)]) stand(_p(.03, y, z), l: _p(.03, y2, z2), side: y > 1.6 ? -6 : 6),
  ], props: (s, b, t) => dbs(s, b)),
  Fig('press-hombro-una', 'Dumbbell One-Arm Shoulder Press', az: 46, from: .55, key: .4, m: 'shoulders;triceps', poses: [for (final (y, z) in const [(1.45, .34), (2.02, .16)]) stand(_p(.02, y, z), l: _hold)], props: (s, b, t) => dbs(s, b, only: 1)),
  Fig('press-arnold', 'Arnold Dumbbell Press', az: 46, key: 0, m: 'shoulders;triceps', poses: [
    sitting(_p(.21, 1.10, .11, thumb: sup, pole: const V(.4, -1, .2)), lean: -4), sitting(_p(.05, 1.14, .36, pole: const V(0, -1, .6)), lean: -4), sitting(_p(.0, 1.62, .15), lean: -4),
  ], props: (s, b, t) {
    _back(s);
    dbs(s, b);
  }),
  Fig('press-cubano', 'Cuban Press', az: 60, from: .55, key: .5, m: 'shoulders;traps,triceps', poses: [
    stand(const Arm(88, 84, 90, rot: -86, sup: -90)), stand(const Arm(88, 84, 90, rot: 86, sup: -90)), stand(const Arm(166, 84, 14, rot: 80, sup: -90)),
  ], props: (s, b, t) => dbs(s, b)),
  Fig('campana-circo', 'Circus Bell', az: 44, from: .3, key: 1, m: 'shoulders;triceps,forearms', poses: [
    Pose(hip: const V(-.08, .82, 0), lean: 5, side: 4, arm: _p(.06, 1.36, .25, thumb: thumbBack), armL: const Arm(40, 80, 14, hand: Hand.open), leg: _dip),
    Pose(hip: const V(-.01, .94, 0), side: -6, arm: _p(.0, 2.0, .16, thumb: thumbBack), armL: const Arm(60, 86, 12, hand: Hand.open), leg: _dip),
  ], props: (s, b, t) {
    final g = b.grip[1]!;
    s.prop(() {
      s.cyl(g.c - g.axis * .09, g.c + g.axis * .09, .026, m: Mats.steel);
      for (final k in const [-1.0, 1.0]) {
        s.ball(g.c + g.axis * (.165 * k), .118, m: Mats.iron);
      }
    });
  }),
  // ---- máquinas, poleas, bandas ----
  Fig('press-hombro-maquina', 'Machine Shoulder (Military) Press|Leverage Shoulder Press', az: 42, key: .5, m: 'shoulders;triceps', poses: [sitting(_p(.08, 1.08, .32, pole: const V(-.1, -1, .7)), lean: -6), sitting(_p(.06, 1.56, .24), lean: -6)], props: (s, b, t) {
    seat(s, y: .45, back: 6, h: .74);
    for (final k in const [1, -1]) {
      lever(s, b.grip[k]!, V(-.42, .92, .40 * k), z: .08);
      rod(s, V(-.42, .92, .40 * k), V(-.42, .03, .34 * k), .024);
    }
    rod(s, const V(-.42, .92, -.40), const V(-.42, .92, .40), .022);
  }),
  Fig('press-hombro-polea', 'Cable Shoulder Press|Alternating Cable Shoulder Press', az: 56, key: .5, m: 'shoulders;triceps', poses: [stand(_p(.10, 1.42, .30)), stand(_p(.02, 1.98, .20))], props: (s, b, t) {
    for (final k in const [1, -1]) {
      final p = V(.0, .16, .74 * k), g = b.grip[k]!;
      stirrup(s, g, p);
      tower(s, p, g.c + (p - g.c).unit * .115, h: 1.9);
    }
  }),
  Fig('press-hombro-polea-sentado', 'Seated Cable Shoulder Press', az: 44, key: .5, m: 'shoulders;triceps', poses: _press(.30, seated: true, x0: .10, y1: 1.98), props: (s, b, t) {
    _back(s);
    for (final k in const [1, -1]) {
      final p = V(-.34, .14, .62 * k), g = b.grip[k]!;
      stirrup(s, g, p);
      tower(s, p, g.c + (p - g.c).unit * .115, h: 1.7, face: const V(1, 0, 0));
    }
  }),
  Fig('press-hombro-banda', 'Shoulder Press - With Bands', az: 46, key: .5, m: 'shoulders;triceps', poses: [stand(_p(.08, 1.43, .32)), stand(_p(.01, 1.99, .20))], props: (s, b, t) {
    for (final k in const [1, -1]) {
      final g = b.grip[k]!;
      band(s, g.c, V(.04, .02, .15 * k));
      rod(s, g.c - g.axis * .06, g.c + g.axis * .06, .015, m: Mats.grip);
    }
  }),
  Fig('flexiones-pino', 'Handstand Push-Ups', az: -42, m: 'shoulders;triceps,traps', poses: [
    for (final y in const [1.06, .74]) Pose(hip: V(0, y, 0), lean: 177, nod: -14, arm: const Arm.to(V(-.02, 0, .26), pole: V(-.7, .2, .7), hand: Hand.flat), leg: const Leg(-3, 0, 2, ankle: 140)),
  ], props: (s, b, t) => wall(s, .20)),
  Fig('landmine-dos-manos', 'Landmine Linear Jammer', az: 34, key: .6, m: 'shoulders;chestU,triceps,quadriceps', poses: [
    const Pose(hip: V(-.14, .74, 0), lean: 16, nod: -10, arm: Arm.to(V(.15, 1.10, .07), pole: V(-.2, -1, .8), thumb: V(-.3, 1, 0)), leg: Leg.foot(V(0, 0, .19), out: 12)),
    const Pose(hip: V(0, .92, 0), lean: 14, nod: -8, arm: Arm.to(V(.56, 1.60, .07), pole: V(.2, -1, .6), thumb: V(-.8, .6, 0)), leg: Leg.foot(V(0, 0, .19), out: 12, heel: 12)),
  ], props: (s, b, t) => landmine(s, b.mid)),
  Fig('landmine-una-mano', 'Single-Arm Linear Jammer', az: 34, key: .6, m: 'shoulders;chestU,triceps', poses: [
    const Pose(hip: V(-.10, .86, 0), lean: 10, twist: 10, arm: Arm.to(V(.12, 1.26, .20), pole: V(-.2, -1, .5), thumb: V(-.3, 1, 0)), armL: Arm(24, 60, 60, rot: -20, hand: Hand.open), leg: Leg.foot(V(-.22, 0, .14), out: 12), legL: Leg.foot(V(.22, 0, .14), out: 6)),
    const Pose(hip: V(-.02, .88, 0), lean: 16, twist: -10, arm: Arm.to(V(.58, 1.62, .10), pole: V(.2, -1, .4), thumb: V(-.8, .6, 0)), armL: Arm(24, 60, 60, rot: -20, hand: Hand.open), leg: Leg.foot(V(-.22, 0, .14), out: 12, heel: 14), legL: Leg.foot(V(.22, 0, .14), out: 6)),
  ], props: (s, b, t) => landmine(s, b.grip[1]!.c)),
  // ---- elevaciones ----
  Fig('elevaciones-laterales', 'Side Lateral Raise|One-Arm Side Laterals|Power Partials', az: 66, from: .6, m: 'deltS;traps', poses: [stand(_lat0), stand(_lat1)], props: (s, b, t) => dbs(s, b)),
  Fig('elevaciones-laterales-sentado', 'Seated Side Lateral Raise', az: 60, m: 'deltS;traps', poses: [sitting(_lat0), sitting(_lat1)], props: (s, b, t) {
    seatBench(s);
    dbs(s, b);
  }),
  Fig('elevacion-lateral-inclinado', 'One-Arm Incline Lateral Raise', az: 36, el: 16, m: 'deltS;deltR,traps', poses: [
    for (final (e, pl) in const [(28.0, 10.0), (92.0, 84.0)])
      Pose(hip: const V(0, .58, 0), lean: -50, spin: 90, side: -4, arm: const Arm(74, 10, 96, rot: 0, hand: Hand.open), armL: Arm(e, pl, 8), leg: const Leg.foot(V(.62, 0, .22), out: -30), legL: const Leg.foot(V(.74, 0, .02), out: -30)),
  ], props: (s, b, t) {
    inclineBench(s, const V(-.06, .42, 0), 40, hz: .17, seatLen: .30);
    dbs(s, b, only: -1);
  }),
  Fig('elevacion-lateral-polea-sentado', 'Cable Seated Lateral Raise', az: 66, m: 'deltS;traps', poses: [
    for (final e in const [12.0, 86.0]) Pose(hip: const V(0, .55, 0), lean: 6, arm: Arm(e, 78, 12), leg: const Leg.foot(V(.42, 0, .12), out: 6)),
  ], props: (s, b, t) {
    seatBench(s);
    for (final k in const [1, -1]) {
      final p = V(.12, .14, -.86 * k), g = b.grip[k]!;
      stirrup(s, g, p);
      tower(s, p, g.c + (p - g.c).unit * .115, h: 1.5, face: V(0, 0, 1.0 * k));
    }
  }),
  Fig('elevacion-lateral-polea', 'Standing Low-Pulley Deltoid Raise', az: 66, m: 'deltS;traps', poses: [
    stand(const Arm.to(V(.20, .82, -.06), pole: V(-.3, -.2, 1), thumb: V(.2, .3, -1)), l: const Arm.to(V(.02, 1.10, .46), pole: V(-.4, -1, .3), thumb: thumbUp)), stand(const Arm(88, 74, 10, sup: -40), l: const Arm.to(V(.02, 1.10, .46), pole: V(-.4, -1, .3), thumb: thumbUp)),
  ], props: (s, b, t) {
    const p = V(.14, .14, -.52);
    final g = b.grip[1]!;
    stirrup(s, g, p);
    tower(s, p, g.c + (p - g.c).unit * .115, h: 1.8, face: const V(0, 0, 1));
  }),
  Fig('elevacion-lateral-banda', 'Lateral Raise - With Bands', az: 66, m: 'deltS;traps', poses: [stand(_lat0), stand(_lat1)], props: (s, b, t) {
    for (final k in const [1, -1]) {
      final g = b.grip[k]!;
      band(s, g.c, V(.04, .02, .13 * k));
      rod(s, g.c - g.axis * .06, g.c + g.axis * .06, .015, m: Mats.grip);
    }
  }),
  Fig('elevacion-frontal-lateral', 'Alternating Deltoid Raise|Side Laterals to Front Raise', az: 54, from: .6, m: 'deltF,deltS;traps', poses: [stand(const Arm(90, 4, 6, sup: -90)), stand(const Arm(10, 45, 8, sup: -45)), stand(_lat1)], props: (s, b, t) => dbs(s, b)),
  Fig('elevacion-scaption', 'Dumbbell Scaption', az: 58, from: .6, m: 'shoulders;traps', poses: [stand(const Arm(8, 40, 6, thumb: thumbFwd)), stand(const Arm(98, 38, 5, thumb: thumbUp))], props: (s, b, t) => dbs(s, b)),
  Fig('elevacion-frontal', 'Front Dumbbell Raise', az: 34, from: .6, key: 0, m: 'deltF;deltS,chestU', poses: [stand(_front1, l: _front0), stand(_front0, l: _front1)], props: (s, b, t) => dbs(s, b)),
  Fig('elevacion-frontal-dos', 'Front Two-Dumbbell Raise', az: 34, from: .6, m: 'deltF;deltS,chestU', poses: [stand(_front0), stand(_front1)], props: (s, b, t) => dbs(s, b)),
  Fig('elevacion-frontal-arriba', 'Standing Dumbbell Straight-Arm Front Delt Raise Above Head', az: 30, from: .6, m: 'deltF;deltS,traps', poses: [stand(_front0), stand(const Arm(172, 2, 5, sup: -90))], props: (s, b, t) => dbs(s, b)),
  Fig('elevacion-frontal-una', 'Single Dumbbell Raise', az: 32, from: .4, m: 'deltF;deltS,chestU', poses: [
    for (final (x, y) in const [(.14, .80), (.62, 1.52)]) stand(Arm.to(V(x, y, .045), pole: const V(-.1, -.4, 1), hand: Hand.open, thumb: V(y > 1 ? 0 : 1, y > 1 ? 1 : 0, -.3)), leg: const Leg.foot(V(0, 0, .20), out: 12)),
  ], props: (s, b, t) {
    final f = V.lerp((b.arm[1]!.c - b.arm[1]!.b).unit, (b.arm[-1]!.c - b.arm[-1]!.b).unit, .5).unit;
    dumbbell(s, b.mid, f.cross(const V(0, 0, 1)), r: .058);
  }),
  Fig('elevacion-frontal-disco', 'Front Plate Raise', az: 34, from: .6, m: 'deltF;deltS,chestU', poses: [
    for (final (x, y) in const [(.17, .80), (.60, 1.46)]) stand(Arm.to(V(x, y, .16), pole: const V(-.1, -.4, 1), thumb: y > 1 ? thumbUp : thumbFwd)),
  ], props: (s, b, t) {
    final f = V.lerp((b.arm[1]!.c - b.arm[1]!.b).unit, (b.arm[-1]!.c - b.arm[-1]!.b).unit, .5).unit;
    plate(s, b.mid, f, r: .165);
  }),
  Fig('elevacion-frontal-polea', 'Front Cable Raise', az: 34, m: 'deltF;deltS,chestU', poses: [stand(const Arm(4, 20, 8, sup: -90), l: _hold), stand(_front1, l: _hold)], props: (s, b, t) {
    const p = V(-.52, .14, .16);
    final g = b.grip[1]!;
    stirrup(s, g, p);
    tower(s, p, g.c + (p - g.c).unit * .115, h: 1.7);
  }),
  Fig('elevacion-frontal-inclinado', 'Front Incline Dumbbell Raise', az: 36, m: 'deltF;deltS,chestU', poses: [onIncline(const Arm(30, 8, 6, sup: -90)), onIncline(const Arm(104, 4, 6, sup: -90))], props: (s, b, t) {
    incBench(s);
    dbs(s, b);
  }),
  Fig('elevacion-frontal-barra', 'Standing Front Barbell Raise Over Head', az: 34, from: .6, m: 'deltF;deltS,traps', poses: [
    for (final (x, y) in const [(.15, .80), (.64, 1.42), (.02, 2.0)]) stand(_p(x, y, .15, pole: const V(-.1, -.3, 1))),
  ], props: (s, b, t) => bar(s, b, r: .12, half: .54)),
  Fig('elevacion-frontal-boca-abajo', 'Straight Raises on Incline Bench', az: 34, m: 'deltF;deltS,traps', poses: [proneIncline(const Arm.to(V(.36, .30, .17), pole: V(0, 0, 1), thumb: pro)), proneIncline(const Arm.to(V(.88, .92, .17), pole: V(0, -.3, 1), thumb: pro))], props: (s, b, t) {
    proneBench(s);
    bar(s, b, r: .12, half: .54);
  }),
  Fig('elevacion-hombros-inclinado', 'Barbell Incline Shoulder Raise|Smith Incline Shoulder Raise', az: 40, el: 12, m: 'shoulders;chestU', poses: [
    for (final (y, r) in const [(1.38, .0), (1.45, .075)]) onIncline(press(-.33, y, .26)).copy(reach: r),
  ], props: (s, b, t) {
    incBench(s);
    bar(s, b);
  }),
  Fig('elevacion-hombros-inclinado-mancuernas', 'Dumbbell Incline Shoulder Raise', az: 40, el: 12, m: 'shoulders;chestU', poses: [
    for (final (y, r) in const [(1.38, .0), (1.45, .075)]) onIncline(press(-.33, y, .19)).copy(reach: r),
  ], props: (s, b, t) {
    incBench(s);
    dbs(s, b);
  }),
  Fig('crucifijo', 'Crucifix|Iron Cross', az: 72, from: .5, m: 'shoulders;traps,forearms', poses: [stand(const Arm(20, 84, 6, sup: 0)), stand(const Arm(90, 86, 3, sup: 0))], props: (s, b, t) => dbs(s, b, r: .062)),
  // ---- deltoides posterior ----
  Fig('pajaros-sentado', 'Seated Bent-Over Rear Delt Raise', az: -38, el: 16, m: 'deltR;middle back,traps', poses: [
    for (final a in const [_rear0, _rear1]) Pose(hip: const V(0, .55, 0), lean: 66, nod: -12, arm: a, leg: const Leg.foot(V(.42, 0, .10), out: 4)),
  ], props: (s, b, t) {
    seatBench(s);
    dbs(s, b);
  }),
  Fig('pajaros-cabeza-apoyada', 'Bent Over Dumbbell Rear Delt Raise With Head On Bench', az: -36, el: 16, m: 'deltR;middle back,traps', poses: [_over(_rear0, lean: 82), _over(_rear1, lean: 82)], props: (s, b, t) {
    dbs(s, b);
    final h = b.head.p(.10, .10, 0);
    bench(s, x0: h.x - .12, x1: h.x + .72, y: h.y + .0, hz: .15);
  }),
  Fig('pajaros-inclinado', 'Reverse Flyes|Reverse Flyes With External Rotation', az: -40, el: 14, m: 'deltR;middle back,traps', poses: [proneIncline(_rear0), proneIncline(_rear1)], props: (s, b, t) {
    proneBench(s);
    dbs(s, b);
  }),
  Fig('pajaros-acostado', 'Dumbbell Lying Rear Lateral Raise|Lying Rear Delt Raise', az: -40, el: 18, m: 'deltR;middle back,traps', poses: [proneFlat(_rear0, y: .74), proneFlat(_rear1, y: .74)], props: (s, b, t) {
    proneFlatBench(s, y: .62);
    dbs(s, b);
  }),
  Fig('pajaro-acostado-una', 'Dumbbell Lying One-Arm Rear Lateral Raise|Lying One-Arm Lateral Raise', az: -40, el: 18, m: 'deltR;middle back,traps', poses: [
    for (final a in const [_rear0, _rear1]) proneFlat(a, l: const Arm(130, 20, 60, hand: Hand.fist), y: .74),
  ], props: (s, b, t) {
    proneFlatBench(s, y: .62);
    dbs(s, b, only: 1);
  }),
  Fig('pajaro-polea-baja', 'Bent Over Low-Pulley Side Lateral', az: -46, el: 14, m: 'deltR;middle back,traps', poses: [
    for (final a in const [Arm(80, -24, 14, rot: -84, thumb: thumbFwd), _rear1]) _over(a, l: const Arm.to(V(.06, .56, .14), pole: V(-.2, 0, 1), hand: Hand.open, thumb: pro), lean: 80),
  ], props: (s, b, t) {
    const p = V(.22, .14, -.80);
    final g = b.grip[1]!;
    stirrup(s, g, p);
    tower(s, p, g.c + (p - g.c).unit * .115, h: 1.5, face: const V(0, 0, 1));
  }),
  Fig('pajaro-polea-alta', 'Cable Rear Delt Fly', az: -58, m: 'deltR;middle back,traps', poses: [
    stand(const Arm.to(V(.46, 1.54, -.14), pole: V(0, 0, 1), thumb: thumbUp)), stand(const Arm(98, 92, 10, thumb: thumbUp)),
  ], props: (s, b, t) {
    for (final k in const [1, -1]) {
      final p = V(.52, 1.86, -.80 * k), g = b.grip[k]!;
      stirrup(s, g, p);
      tower(s, p, g.c + (p - g.c).unit * .115, face: V(0, 0, 1.0 * k));
    }
  }),
  Fig('contractora-inversa', 'Reverse Machine Flyes', az: -52, el: 12, m: 'deltR;middle back,traps', poses: [
    for (final a in const [Arm(88, 6, 8, thumb: thumbUp), Arm(88, 88, 12, thumb: thumbUp)]) sitting(a, lean: 6, leg: const Leg.foot(V(.30, 0, .24), out: 20)),
  ], props: (s, b, t) {
    box(s, const V(0, .41, 0), .19, .04, .17, r: .026);
    rod(s, const V(0, .38, 0), const V(0, .03, 0), .034);
    box(s, b.chest.p(.150, .02, 0), .034, .20, .13, r: .026, deg: -6);
    s.prop(() {
      s.box(world.at(const V(.36, .90, 0)), .030, .90, .045, .012, m: Mats.frame);
      s.box(world.at(const V(.20, 1.76, 0)), .18, .030, .06, .012, m: Mats.frame);
      s.box(world.at(const V(.18, .022, 0)), .34, .022, .05, .010, m: Mats.frame);
    });
    for (final k in const [1, -1]) {
      final g = b.grip[k]!;
      final hub = V(.06, 1.74, .06 * k), top = V(g.c.x, 1.70, g.c.z);
      rod(s, hub, top, .018);
      rod(s, top, g.c - up * .07, .017);
      rod(s, g.c + up * .06, g.c - up * .06, .0165, m: Mats.grip);
    }
  }),
  Fig('pajaro-bandas', 'Back Flyes - With Bands', az: -50, m: 'deltR;middle back,traps', poses: [stand(const Arm(88, 2, 6, thumb: thumbUp)), stand(const Arm(90, 88, 8, thumb: thumbUp))], props: (s, b, t) {
    post(s, .98, h: 1.6);
    for (final k in const [1, -1]) {
      final g = b.grip[k]!;
      band(s, V(.95, 1.40, .02 * k), g.c);
      rod(s, g.c - g.axis * .06, g.c + g.axis * .06, .015, m: Mats.grip);
    }
  }),
  Fig('separacion-banda', 'Band Pull Apart', az: 58, from: .6, m: 'deltR;middle back,traps', poses: [stand(const Arm(88, 6, 5, sup: -90)), stand(const Arm(90, 86, 6, sup: -90))], props: (s, b, t) => band(s, b.grip[1]!.c, b.grip[-1]!.c, r: .012)),
  Fig('face-pull', 'Face Pull', az: 40, from: .5, m: 'deltR;middle back,traps', poses: [
    stand(const Arm.to(V(.56, 1.57, .06), pole: V(0, -.2, 1), thumb: V(-.4, .3, -1)), lean: -3), stand(const Arm.to(V(.17, 1.62, .24), pole: V(-.6, .1, 1), thumb: V(-1, .6, 0)), lean: -6),
  ], props: (s, b, t) {
    final k = V(b.mid.x + mix(.12, .22, t), 1.63, 0);
    ropeGrip(s, b, k);
    tower(s, const V(1.05, 1.72, 0), k, back: .16);
  }),
  Fig('remo-cuerda-posterior', 'Cable Rope Rear-Delt Rows', az: 34, m: 'deltR;middle back,biceps', poses: _seatedRow(const Arm.to(V(.60, 1.02, .06), pole: V(0, 0, 1), thumb: V(-.4, .3, -1)), const Arm.to(V(.18, 1.02, .24), pole: V(-.5, .1, 1), thumb: V(-1, .4, -.2))), props: _ropeRow),
  Fig('remo-cuerda-cuello', 'Low Pulley Row To Neck', az: 34, m: 'shoulders;middle back,biceps', poses: _seatedRow(const Arm.to(V(.60, .92, .06), pole: V(0, 0, 1), thumb: V(-.4, .3, -1)), const Arm.to(V(.14, 1.12, .16), pole: V(-.5, .3, 1), thumb: V(-1, .4, -.2))), props: _ropeRow),
  Fig('remo-barra-posterior', 'Barbell Rear Delt Row', az: -38, el: 14, m: 'deltR;middle back,lats', poses: [
    for (final (x, y, p) in const [(.27, .36, V(-.2, 0, 1)), (.22, .74, V(0, .5, 1))]) _over(Arm.to(V(x, y, .38), pole: p, thumb: pro), lean: 80),
  ], props: (s, b, t) => bar(s, b)),
  Fig('trineo-aperturas-inversas', 'Sled Reverse Flye', az: 38, m: 'deltR;middle back,traps', poses: [
    for (final a in const [Arm(62, 4, 6, thumb: thumbUp), Arm(80, 88, 10, thumb: thumbUp)]) Pose(hip: const V(-.40, .84, 0), lean: 6, arm: a, leg: const Leg.foot(V(-.34, 0, .15), out: 8)),
  ], props: (s, b, t) {
    sled(s, .95, posts: false);
    for (final k in const [1, -1]) {
      final g = b.grip[k]!;
      band(s, g.c, V(.55, .08, .16 * k));
      rod(s, g.c - g.axis * .06, g.c + g.axis * .06, .015, m: Mats.grip);
    }
  }),
  // ---- remo al mentón y encogimientos ----
  Fig('remo-menton', 'Upright Barbell Row', az: 44, from: .6, m: 'shoulders;traps,biceps', poses: _upright(.12), props: (s, b, t) => bar(s, b, r: .12, half: .54)),
  Fig('remo-menton-mancuernas', 'Dumbbell Raise', az: 50, from: .6, m: 'shoulders;traps,biceps', poses: _upright(.17), props: (s, b, t) => dbs(s, b)),
  Fig('remo-menton-una', 'Dumbbell One-Arm Upright Row', az: 50, from: .6, m: 'shoulders;traps,biceps', poses: _upright(.14, one: true), props: (s, b, t) => dbs(s, b, only: 1)),
  Fig('remo-menton-smith-una', 'Smith Machine One-Arm Upright Row', az: 50, from: .5, m: 'shoulders;traps,biceps', poses: _upright(.22, one: true), props: (s, b, t) {
    bar(s, b, at: V(b.grip[1]!.c.x, b.grip[1]!.c.y, 0), axis: const V(0, 0, 1), half: .80);
    smith(s, x: .15, z: .60);
  }),
  Fig('remo-menton-trapecio', 'Standing Dumbbell Upright Row', az: 50, from: .6, m: 'traps;shoulders,biceps', poses: _upright(.12), props: (s, b, t) => dbs(s, b)),
  Fig('remo-menton-smith', 'Smith Machine Upright Row', az: 46, from: .5, m: 'traps;shoulders,biceps', poses: _upright(.16), props: (s, b, t) {
    bar(s, b, half: .80);
    smith(s, x: .15, z: .60);
  }),
  Fig('remo-menton-polea', 'Upright Cable Row', az: 40, m: 'traps;shoulders,biceps', poses: _upright(.11), props: (s, b, t) {
    handleBar(s, b, half: .22);
    tower(s, const V(.46, .13, 0), b.mid, h: 1.8);
  }),
  Fig('remo-menton-banda', 'Upright Row - With Bands', az: 44, m: 'traps;shoulders,biceps', poses: _upright(.12), props: (s, b, t) {
    for (final k in const [1, -1]) {
      band(s, b.grip[k]!.c, V(.06, .02, .13 * k));
      rod(s, b.grip[k]!.c - b.grip[k]!.axis * .06, b.grip[k]!.c + b.grip[k]!.axis * .06, .015, m: Mats.grip);
    }
  }),
  Fig('tiron-sumo-pesa', 'Kettlebell Sumo High Pull', az: 48, m: 'traps;shoulders,quadriceps,glutes', poses: [
    const Pose(hip: V(-.17, .58, 0), lean: 36, nod: -20, arm: Arm.to(V(.05, .40, .045), pole: V(-.3, 0, 1), thumb: pro), leg: Leg.foot(V(0, 0, .36), out: 36)),
    const Pose(hip: V(-.01, .89, 0), lean: 0, shrug: .03, arm: Arm.to(V(.19, 1.32, .045), pole: V(-.1, 1, 1), thumb: pro), leg: Leg.foot(V(0, 0, .36), out: 36)),
  ], props: (s, b, t) => kettlebell(s, b.mid, const V(0, 0, 1), const V(0, -1, 0))),
  for (final (id, name, az, m) in const [
    ('encogimiento-barra', 'Barbell Shrug', 40.0, 0), ('encogimiento-barra-atras', 'Barbell Shrug Behind The Back', -36.0, 1), ('encogimiento-smith-atras', 'Smith Machine Behind the Back Shrug', -36.0, 2), //
    ('encogimiento-mancuernas', 'Dumbbell Shrug', 46.0, 3), ('encogimiento-polea', 'Cable Shrugs', 38.0, 4), ('encogimiento-maquina', 'Leverage Shrug', 42.0, 5), ('encogimiento-gemelos', 'Calf-Machine Shoulder Shrug', -34.0, 6),
  ])
    Fig(id, name, az: az, from: m == 4 ? .1 : .5, m: 'traps;middle back,forearms', poses: [
      for (final h in const [-.012, .062])
        stand(
            switch (m) {
              0 => Arm.to(V(.14, .80 + h, .26), pole: const V(-.6, 0, 1), thumb: pro),
              1 || 2 => Arm.to(V(-.17, .82 + h, .24), pole: const V(-.6, 0, 1), thumb: pro),
              4 => Arm.to(V(.15, .80 + h, .15), pole: const V(-.6, 0, 1), thumb: pro),
              6 => const Arm.to(V(.16, .02, .20), chest: true, pole: V(-.1, -1, .7), thumb: thumbUp),
              _ => const Arm(4, 90, 4, world: true),
            },
            shrug: h),
    ], props: (s, b, t) {
      switch (m) {
        case 0 || 1:
          bar(s, b);
        case 2:
          bar(s, b, half: .80);
          smith(s, x: -.17, z: .60);
        case 3:
          dbs(s, b, r: .062);
        case 4:
          handleBar(s, b, half: .24);
          tower(s, const V(.50, .13, 0), b.mid, h: 1.8);
        case 5:
          for (final k in const [1, -1]) {
            lever(s, b.grip[k]!, V(-.72, .74, .36 * k), z: .08);
            rod(s, V(-.72, .74, .36 * k), V(-.72, .03, .30 * k), .024);
          }
          rod(s, const V(-.72, .74, -.36), const V(-.72, .74, .36), .022);
        default:
          s.prop(() {
            for (final k in const [-1.0, 1.0]) {
              s.box(F(b.chest.p(.02, .318 + b.arm[1]!.a.y * 0 + mix(-.012, .062, t), k * .15), b.chest.x, b.chest.y, b.chest.z), .10, .032, .052, .026);
              s.cone(b.chest.p(.11, .32 + mix(-.012, .062, t), k * .15), V(.42, b.chest.p(0, .32 + mix(-.012, .062, t), 0).y, k * .15), .018, .018, m: Mats.frame);
            }
          });
          stack(s, const V(.54, 0, 0), h: 1.75, lift: .10 * t);
      }
    }),
  // ---- rotaciones ----
  Fig('rotacion-externa-acostado', 'External Rotation', az: 60, el: 20, m: 'deltR;middle back', poses: [
    for (final r in const [-70.0, 12.0]) Pose(hip: const V(0, .56, 0), lean: -90, spin: 90, arm: const Arm(150, 90, 90, hand: Hand.open), armL: Arm(4, 20, 90, rot: r), leg: const Leg(30, 0, 40, ankle: 110)),
  ], props: (s, b, t) {
    bench(s, x0: -.86, x1: .66, y: .40, hz: .18);
    dbs(s, b, only: -1);
  }),
  Fig('rotacion-externa', 'External Rotation with Band|External Rotation with Cable', az: 62, from: .55, m: 'deltR;middle back', poses: [stand(_rotIn, l: _hold), stand(_rotOut, l: _hold)], props: (s, b, t) {
    post(s, .10, z: -.62, h: 1.5);
    final g = b.grip[1]!;
    band(s, g.c, const V(.10, 1.12, -.59));
    rod(s, g.c - g.axis * .06, g.c + g.axis * .06, .015, m: Mats.grip);
  }),
  Fig('rotacion-interna', 'Internal Rotation with Band|Cable Internal Rotation', az: 62, from: .55, m: 'deltF;chest', poses: [stand(_rotOut, l: _hold), stand(_rotIn, l: _hold)], props: (s, b, t) {
    post(s, .10, z: .80, h: 1.5);
    final g = b.grip[1]!;
    band(s, g.c, const V(.10, 1.12, .77));
    rod(s, g.c - g.axis * .06, g.c + g.axis * .06, .015, m: Mats.grip);
  }),
  // ---- pesas rusas ----
  Fig('press-pesas', 'Two-Arm Kettlebell Military Press', az: 44, from: .55, key: 1, m: 'shoulders;triceps', poses: [stand(kbRack), stand(kbTop)], props: (s, b, t) => kbs(s, b, rack: true)),
  Fig('press-pesa-suelo-sentado', 'Kettlebell Seated Press', az: 46, el: 14, key: 1, m: 'shoulders;triceps,abdominals', poses: [
    for (final a in const [kbRack, Arm.to(V(-.02, 1.20, .19), pole: V(.1, -1, .5), thumb: V(-.5, 0, -1))]) Pose(hip: const V(0, .11, 0), lean: -4, arm: a, armL: const Arm(46, 70, 40, hand: Hand.open, sup: -90), leg: const Leg(92, 34, 4, ankle: 96)),
  ], props: (s, b, t) {
    floorMat(s, x0: -.40, x1: 1.02, hz: .60);
    kbs(s, b, only: 1, rack: true);
  }),
  Fig('press-pesas-alterno', 'Alternating Kettlebell Press|Kettlebell Seesaw Press', az: 44, from: .55, key: 0, m: 'shoulders;triceps', poses: [stand(kbRack, l: kbTop), stand(kbTop, l: kbRack)], props: (s, b, t) => kbs(s, b, rack: true)),
  Fig('press-pesa-una', 'One-Arm Kettlebell Military Press To The Side|One-Arm Kettlebell Para Press', az: 48, from: .55, key: 1, m: 'shoulders;triceps', poses: [stand(kbRack, l: _hold), stand(kbTop, l: const Arm(50, 86, 10, hand: Hand.open))], props: (s, b, t) => kbs(s, b, only: 1, rack: true)),
  Fig('push-press-pesa-una', 'One-Arm Kettlebell Push Press|One-Arm Kettlebell Jerk', az: 44, key: 1, m: 'shoulders;triceps,quadriceps', poses: [_tall(kbRack, l: _hold), _dipped(kbRack, l: _hold), _tall(kbTop, l: const Arm(50, 86, 10, hand: Hand.open))], props: (s, b, t) => kbs(s, b, only: 1, rack: true)),
  Fig('envion-pesa-tijera', 'One-Arm Kettlebell Split Jerk', az: 34, key: 1, m: 'shoulders;triceps,quadriceps', poses: [
    _tall(kbRack, l: _hold), _dipped(kbRack, l: _hold),
    const Pose(hip: V(-.06, .78, 0), arm: Arm.to(V(-.06, 1.86, .19), pole: V(.1, -1, .5), thumb: V(-.5, 0, -1)), armL: Arm(50, 86, 10, hand: Hand.open), leg: splitFront, legL: splitRear),
  ], props: (s, b, t) => kbs(s, b, only: 1, rack: true)),
  Fig('press-pesa-arnold', 'Kettlebell Arnold Press', az: 46, from: .55, key: 0, m: 'shoulders;triceps', poses: [stand(_p(.20, 1.48, .12, thumb: sup, pole: const V(.4, -1, .2)), l: _hold), stand(kbTop, l: _hold)], props: (s, b, t) => kbs(s, b, only: 1, rack: true)),
  Fig('push-press-pesas', 'Double Kettlebell Push Press|Double Kettlebell Jerk|Two-Arm Kettlebell Jerk', az: 44, key: 1, m: 'shoulders;triceps,quadriceps', poses: [_tall(kbRack), _dipped(kbRack), _tall(kbTop)], props: (s, b, t) => kbs(s, b, rack: true)),
  Fig('thruster-pesas', 'Kettlebell Thruster', az: 40, key: 1, m: 'shoulders,quadriceps;glutes,triceps', poses: [
    const Pose(hip: V(-.24, .50, 0), lean: 28, nod: -18, arm: kbRack, leg: Leg.foot(V(0, 0, .19), out: 20)), _tall(kbRack), _tall(kbTop),
  ], props: (s, b, t) => kbs(s, b, rack: true)),
  Fig('cargada-pesas', 'Two-Arm Kettlebell Clean', az: 42, key: 1, m: 'shoulders;hamstrings,glutes,traps', poses: [_kbHang, _dl(const Arm.to(V(.24, 1.00, .16), pole: V(-.3, .3, 1), thumb: V(-.2, 1, -.4))), _tall(kbRack)], props: _kb),
  Fig('cargada-pesa', 'Alternating Hang Clean|Double Kettlebell Alternating Hang Clean|Kettlebell Dead Clean|Kettlebell Hang Clean|One-Arm Kettlebell Clean|One-Arm Open Palm Kettlebell Clean|Open Palm Kettlebell Clean|Bottoms-Up Clean From The Hang Position', az: 42, key: 1, m: 'hamstrings,forearms;glutes,traps,shoulders', poses: [
    _kbHang.copy(armL: const Arm(30, 160, 14, hand: Hand.open)), _dl(const Arm.to(V(.24, 1.00, .14), pole: V(-.3, .3, 1), thumb: V(-.2, 1, -.4)), l: const Arm(24, 80, 20, hand: Hand.open)), _tall(kbRack, l: const Arm(24, 80, 20, hand: Hand.open)),
  ], props: (s, b, t) => _kb(s, b, t, only: 1)),
  Fig('cargada-mancuernas', 'Dumbbell Clean', az: 42, key: 1, m: 'hamstrings;quadriceps,traps,shoulders', poses: [
    const Pose(hip: V(-.24, .74, 0), lean: 52, nod: -24, arm: Arm(4, 90, 4, world: true), leg: Leg.foot(V(0, 0, .14), out: 10)), _dl(const Arm.to(V(.16, 1.16, .22), pole: V(-.2, 1, 1), thumb: thumbFwd)), _tall(const Arm.to(V(.13, 1.44, .20), pole: V(.5, -1, .1), thumb: thumbBack)),
  ], props: (s, b, t) => dbs(s, b)),
  Fig('cargada-envion-pesa', 'One-Arm Kettlebell Clean and Jerk', az: 42, key: 1, m: 'shoulders;hamstrings,triceps,quadriceps', poses: [
    _kbHang.copy(armL: const Arm(30, 160, 14, hand: Hand.open)), _tall(kbRack, l: const Arm(24, 80, 20, hand: Hand.open)), _tall(kbTop, l: const Arm(50, 86, 10, hand: Hand.open)),
  ], props: (s, b, t) => _kb(s, b, t, only: 1, sw: .45)),
  Fig('arranque-pesa', 'One-Arm Kettlebell Snatch|One-Arm Kettlebell Split Snatch', az: 40, key: 1, m: 'shoulders;hamstrings,glutes,traps', poses: [
    _kbHang.copy(armL: const Arm(30, 160, 14, hand: Hand.open)), _dl(const Arm.to(V(.36, 1.34, .16), pole: V(-.3, .3, 1), thumb: V(-.2, .4, -1)), l: const Arm(24, 80, 20, hand: Hand.open)), _tall(kbTop, l: const Arm(50, 86, 10, hand: Hand.open)),
  ], props: (s, b, t) => _kb(s, b, t, only: 1, sw: .85)),
  Fig('arranque-pesas', 'Double Kettlebell Snatch', az: 42, key: 1, m: 'shoulders;hamstrings,glutes,traps', poses: [_kbHang, _dl(const Arm.to(V(.36, 1.34, .18), pole: V(-.3, .3, 1), thumb: V(-.2, .4, -1))), _tall(kbTop)], props: (s, b, t) => _kb(s, b, t, sw: .85)),
  for (final squat in const [false, true])
    Fig(squat ? 'levantamiento-turco-sentadilla' : 'levantamiento-turco', squat ? 'Kettlebell Turkish Get-Up (Squat style)' : 'Kettlebell Turkish Get-Up (Lunge style)', az: 40, el: 14, key: .5, m: 'shoulders;abdominals,quadriceps,triceps', poses: [
      const Pose(hip: V(0, .11, 0), lean: -90, arm: Arm.to(V(-.46, .72, .20), pole: V(.3, 0, 1), thumb: pro), armL: Arm(46, 90, 4, hand: Hand.flat, sup: -90), leg: Leg.foot(V(.46, 0, .16), out: 8, pole: V(0, 1, .1)), legL: Leg(2, 24, 2, ankle: 100)),
      const Pose(hip: V(0, .12, 0), lean: -34, spin: -14, nod: -10, arm: Arm.to(V(-.24, 1.12, .20), pole: V(.3, 0, 1), thumb: pro), armL: Arm.to(V(-.44, 0, .34), pole: V(-1, 0, .4), hand: Hand.flat), leg: Leg.foot(V(.46, 0, .16), out: 8, pole: V(0, 1, .1)), legL: Leg(82, 20, 2, ankle: 100)),
      if (squat)
        const Pose(hip: V(-.24, .42, 0), lean: 24, nod: -10, arm: Arm.to(V(-.02, 1.40, .20), pole: V(.3, 0, 1), thumb: pro), armL: Arm(74, 30, 10, hand: Hand.open), leg: Leg.foot(V(0, 0, .20), out: 20))
      else
        const Pose(hip: V(-.04, .52, 0), lean: 2, arm: Arm.to(V(-.03, 1.60, .19), pole: V(.3, 0, 1), thumb: pro), armL: Arm(40, 86, 10, hand: Hand.open), leg: Leg.foot(V(.38, 0, .12), out: 4), legL: Leg.foot(V(-.56, 0, .10), heel: 60, out: 0, pole: V(.6, -1, 0))),
      const Pose(hip: V(0, .942, 0), arm: Arm.to(V(-.02, 2.02, .19), pole: V(.3, 0, 1), thumb: pro), armL: Arm(30, 86, 10, hand: Hand.open), leg: Leg.foot(V(0, 0, .13), out: 8)),
    ], props: (s, b, t) => kbs(s, b, only: 1, rack: true)),
  Fig('halo-pesa', 'Kettlebell Halo', az: 46, from: .6, m: 'shoulders;triceps,traps', cycle: (t) {
    final a = t * 2 * math.pi;
    final c = V(.02 + .22 * math.cos(a), 1.62 - .02 * math.cos(a), .22 * math.sin(a));
    return stand(Arm.to(c + V(0, 0, .05), pole: const V(.2, -.6, 1), thumb: V(-math.cos(a) * .3, 1, 0)), l: Arm.to(V(c.x, c.y, -c.z + .05), pole: const V(.2, -.6, 1), thumb: V(-math.cos(a) * .3, 1, 0)));
  }, key: 0, props: (s, b, t) => kettlebell(s, b.mid, const V(0, 0, 1), up)),
  Fig('halo-pesa-extension', 'Kettlebell Halo with Overhead Extension', az: 36, from: .6, m: 'shoulders;triceps,traps', poses: [
    stand(const Arm.to(V(.24, 1.50, .05), pole: V(.2, -.8, 1), thumb: V(-.3, 1, 0))), stand(const Arm.to(V(-.22, 1.56, .05), pole: V(.7, 1, .4), thumb: V(.3, 1, 0))), stand(const Arm.to(V(-.02, 1.96, .05), pole: V(.7, 1, .4), thumb: V(-1, .2, 0))),
  ], props: (s, b, t) => kettlebell(s, b.mid, const V(0, 0, 1), t < .5 ? up : V.lerp(up, V(-1, .1, 0), 0))),
  Fig('barco-pirata', 'Kettlebell Pirate Ships', az: 68, m: 'shoulders;obliques,abdominals', poses: [
    for (final k in const [1.0, 0.0, -1.0])
      Pose(hip: V(-.02, .88, .04 * k), twist: 44 * k, turn: 10 * k, arm: Arm.to(k == 0 ? const V(.22, .82, .045) : V(.26, 1.60, .46 * k + .045), pole: const V(-.2, -.4, 1), thumb: V(0, k == 0 ? 0 : .4, -1)), armL: Arm.to(k == 0 ? const V(.22, .82, .045) : V(.26, 1.60, -.46 * k + .045), pole: const V(-.2, -.4, 1), thumb: V(0, k == 0 ? 0 : .4, -1)), leg: const Leg.foot(V(0, 0, .30), out: 20)),
  ], key: 0, props: (s, b, t) => kettlebell(s, b.mid, b.barAxis, b.grip[1]!.dir + b.grip[-1]!.dir)),
  // ---- otros ----
  Fig('cuerdas-batalla', 'Battling Ropes', az: 40, m: 'shoulders;abdominals,forearms,quadriceps', cycle: (t) {
    final w = math.sin(2 * math.pi * t);
    Arm a(double q) => Arm.to(V(.36, .98 + .24 * q, .20), pole: const V(-.6, -.6, .8), thumb: V(1, .2 + .3 * q, 0));
    return Pose(hip: const V(-.32, .72, 0), lean: 28, nod: -16, arm: a(w), armL: a(-w), leg: const Leg.foot(V(-.18, 0, .20), out: 14));
  }, key: .25, props: (s, b, t) {
    for (final k in const [1, -1]) {
      final g = b.grip[k]!.c, e = V(1.55, .05, .06 * k);
      final ph = 2 * math.pi * t + (k == 1 ? 0 : math.pi);
      s.prop(() {
        var p = g;
        for (var i = 1; i <= 26; i++) {
          final q = i / 26;
          final amp = .20 * math.sin(math.pi * math.min(1, q * 1.05)) * (1 - .45 * q);
          final base = V.lerp(g, e, q);
          final n = V(base.x, math.max(.03, mix(g.y, .05, math.pow(q, .75).toDouble()) + amp * math.sin(ph - q * 13)), base.z);
          s.cone(p, n, .0185, .0185, k: .006, m: Mats.soft);
          p = n;
        }
      });
      rod(s, g - b.grip[k]!.axis * .06, g + b.grip[k]!.axis * .09, .021, m: Mats.grip);
    }
    post(s, 1.60, h: .30);
  }),
  Fig('volante-disco', 'Car Drivers', az: 50, from: .6, m: 'shoulders;forearms', cycle: (t) {
    final a = 70 * math.cos(2 * math.pi * t);
    return stand(_wheel(a, 1), l: _wheel(a, -1));
  }, key: 0, props: (s, b, t) => plate(s, const V(.52, 1.36, 0), const V(1, 0, 0), r: .185)),
  Fig('lanzamiento-atras', 'Backward Medicine Ball Throw|Medicine Ball Scoop Throw', az: 30, m: 'shoulders;glutes,hamstrings,lower back', poses: [
    const Pose(hip: V(-.24, .60, 0), lean: 58, nod: -20, arm: Arm.to(V(.06, .34, .11), pole: V(-.2, 0, 1), hand: Hand.open, thumb: V(1, 0, 0)), leg: Leg.foot(V(0, 0, .24), out: 16)),
    const Pose(hip: V(.04, .93, 0), lean: -6, arm: Arm.to(V(.58, 1.46, .11), pole: V(-.2, -.4, 1), hand: Hand.open, thumb: V(0, 1, 0)), leg: Leg.foot(V(0, 0, .24), out: 16, heel: 20)),
    const Pose(hip: V(.06, .95, 0), lean: -16, nod: 14, arm: Arm.to(V(-.18, 2.0, .13), pole: V(-.2, -.4, 1), hand: Hand.open, thumb: V(-1, 0, 0)), leg: Leg.foot(V(0, 0, .24), out: 16, heel: 30)),
  ], props: (s, b, t) {
    final q = math.max(0, t - .85) / .15;
    ballAt(s, b.mid + V(-.42 * q, .10 * q, 0), .115);
  }),
  Fig('lanzamiento-sobre-cabeza', 'Standing Two-Arm Overhead Throw|Catch and Overhead Throw', az: 30, m: 'shoulders,lats;triceps,abdominals', poses: [
    const Pose(hip: V(-.04, .90, 0), lean: -12, nod: -4, arm: Arm.to(V(-.32, 1.72, .11), pole: V(.5, 1, .5), hand: Hand.open, thumb: V(-1, 0, 0)), leg: Leg.foot(V(.18, 0, .12), out: 6), legL: Leg.foot(V(-.26, 0, .12), out: 8, heel: 16)),
    const Pose(hip: V(.02, .88, 0), lean: 22, nod: -8, arm: Arm.to(V(.74, 1.52, .13), pole: V(0, -.4, 1), hand: Hand.open, thumb: V(0, 1, 0)), leg: Leg.foot(V(.18, 0, .12), out: 6), legL: Leg.foot(V(-.26, 0, .12), out: 8, heel: 34)),
  ], props: (s, b, t) {
    final q = math.max(0, t - .7) / .3;
    ballAt(s, b.mid + V(.04 + .46 * q, -.02 * q, 0), .115);
  }),
  Fig('sombra-boxeo', 'Shadow Boxing', az: 34, m: 'shoulders;abdominals,triceps,biceps', poses: [
    const Pose(hip: V(-.02, .85, 0), lean: 8, twist: 26, turn: -20, nod: 4, arm: Arm.to(V(.20, 1.44, .10), pole: V(-.2, -1, .4), thumb: V(-.3, .6, -1)), armL: Arm.to(V(.74, 1.44, .0), pole: V(0, -.5, 1), thumb: pro), leg: Leg.foot(V(-.24, 0, .16), out: 26, heel: 14), legL: Leg.foot(V(.22, 0, .14), out: 0)),
    const Pose(hip: V(-.02, .85, 0), lean: 8, twist: 0, turn: 0, nod: 4, arm: Arm.to(V(.20, 1.44, .10), pole: V(-.2, -1, .4), thumb: V(-.3, .6, -1)), armL: Arm.to(V(.24, 1.42, .10), pole: V(-.2, -1, .4), thumb: V(-.3, .6, -1)), leg: Leg.foot(V(-.24, 0, .16), out: 26, heel: 20), legL: Leg.foot(V(.22, 0, .14), out: 0)),
    const Pose(hip: V(.04, .85, 0), lean: 12, twist: -34, turn: 26, nod: 4, arm: Arm.to(V(.78, 1.44, .0), pole: V(0, -.5, 1), thumb: pro), armL: Arm.to(V(.22, 1.42, .10), pole: V(-.2, -1, .4), thumb: V(-.3, .6, -1)), leg: Leg.foot(V(-.24, 0, .16), out: 4, heel: 36), legL: Leg.foot(V(.22, 0, .14), out: 0)),
  ]),
  Fig('brazos-carrera', 'Kneeling Arm Drill', az: 28, m: 'shoulders;abdominals', cycle: (t) {
    final w = math.cos(2 * math.pi * t);
    Arm a(double q) => Arm(6 - 46 * q, 6, 88 - 14 * q, rot: -10);
    return Pose(hip: const V(-.03, .52, 0), lean: 4, twist: 5 * w, arm: a(w), armL: a(-w), leg: const Leg.foot(V(-.56, 0, .10), heel: 60, out: 0, pole: V(.6, -1, 0)), legL: const Leg.foot(V(.40, 0, .10), out: 4));
  }),
];

const overBar2 = Arm.to(V(-.01, 2.03, .26), pole: V(.3, -.3, 1), thumb: pro);

/// Mano a [deg]° sobre el borde de un disco sostenido al frente.
Arm _wheel(double deg, int s) {
  final a = deg * math.pi / 180 + (s == 1 ? 0 : math.pi);
  final p = V(.52, 1.36 + .185 * math.sin(a), .185 * math.cos(a));
  // tangente al disco para que el agarre siga el borde
  return Arm.to(V(p.x, p.y, p.z * s), pole: const V(-.2, -.7, 1), thumb: V(0, math.cos(a), -math.sin(a) * s));
}

List<Pose> _upright(double z, {bool one = false}) => [
      for (final (x, y, p) in const [(.14, .80, V(-.4, 0, 1)), (.16, 1.32, V(-.1, 1, 1))]) stand(Arm.to(V(x, y, z), pole: p, thumb: pro), l: one ? _hold : null, shrug: y > 1 ? .02 : 0),
    ];

List<Pose> _clean(Arm end) => [
      const Pose(hip: V(-.27, .57, 0), lean: 57, bend: 3, nod: -32, arm: Arm.to(V(.09, .225, .25), pole: V(-.3, 0, 1), thumb: pro), leg: Leg.foot(V(0, 0, .13), out: 12)),
      const Pose(hip: V(.02, .97, 0), lean: -5, shrug: .055, arm: Arm.to(V(.15, 1.28, .27), pole: V(-.1, 1, 1), thumb: pro), leg: Leg.foot(V(0, 0, .13), out: 14, heel: 36)),
      const Pose(hip: V(-.01, .935, 0), arm: rack, leg: Leg.foot(V(0, 0, .15), out: 14)),
      Pose(hip: const V(-.01, .94, 0), arm: end, leg: const Leg.foot(V(0, 0, .15), out: 14)),
    ];

Pose _dl(Arm a, {Arm? l}) => Pose(hip: const V(.01, .95, 0), lean: -4, shrug: .03, arm: a, armL: l, leg: const Leg.foot(V(0, 0, .18), out: 14, heel: 18));

List<Pose> _seatedRow(Arm a, Arm b) => [
      for (final (q, l) in [(a, 6.0), (b, -6.0)]) Pose(hip: const V(0, .54, 0), lean: l, arm: q, leg: const Leg.foot(V(.78, .34, .12), tip: 60, out: 4, pole: V(0, 1, .2))),
    ];
void _ropeRow(Scene s, Body b, double t) {
  rowStation(s);
  final k = V(b.mid.x + mix(.13, .24, t), b.mid.y - .02, 0);
  ropeGrip(s, b, k);
  tower(s, const V(1.10, .70, 0), k, h: 1.5, back: .16);
}

/// Banco de remo en polea baja con reposapiés.
void rowStation(Scene s) {
  bench(s, x0: -.36, x1: .30, y: .43, hz: .17);
  s.prop(() {
    for (final k in const [-1.0, 1.0]) {
      s.box(tiltF(V(.845, .375, .13 * k), -30), .014, .14, .075, .008, m: Mats.grip);
    }
    s.cone(const V(.90, .34, -.13), const V(.90, .34, .13), .018, .018, m: Mats.frame);
    s.cone(const V(.90, .34, 0), const V(.94, .03, 0), .024, .024, m: Mats.frame);
    s.box(world.at(const V(.36, .10, 0)), .60, .024, .030, .010, m: Mats.frame);
  });
}

/// Barra anclada en el suelo por el otro extremo.
void landmine(Scene s, V hand) {
  const e = V(1.42, .05, 0);
  final d = (hand - e).unit;
  s.prop(() {
    s.cyl(e, hand + d * .10, .0165, m: Mats.steel);
    s.cyl(hand - d * .22, hand + d * .10, .024, m: Mats.steel);
    s.box(world.at(e), .07, .05, .07, .02, m: Mats.frame);
  });
  s.prop(() => s.cyl(hand - d * .27, hand - d * .22, .15, rd: .01, m: Mats.iron));
}
