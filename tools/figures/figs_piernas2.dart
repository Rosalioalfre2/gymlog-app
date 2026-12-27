// Zancadas, peso muerto, máquinas de pierna, pantorrilla y cadera.
import 'dart:math' as math;
import 'sdf.dart';
import 'body.dart';
import 'props.dart';
import 'fig.dart';
import 'figs_piernas.dart';

const _rear = Leg.foot(V(-.60, 0, .10), heel: 58, out: 0, pole: V(.6, -1, 0));
List<Pose> lunge(Arm arm, {double lean = 3}) => [
      Pose(hip: const V(-.60, .94, 0), lean: 1, arm: arm, leg: const Leg.foot(V(-.60, 0, .10), out: 4), legL: const Leg.foot(V(-.60, 0, .10), out: 4)),
      Pose(hip: const V(-.30, .90, 0), lean: 2, arm: arm, leg: const Leg.foot(V(.06, .12, .10), out: 4), legL: const Leg.foot(V(-.60, 0, .10), heel: 24, out: 0)),
      Pose(hip: const V(-.03, .50, 0), lean: lean, arm: arm, leg: const Leg.foot(V(.40, 0, .10), out: 4), legL: _rear),
    ];
List<Pose> backLunge(Arm arm) => [
      Pose(hip: const V(.38, .94, 0), lean: 1, arm: arm, leg: const Leg.foot(V(.40, 0, .10), out: 4), legL: const Leg.foot(V(.40, 0, .10), out: 4)),
      Pose(hip: const V(.22, .88, 0), lean: 5, arm: arm, leg: const Leg.foot(V(.40, 0, .10), out: 4), legL: const Leg.foot(V(-.10, .12, .10), heel: 30, out: 0)),
      Pose(hip: const V(-.03, .50, 0), lean: 6, arm: arm, leg: const Leg.foot(V(.40, 0, .10), out: 4), legL: _rear),
    ];
List<Pose> split(Arm arm, {double rearY = 0, double heel = 58, double rx = -.60}) => [
      Pose(hip: V(-.04, rearY > 0 ? .80 : .74, 0), lean: 2, arm: arm, leg: const Leg.foot(V(.40, 0, .10), out: 4), legL: Leg.foot(V(rx, rearY, .10), heel: heel - 14, out: 0, pole: const V(.6, -1, 0))),
      Pose(hip: V(-.05, rearY > 0 ? .52 : .49, 0), lean: 5, arm: arm, leg: const Leg.foot(V(.40, 0, .10), out: 4), legL: Leg.foot(V(rx, rearY, .10), heel: heel, out: 0, pole: const V(.6, -1, 0))),
    ];

// peso muerto
const _dl0 = Pose(hip: V(-.27, .57, 0), lean: 57, bend: 3, nod: -32, arm: Arm.to(V(.09, .225, .25), pole: V(-.3, 0, 1), thumb: pro), leg: Leg.foot(V(0, 0, .12), out: 10));
const _dl1 = Pose(hip: V(-.01, .94, 0), lean: -3, arm: Arm.to(V(.13, .80, .25), pole: V(-.5, 0, 1), thumb: pro), leg: Leg.foot(V(0, 0, .12), out: 10));
const _rdl1 = Pose(hip: V(-.24, .85, 0), lean: 74, bend: 2, nod: -26, arm: Arm.to(V(.07, .42, .25), pole: V(-.3, 0, 1), thumb: pro), leg: Leg.foot(V(0, 0, .12), out: 8));
const _stiff1 = Pose(hip: V(-.15, .91, 0), lean: 86, bend: 8, nod: -14, arm: Arm.to(V(.10, .32, .25), pole: V(-.3, 0, 1), thumb: pro), leg: Leg.foot(V(0, 0, .10), out: 6));
void _bar45(Scene s, Body b, double t) => bar(s, b, r: .215);

// levantamientos olímpicos
const _pull = Pose(hip: V(.02, .97, 0), lean: -4, shrug: .05, nod: -4, arm: Arm.to(V(.13, .92, .27), pole: V(0, .3, 1), thumb: pro), leg: Leg.foot(V(0, 0, .13), out: 14, heel: 34));
const _high = Pose(hip: V(.02, .97, 0), lean: -5, shrug: .055, arm: Arm.to(V(.15, 1.28, .27), pole: V(-.1, 1, 1), thumb: pro), leg: Leg.foot(V(0, 0, .13), out: 14, heel: 36));
const _catch = Pose(hip: V(-.18, .56, 0), lean: 20, nod: -12, arm: rack, leg: Leg.foot(V(0, 0, .19), out: 20));
const _up = Pose(hip: V(-.01, .935, 0), lean: 0, arm: rack, leg: Leg.foot(V(0, 0, .19), out: 20));
const _hangP = Pose(hip: V(-.18, .84, 0), lean: 45, nod: -22, arm: Arm.to(V(.08, .60, .27), pole: V(-.3, 0, 1), thumb: pro), leg: Leg.foot(V(0, 0, .13), out: 14));
const _sn0 = Pose(hip: V(-.27, .52, 0), lean: 55, bend: 3, nod: -32, arm: Arm.to(V(.09, .225, .46), pole: V(-.3, 0, 1), thumb: pro), leg: Leg.foot(V(0, 0, .14), out: 14));
const _snHang = Pose(hip: V(-.18, .84, 0), lean: 45, nod: -22, arm: Arm.to(V(.08, .68, .46), pole: V(-.3, 0, 1), thumb: pro), leg: Leg.foot(V(0, 0, .14), out: 14));
const _snPull = Pose(hip: V(.02, .97, 0), lean: -5, shrug: .055, arm: Arm.to(V(.15, 1.20, .44), pole: V(-.1, 1, .6), thumb: pro), leg: Leg.foot(V(0, 0, .14), out: 14, heel: 36));
const _snCatch = Pose(hip: V(-.19, .50, 0), lean: 24, nod: -14, arm: Arm.to(V(.02, 1.45, .46), pole: V(-.6, -.2, 1), thumb: pro), leg: Leg.foot(V(0, 0, .20), out: 22));
const _snUp = Pose(hip: V(-.02, .935, 0), lean: 2, arm: Arm.to(V(0, 1.96, .46), pole: V(-.6, -.2, 1), thumb: pro), leg: Leg.foot(V(0, 0, .20), out: 22));
const overBar = Arm.to(V(-.01, 2.03, .27), pole: V(.3, -.3, 1), thumb: pro);
const splitF = Leg.foot(V(.34, 0, .10), out: 0), splitR = Leg.foot(V(-.50, 0, .12), heel: 44, out: 0, pole: V(.6, -1, 0));

const swingBack = Pose(hip: V(-.24, .80, 0), lean: 62, nod: -24, arm: Arm.to(V(-.20, .62, .02), pole: V(0, .3, 1), thumb: V(0, .2, -1)), leg: Leg.foot(V(0, 0, .22), out: 14));

// máquina de prensa a 45°
const _pd = V(.707, .707, 0);
Pose _press(double l, {double z = .15, double hx = 0, double heel = 0}) => Pose(hip: const V(0, .40, 0), lean: -48, nod: 14, arm: const Arm.to(V(.06, .34, .24), pole: V(-1, -.4, .5), thumb: V(1, .3, 0)), leg: Leg.foot(V(0, .40, z) + V(_pd.x * l, _pd.y * l, 0), tip: 135 - heel, out: 8, pole: const V(-.3, 1, .15)));
void _pressMachine(Scene s, Body b, double t) {
  final f = b.sole[1]!;
  final c = V(f.o.x, f.o.y, 0) + _pd * .078;
  final n = const V(-.707, .707, 0);
  s.prop(() {
    s.box(F(c + _pd * .022 + n * .03, _pd, n, const V(0, 0, 1)), .020, .24, .30, .012, m: Mats.frame);
    for (final k in const [-1.0, 1.0]) {
      final p = c + _pd * .10 + n * .02 + V(0, 0, k * .36);
      s.cyl(p - V(0, 0, k * .05), p + V(0, 0, k * .02), .165, rd: .01, m: Mats.iron);
      s.cyl(p + V(0, 0, k * .02), p + V(0, 0, k * .10), .022, m: Mats.steel);
    }
    s.cone(c + _pd * .06 - const V(0, 0, .30), c + _pd * .06 + const V(0, 0, .30), .02, .02, m: Mats.frame);
  });
  s.prop(() {
    for (final k in const [-1.0, 1.0]) {
      s.cone(V(.30, .30, k * .25), V(1.02, 1.02, k * .25), .022, .022, m: Mats.frame);
      s.cone(V(1.02, 1.02, k * .25), V(1.02, .03, k * .25), .022, .022, m: Mats.frame);
      s.cone(V(.30, .30, k * .25), V(.30, .03, k * .25), .022, .022, m: Mats.frame);
      s.cone(V(-.30, .03, k * .25), V(1.02, .03, k * .25), .024, .024, m: Mats.frame);
    }
  });
  // asiento y respaldo
  final bd = V(math.sin(-48 * math.pi / 180), math.cos(-48 * math.pi / 180), 0), bn = V(bd.y, -bd.x, 0);
  s.prop(() {
    s.box(F(const V(0, .40, 0) - bn * .150 + bd * .34, bd, bn, const V(0, 0, 1)), .38, .036, .19, .026);
    s.box(tiltF(const V(.06, .265, 0), 28), .15, .034, .19, .026);
    s.cone(const V(-.05, .24, 0), const V(-.05, .03, 0), .03, .03, m: Mats.frame);
  });
}

Pose _legExt(double knee) => Pose(hip: const V(0, .62, 0), lean: -14, nod: 6, arm: const Arm.to(V(.02, .50, .25), pole: V(-1, 0, .5), thumb: V(1, 0, 0)), leg: Leg(77, 6, knee, ankle: 92));
void _legExtMachine(Scene s, Body b, double t) {
  seat(s, y: .515, back: 14, h: .66);
  final k = V.lerp(b.leg[1]!.b, b.leg[-1]!.b, .5), a = V.lerp(b.leg[1]!.c, b.leg[-1]!.c, .5);
  final front = (b.leg[1]!.n.cross((b.leg[1]!.c - b.leg[1]!.b).unit)).unit;
  roller(s, a + front * .078 - (a - k).unit * .03, half: .21);
  rod(s, V(k.x, k.y - .02, -.25), V(a.x, a.y, -.25) + front * .078, .018);
  stack(s, const V(-.52, 0, 0), h: 1.35, lift: .22 * t);
}

final piernas2 = <Fig>[
  // ---- zancadas ----
  Fig('zancada', 'Bodyweight Walking Lunge', az: 30, m: 'quadriceps;glutes,hamstrings', poses: lunge(const Arm(10, 60, 100, rot: -30, hand: Hand.fist))),
  Fig('zancada-barra', 'Barbell Lunge|Barbell Walking Lunge', az: 32, m: 'quadriceps;glutes,hamstrings', poses: lunge(onBack), props: (s, b, t) => bar(s, b)),
  Fig('zancada-mancuernas', 'Dumbbell Lunges', az: 30, m: 'quadriceps;glutes,hamstrings', poses: lunge(hang), props: (s, b, t) => dbs(s, b)),
  Fig('zancada-atras-mancuernas', 'Dumbbell Rear Lunge', az: 30, m: 'quadriceps;glutes,hamstrings', poses: backLunge(hang), props: (s, b, t) => dbs(s, b)),
  Fig('zancada-atras-escalon', 'Elevated Back Lunge', az: 30, m: 'quadriceps;glutes,hamstrings', poses: [
    for (final p in backLunge(onBack)) p.copy(hip: p.hip + up * .10, leg: const Leg.foot(V(.40, .12, .10), out: 4)),
  ], props: (s, b, t) {
    bar(s, b);
    box(s, const V(.44, .06, 0), .20, .06, .26, r: .015);
  }),
  Fig('zancada-pesa-bajo-pierna', 'Lunge Pass Through', az: 30, m: 'hamstrings;quadriceps,glutes', poses: [
    for (final p in lunge(const Arm(3, 90, 6, world: true))) p.copy(armL: const Arm(20, 90, 8, hand: Hand.open)),
    lunge(hang).last.copy(lean: 26, arm: const Arm.to(V(.16, .30, .05), pole: V(0, 0, 1), thumb: V(1, 0, 0)), armL: const Arm.to(V(.16, .30, .05), pole: V(0, 0, 1), thumb: V(1, 0, 0), hand: Hand.open)),
  ], props: (s, b, t) => kbs(s, b, only: 1)),
  Fig('sentadilla-dividida', 'Split Squats', az: 30, m: 'hamstrings,quadriceps;glutes', poses: split(const Arm(10, 60, 100, rot: -30))),
  Fig('sentadilla-dividida-mancuernas', 'Split Squat with Dumbbells', az: 30, m: 'quadriceps;glutes,hamstrings', poses: split(hang), props: (s, b, t) => dbs(s, b)),
  Fig('sentadilla-dividida-smith', 'Smith Single-Leg Split Squat|Lunge Sprint', az: 34, m: 'quadriceps;glutes,hamstrings', poses: split(onBack), props: (s, b, t) {
    bar(s, b, half: .80);
    smith(s, x: b.mid.x, z: .60);
  }),
  Fig('sentadilla-dividida-trx', 'Suspended Split Squat', az: 28, m: 'quadriceps;glutes,hamstrings', poses: split(const Arm(20, 50, 95, rot: -30), rearY: .34, heel: 70, rx: -.62), props: (s, b, t) {
    final a = b.sole[-1]!;
    final loop = a.p(.04, -.07, 0);
    band(s, V(loop.x, 2.05, 0), loop + up * .22, r: .008);
    band(s, loop + up * .22, a.p(.04, -.07, .06), r: .008);
    band(s, loop + up * .22, a.p(.04, -.07, -.06), r: .008);
    band(s, a.p(.04, -.085, .06), a.p(.04, -.085, -.06), r: .012);
    pullBar(s, x: loop.x, y: 2.06, half: .4, posts: false);
  }),
  for (final (id, names, arm, pr) in [
    ('subida-cajon-barra', 'Barbell Step Ups', onBack, (Scene s, Body b, double t) => bar(s, b)),
    ('subida-cajon-mancuernas', 'Dumbbell Step Ups', hang, (Scene s, Body b, double t) => dbs(s, b)),
    ('subida-cajon-rodilla', 'Step-up with Knee Raise|Single-Leg High Box Squat', const Arm(12, 50, 90, rot: -20), (Scene s, Body b, double t) {}),
  ])
    Fig(id, names, az: 30, m: id.endsWith('rodilla') ? 'glutes;quadriceps,hamstrings' : 'quadriceps;glutes,hamstrings', poses: [
      Pose(hip: const V(-.02, .84, 0), lean: 14, nod: -6, arm: arm, leg: const Leg.foot(V(.40, .40, .10), out: 4), legL: const Leg.foot(V(-.12, 0, .10), heel: 10, out: 4)),
      Pose(hip: const V(.30, 1.15, 0), lean: 10, nod: -4, arm: arm, leg: const Leg.foot(V(.40, .40, .10), out: 4), legL: const Leg(4, 0, 44, ankle: 120)),
      if (id.endsWith('rodilla')) Pose(hip: const V(.39, 1.335, 0), arm: arm, leg: const Leg.foot(V(.40, .40, .10), out: 4), legL: const Leg(92, 0, 88)) else Pose(hip: const V(.39, 1.335, 0), arm: arm, leg: const Leg.foot(V(.40, .40, .10), out: 4), legL: const Leg(2, 0, 4, ankle: 92)),
    ], props: (s, b, t) {
      pr(s, b, t);
      box(s, const V(.45, .20, 0), .21, .20, .26, r: .02);
    }),
  // ---- máquinas de cuádriceps ----
  Fig('prensa', 'Leg Press', az: 38, el: 14, m: 'quadriceps;glutes,hamstrings', poses: [_press(.60), _press(.925)], key: .35, props: _pressMachine),
  Fig('prensa-pies-juntos', 'Narrow Stance Leg Press', az: 38, el: 14, m: 'quadriceps;glutes,hamstrings', poses: [_press(.60, z: .06), _press(.925, z: .06)], key: .35, props: _pressMachine),
  Fig('prensa-gemelos', 'Calf Press On The Leg Press Machine|Calf Press', az: 38, el: 14, m: 'calves', poses: [_press(.90, heel: -20), _press(.945, heel: 26)], props: _pressMachine),
  Fig('prensa-smith', 'Smith Machine Leg Press', az: 34, m: 'quadriceps;glutes,hamstrings', poses: [
    const Pose(hip: V(0, .13, 0), lean: -90, arm: Arm(14, 80, 8, hand: Hand.flat, sup: -90), leg: Leg.foot(V(.02, .56, .13), tip: 178, out: 0, pole: V(-1, .2, .2))),
    const Pose(hip: V(0, .12, 0), lean: -90, arm: Arm(14, 80, 8, hand: Hand.flat, sup: -90), leg: Leg.foot(V(.02, 1.02, .13), tip: 178, out: 0, pole: V(-1, .2, .2))),
  ], props: (s, b, t) {
    bar(s, b, at: V(b.sole[1]!.o.x, b.sole[1]!.o.y + .092, 0), axis: const V(0, 0, 1), half: .80);
    smith(s, x: .02, h: 1.5, z: .60);
    floorMat(s, x0: -.95, x1: .45);
  }),
  Fig('maquina-hack', 'Hack Squat|Narrow Stance Hack Squats|Lying Machine Squat', az: 34, m: 'quadriceps;glutes,hamstrings', poses: [
    const Pose(hip: V(-.10, .98, 0), lean: -22, nod: 12, arm: Arm.to(V(.12, .06, .24), chest: true, pole: V(.2, -1, .8), thumb: pro), leg: Leg.foot(V(.24, .10, .15), tip: 18, out: 10, pole: V(1, .3, .2))),
    const Pose(hip: V(.07, .56, 0), lean: -22, nod: 12, arm: Arm.to(V(.12, .06, .24), chest: true, pole: V(.2, -1, .8), thumb: pro), leg: Leg.foot(V(.24, .10, .15), tip: 18, out: 10, pole: V(1, .3, .2))),
  ], props: (s, b, t) {
    final c = b.chest, p = b.pelvis;
    s.prop(() {
      final m = V.lerp(p.p(-.135, .05, 0), c.p(-.135, .25, 0), .5);
      s.box(F(m, p.x, p.y, p.z), .034, .36, .18, .026);
      for (final k in const [-1.0, 1.0]) {
        s.box(F(c.p(.02, .315, k * .16), c.x, c.y, c.z), .085, .030, .050, .024);
        s.cone(c.p(.10, .30, k * .22), c.p(-.13, .32, k * .22), .016, .016, m: Mats.frame);
      }
    });
    s.prop(() {
      final d = p.y;
      for (final k in const [-1.0, 1.0]) {
        final q = const V(.20, .18, 0) + V(0, 0, k * .28);
        s.cone(q - const V(.24, 0, 0), q - const V(.24, 0, 0) + d * 1.75, .024, .024, m: Mats.frame);
        s.cone(V(-.66, .03, k * .28), V(.50, .03, k * .28), .026, .026, m: Mats.frame);
        s.cone(q - const V(.24, 0, 0) + d * 1.6, V(-.66, .03, k * .28), .022, .022, m: Mats.frame);
      }
      s.box(tiltF(const V(.27, .075, 0), 18), .20, .018, .30, .012, m: Mats.frame);
    });
  }),
  Fig('extension-cuadriceps', 'Leg Extensions', az: 36, m: 'quadriceps', poses: [_legExt(96), _legExt(4)], props: _legExtMachine),
  Fig('extension-cuadriceps-una', 'Single-Leg Leg Extension', az: 36, m: 'quadriceps', poses: [
    for (final k in const [96.0, 4.0]) Pose(hip: const V(0, .62, 0), lean: -14, nod: 6, arm: const Arm.to(V(.02, .50, .25), pole: V(-1, 0, .5), thumb: V(1, 0, 0)), leg: Leg(77, 6, k, ankle: 92), legL: const Leg(77, 6, 96, ankle: 92)),
  ], props: (s, b, t) {
    seat(s, y: .515, back: 14, h: .66);
    final l = b.leg[1]!;
    final f = l.n.cross((l.c - l.b).unit).unit;
    roller(s, l.c + f * .078 - (l.c - l.b).unit * .03, half: .11);
    rod(s, l.b + const V(0, 0, .12), l.c + f * .078 + const V(0, 0, .11), .018);
    stack(s, const V(-.52, 0, 0), h: 1.35, lift: .22 * t);
  }),
  Fig('sentadilla-smith', 'Smith Machine Squat|Chair Squat', m: 'quadriceps;glutes,hamstrings', poses: [
    sqTop.copy(hip: const V(-.06, .92, 0), leg: const Leg.foot(V(.10, 0, .17), out: 14)),
    sqLow.copy(hip: const V(-.20, .50, 0), lean: 20, nod: -12, leg: const Leg.foot(V(.10, 0, .17), out: 14)),
  ], props: (s, b, t) {
    bar(s, b, half: .82);
    smith(s, x: -.06, z: .60);
  }),
  Fig('sentadilla-banda', 'Squats - With Bands', m: 'quadriceps;glutes,hamstrings', poses: [
    for (final p in [sqTop, sqLow]) p.copy(arm: const Arm(40, 60, 140, rot: 10, sup: -80)),
  ], props: (s, b, t) {
    for (final k in const [1, -1]) {
      band(s, V(.04, .02, .19 * k), b.grip[k]!.c);
    }
  }),
  Fig('sentadilla-sissy', 'Weighted Sissy Squat', az: 28, m: 'quadriceps;abdominals', poses: [
    const Pose(hip: V(0, .94, 0), arm: Arm.to(V(.16, .04, .06), chest: true, pole: V(0, -1, .8), thumb: V(0, 0, -1)), leg: Leg.foot(V(0, 0, .10), heel: 14, out: 4)),
    const Pose(hip: V(.10, .58, 0), lean: -44, nod: 16, arm: Arm.to(V(.16, .04, .06), chest: true, pole: V(0, -1, .8), thumb: V(0, 0, -1)), leg: Leg.foot(V(0, 0, .10), heel: 44, out: 4, pole: V(1, .2, 0))),
  ], props: (s, b, t) => plate(s, b.chest.p(.175, .26, 0), b.chest.x, r: .17)),
  Fig('sentadilla-profunda', 'Sit Squats', m: 'quadriceps;glutes,adductors', poses: [
    sqTop.copy(arm: goblet), sqLow.copy(hip: const V(-.20, .33, 0), lean: 26, nod: -14, arm: const Arm.to(V(.24, -.06, .02), chest: true, pole: V(0, -.4, 1), hand: Hand.open, thumb: V(0, 1, 0)), leg: const Leg.foot(V(0, 0, .24), out: 30)),
  ]),
  // ---- peso muerto y bisagra ----
  Fig('peso-muerto', 'Barbell Deadlift|Axle Deadlift|Deadlift with Bands|Deadlift with Chains|Clean Deadlift|Reverse Band Deadlift', az: 38, key: .45, m: 'lower back,hamstrings;glutes,quadriceps', poses: [_dl0, _dl1], props: _bar45),
  Fig('peso-muerto-arranque', 'Snatch Deadlift', az: 40, key: .45, m: 'hamstrings;lower back,glutes', poses: [_sn0, _dl1.copy(arm: const Arm.to(V(.13, .88, .46), pole: V(-.5, 0, 1), thumb: pro))], props: (s, b, t) => bar(s, b, r: .215, half: .74)),
  Fig('peso-muerto-deficit', 'Deficit Deadlift|Romanian Deadlift from Deficit', az: 38, key: .3, m: 'lower back,hamstrings;glutes,quadriceps', poses: [
    _dl0.copy(hip: const V(-.27, .62, 0), leg: const Leg.foot(V(0, .09, .12), out: 10)),
    _dl1.copy(hip: const V(-.01, 1.03, 0), arm: const Arm.to(V(.13, .89, .25), pole: V(-.5, 0, 1), thumb: pro), leg: const Leg.foot(V(0, .09, .12), out: 10)),
  ], props: (s, b, t) {
    _bar45(s, b, t);
    box(s, const V(.05, .045, 0), .24, .045, .30, r: .012);
  }),
  Fig('peso-muerto-sumo', 'Sumo Deadlift|Sumo Deadlift with Bands|Sumo Deadlift with Chains|Reverse Band Sumo Deadlift', az: 60, key: .4, m: 'hamstrings,adductors;glutes,quadriceps', poses: [
    const Pose(hip: V(-.17, .52, 0), lean: 44, nod: -26, arm: Arm.to(V(.06, .225, .13), pole: V(-.3, 0, 1), thumb: pro), leg: Leg.foot(V(0, 0, .42), out: 42)),
    const Pose(hip: V(-.02, .88, 0), lean: -2, arm: Arm.to(V(.12, .73, .14), pole: V(-.5, 0, 1), thumb: pro), leg: Leg.foot(V(0, 0, .42), out: 42)),
  ], props: _bar45),
  Fig('peso-muerto-rumano', 'Romanian Deadlift', az: -34, m: 'hamstrings;glutes,lower back', poses: [_dl1, _rdl1], props: _bar45),
  Fig('peso-muerto-piernas-rigidas', 'Stiff-Legged Barbell Deadlift|Wide Stance Stiff Legs', az: -34, m: 'hamstrings;glutes,lower back', poses: [_dl1, _stiff1], props: (s, b, t) => bar(s, b, r: .165)),
  Fig('peso-muerto-smith', 'Smith Machine Stiff-Legged Deadlift', az: -34, m: 'hamstrings;glutes,lower back', poses: [_dl1, _rdl1], props: (s, b, t) {
    bar(s, b, half: .80);
    smith(s, x: .10, z: .60);
  }),
  Fig('peso-muerto-mancuernas', 'Stiff-Legged Dumbbell Deadlift', az: -34, m: 'hamstrings;glutes,lower back', poses: [
    _dl1.copy(arm: const Arm(8, 40, 4, sup: -60, world: true)), _rdl1.copy(arm: const Arm(4, 20, 3, sup: -80, world: true)),
  ], props: (s, b, t) => dbs(s, b)),
  Fig('peso-muerto-trap', 'Trap Bar Deadlift|Car Deadlift|Rickshaw Deadlift|Leverage Deadlift', az: 44, key: .4, m: 'quadriceps;glutes,hamstrings', poses: [
    const Pose(hip: V(-.24, .56, 0), lean: 44, nod: -24, arm: Arm.to(V(.04, .26, .32), pole: V(-1, 0, .4), thumb: V(1, 0, 0)), leg: Leg.foot(V(0, 0, .12), out: 8)),
    const Pose(hip: V(-.01, .94, 0), lean: -2, arm: Arm.to(V(.02, .80, .30), pole: V(-1, 0, .4), thumb: V(1, 0, 0)), leg: Leg.foot(V(0, 0, .12), out: 8)),
  ], props: (s, b, t) {
    final y = b.mid.y, x = b.mid.x;
    s.prop(() {
      for (final k in const [-1.0, 1.0]) {
        s.cone(V(x - .32, y - .03, .16 * k), V(x, y - .03, .34 * k), .015, .015, m: Mats.steel);
        s.cone(V(x, y - .03, .34 * k), V(x + .32, y - .03, .16 * k), .015, .015, m: Mats.steel);
        s.cone(V(x - .07, y, .31 * k), V(x + .07, y, .31 * k), .014, .014, m: Mats.grip);
        s.cone(V(x, y - .03, .34 * k), V(x, y - .03, .68 * k), .022, .022, m: Mats.steel);
        s.cyl(V(x, y - .03, .50 * k), V(x, y - .03, .55 * k), .215, rd: .01, m: Mats.iron);
      }
      s.cone(V(x - .32, y - .03, -.16), V(x - .32, y - .03, .16), .015, .015, m: Mats.steel);
      s.cone(V(x + .32, y - .03, -.16), V(x + .32, y - .03, .16), .015, .015, m: Mats.steel);
    });
  }),
  Fig('peso-muerto-polea', 'Cable Deadlifts', az: 32, key: .4, m: 'quadriceps,hamstrings;glutes,lower back', poses: [
    _dl0.copy(hip: const V(-.28, .58, 0), arm: const Arm.to(V(.12, .36, .20), pole: V(-.3, 0, 1), thumb: pro)), _dl1.copy(arm: const Arm.to(V(.14, .80, .20), pole: V(-.5, 0, 1), thumb: pro)),
  ], props: (s, b, t) {
    handleBar(s, b, half: .27);
    tower(s, const V(.62, .12, 0), b.mid, h: 1.7);
  }),
  Fig('rack-pull', 'Rack Pulls|Rack Pull with Bands', az: 38, key: .3, m: 'lower back;hamstrings,traps', poses: [
    _rdl1.copy(hip: const V(-.21, .82, 0), lean: 52, nod: -24, arm: const Arm.to(V(.10, .54, .25), pole: V(-.3, 0, 1), thumb: pro)), _dl1,
  ], props: (s, b, t) {
    _bar45(s, b, t);
    for (final k in const [-1.0, 1.0]) {
      box(s, V(.10, .505, .40 * k), .28, .018, .022, m: Mats.frame);
      for (final x in const [-.16, .36]) {
        box(s, V(x, .27, .40 * k), .022, .27, .022, m: Mats.frame);
      }
    }
  }),
  Fig('peso-muerto-un-lado', 'One-Arm Side Deadlift', az: 52, key: .3, m: 'quadriceps;obliques,forearms', poses: [
    const Pose(hip: V(-.20, .58, 0), lean: 28, nod: -16, arm: Arm.to(V(.04, .225, .26), pole: V(-1, 0, .3), thumb: V(1, 0, 0)), armL: Arm(24, 80, 20, hand: Hand.open), leg: Leg.foot(V(0, 0, .12), out: 8)),
    const Pose(hip: V(0, .94, 0), arm: Arm.to(V(.02, .80, .30), pole: V(-1, 0, .3), thumb: V(1, 0, 0)), armL: Arm(20, 80, 16, hand: Hand.open), leg: Leg.foot(V(0, 0, .12), out: 8)),
  ], props: (s, b, t) => bar(s, b, at: b.grip[1]!.c, axis: const V(1, 0, 0), r: .20, half: .56)),
  Fig('peso-muerto-una-pierna', 'Kettlebell One-Legged Deadlift', az: -34, m: 'hamstrings;glutes,lower back', poses: [
    const Pose(hip: V(-.02, .94, 0), arm: hang, armL: Arm(14, 90, 8, hand: Hand.open), leg: Leg(4, 180, 8), legL: Leg.foot(V(0, 0, .06), out: 4)),
    const Pose(hip: V(-.08, .90, 0), lean: 80, nod: -20, arm: Arm(2, 0, 3, world: true), armL: Arm(100, 88, 6, hand: Hand.open), leg: Leg(4, 180, 6, ankle: 100), legL: Leg.foot(V(0, 0, .06), out: 4)),
  ], props: (s, b, t) => kbs(s, b, only: 1)),
  Fig('buenos-dias', 'Good Morning|Stiff Leg Barbell Good Morning|Good Morning off Pins|Hanging Bar Good Morning', az: -34, m: 'hamstrings,lower back;glutes', poses: [sqTop, sqLow.copy(hip: const V(-.23, .88, 0), lean: 76, nod: -28, leg: const Leg.foot(V(0, 0, .15), out: 10))], props: (s, b, t) => bar(s, b)),
  Fig('buenos-dias-sentado', 'Seated Good Mornings', az: 34, m: 'lower back;glutes', poses: [
    const Pose(hip: V(0, .55, 0), lean: 2, arm: onBack, leg: Leg.foot(V(.40, 0, .26), out: 20)), const Pose(hip: V(0, .55, 0), lean: 58, bend: 6, nod: -26, arm: onBack, leg: Leg.foot(V(.40, 0, .26), out: 20)),
  ], props: (s, b, t) {
    bar(s, b);
    bench(s, x0: -.62, x1: .18, hz: .15);
  }),
  Fig('buenos-dias-banda', 'Band Good Morning', az: -34, m: 'hamstrings;lower back,glutes', poses: [
    sqTop.copy(arm: const Arm(30, 60, 140, sup: -80)), sqLow.copy(hip: const V(-.23, .88, 0), lean: 72, nod: -26, arm: const Arm(30, 60, 140, sup: -80), leg: const Leg.foot(V(0, 0, .15), out: 10)),
  ], props: (s, b, t) {
    for (final k in const [1, -1]) {
      band(s, V(.04, .02, .15 * k), b.grip[k]!.c);
      band(s, b.grip[k]!.c, b.chest.p(-.095, .27, .07 * k));
    }
    band(s, b.chest.p(-.095, .27, -.07), b.chest.p(-.095, .27, .07));
  }),
  Fig('jalon-entre-piernas', 'Pull Through|Band Good Morning (Pull Through)', az: -34, m: 'glutes;hamstrings,lower back', poses: [
    const Pose(hip: V(-.22, .84, 0), lean: 66, nod: -26, arm: Arm.to(V(-.18, .56, .03), pole: V(0, .3, 1), thumb: V(0, .5, -1)), leg: Leg.foot(V(0, 0, .22), out: 14)),
    const Pose(hip: V(.02, .92, 0), lean: -4, arm: Arm.to(V(.16, .82, .04), pole: V(-.3, 0, 1), thumb: V(0, .5, -1)), leg: Leg.foot(V(0, 0, .22), out: 14)),
  ], props: (s, b, t) {
    ropeGrip(s, b, b.mid + (const V(-.95, .16, 0) - b.mid).unit * .14);
    tower(s, const V(-.95, .16, 0), b.mid + (const V(-.95, .16, 0) - b.mid).unit * .14, h: 1.7);
  }),
  Fig('balanceo-pesa', 'One-Arm Kettlebell Swings|Vertical Swing', az: -34, m: 'hamstrings;glutes,shoulders', poses: [
    swingBack, const Pose(hip: V(-.07, .90, 0), lean: 22, nod: -8, arm: Arm.to(V(.40, .80, .02), pole: V(0, .1, 1), thumb: V(0, .2, -1)), leg: Leg.foot(V(0, 0, .22), out: 14)),
    const Pose(hip: V(.02, .93, 0), lean: -5, arm: Arm.to(V(.60, 1.42, .02), pole: V(0, -.4, 1), thumb: V(0, .2, -1)), leg: Leg.foot(V(0, 0, .22), out: 14)),
  ], props: (s, b, t) => kettlebell(s, b.mid, const V(0, 0, 1), b.grip[1]!.dir + b.grip[-1]!.dir)),
  // ---- olímpicos ----
  Fig('cargada', 'Clean|Power Clean|Clean from Blocks|Power Clean from Blocks|Split Clean', az: 40, m: 'hamstrings,quadriceps;glutes,traps', poses: [_dl0, _pull, _high, _catch, _up], key: .78, props: _bar45),
  Fig('cargada-colgante', 'Hang Clean|Hang Clean - Below the Knees', az: 40, m: 'quadriceps,hamstrings;glutes,traps', poses: [_hangP, _pull, _high, _catch, _up], key: .78, props: _bar45),
  Fig('cargada-smith', 'Smith Machine Hang Power Clean', az: 40, m: 'hamstrings,quadriceps;glutes,traps', poses: [_hangP, _pull, _high, _catch, _up], key: .78, props: (s, b, t) {
    bar(s, b, half: .80);
    smith(s, x: .10, z: .60);
  }),
  Fig('tiron-cargada', 'Clean Pull|Clean Shrug', az: 40, m: 'quadriceps,traps;hamstrings,glutes', poses: [_dl0, _dl1.copy(lean: 6, hip: const V(-.05, .92, 0)), _pull], props: _bar45),
  Fig('tiron-arranque', 'Snatch Pull|Snatch Shrug', az: 40, m: 'hamstrings,traps;quadriceps,glutes', poses: [_sn0, _snHang, _snPull.copy(arm: const Arm.to(V(.14, .96, .46), pole: V(0, .3, 1), thumb: pro))], props: (s, b, t) => bar(s, b, r: .215, half: .74)),
  Fig('arranque', 'Snatch|Power Snatch|Snatch from Blocks|Power Snatch from Blocks|Muscle Snatch|Split Snatch', az: 40, m: 'quadriceps,hamstrings;shoulders,glutes', poses: [_sn0, _snPull, _snCatch, _snUp], key: .67, props: (s, b, t) => bar(s, b, r: .215, half: .74)),
  Fig('arranque-colgante', 'Hang Snatch|Hang Snatch - Below Knees', az: 40, m: 'hamstrings,quadriceps;shoulders,glutes', poses: [_snHang, _snPull, _snCatch, _snUp], key: .67, props: (s, b, t) => bar(s, b, r: .215, half: .74)),
  Fig('envion-tijera', 'Split Jerk|Jerk Balance', az: 34, m: 'quadriceps,shoulders;triceps,glutes', poses: [
    _up, _up.copy(hip: const V(-.05, .80, 0), lean: 4),
    const Pose(hip: V(-.06, .78, 0), lean: 0, arm: Arm.to(V(-.05, 1.85, .27), pole: V(.3, -.3, 1), thumb: pro), leg: splitF, legL: splitR),
  ], props: (s, b, t) => bar(s, b, r: .19)),
  Fig('envion-sentadilla', 'Power Jerk|Squat Jerk|Jerk Dip Squat', az: 40, m: 'quadriceps;shoulders,glutes', poses: [
    _up, _up.copy(hip: const V(-.08, .78, 0), lean: 6),
    const Pose(hip: V(-.10, .76, 0), lean: 8, arm: Arm.to(V(.0, 1.80, .27), pole: V(.3, -.3, 1), thumb: pro), leg: Leg.foot(V(0, 0, .19), out: 20)),
    _up.copy(arm: overBar),
  ], props: (s, b, t) => bar(s, b, r: .19)),
  // ---- femoral ----
  Fig('curl-femoral-acostado', 'Lying Leg Curls', az: 30, el: 14, m: 'hamstrings;calves', poses: [
    for (final k in const [6.0, 118.0]) Pose(hip: const V(0, .70, 0), lean: 88, nod: -16, arm: const Arm.to(V(.66, .52, .20), pole: V(0, -.3, 1), thumb: V(1, 0, 0)), leg: Leg(2, 0, k, ankle: 104)),
  ], props: (s, b, t) {
    box(s, const V(.22, .575, 0), .46, .038, .19, r: .026, deg: -2);
    box(s, const V(-.36, .575, 0), .13, .038, .19, r: .026, deg: 8);
    for (final x in const [-.30, .50]) {
      box(s, V(x, .27, 0), .026, .27, .04, m: Mats.frame);
      box(s, V(x, .022, 0), .03, .022, .24, m: Mats.frame);
    }
    box(s, const V(.10, .10, 0), .40, .026, .03, m: Mats.frame);
    final l = b.leg[1]!;
    final k = V.lerp(l.b, b.leg[-1]!.b, .5), a = V.lerp(l.c, b.leg[-1]!.c, .5);
    final back = -(l.n.cross((l.c - l.b).unit)).unit;
    roller(s, a + back * .080 - (a - k).unit * .03, half: .21);
    rod(s, V(k.x, k.y - .03, -.25), V(a.x, a.y, -.25) + back * .08, .018);
  }),
  Fig('curl-femoral-sentado', 'Seated Leg Curl', az: 36, m: 'hamstrings;calves', poses: [
    for (final k in const [6.0, 104.0]) Pose(hip: const V(0, .62, 0), lean: -16, nod: 8, arm: const Arm.to(V(.02, .50, .25), pole: V(-1, 0, .5), thumb: V(1, 0, 0)), leg: Leg(76, 6, k, ankle: 92)),
  ], props: (s, b, t) {
    seat(s, y: .515, back: 16, h: .66);
    final l = b.leg[1]!;
    final k = V.lerp(l.b, b.leg[-1]!.b, .5), a = V.lerp(l.c, b.leg[-1]!.c, .5);
    final back = -(l.n.cross((l.c - l.b).unit)).unit;
    roller(s, a + back * .080, half: .21);
    roller(s, k + const V(-.08, .115, 0), half: .24);
    rod(s, V(k.x, k.y - .02, -.27), V(a.x, a.y, -.27) + back * .08, .018);
    stack(s, const V(-.52, 0, 0), h: 1.35, lift: .22 * t);
  }),
  Fig('curl-femoral-de-pie', 'Standing Leg Curl', az: -34, m: 'hamstrings;calves', poses: [
    for (final k in const [8.0, 108.0]) Pose(hip: const V(0, .94, 0), lean: 14, nod: -6, arm: const Arm.to(V(.46, 1.12, .20), pole: V(-.4, -1, .5), thumb: V(0, 1, 0)), leg: Leg(12, 0, k, ankle: 100), legL: const Leg.foot(V(0, 0, .09), out: 4)),
  ], props: (s, b, t) {
    final l = b.leg[1]!;
    final back = -(l.n.cross((l.c - l.b).unit)).unit;
    roller(s, l.c + back * .080 - (l.c - l.b).unit * .02, half: .10);
    rod(s, l.b + const V(.02, 0, .13), l.c + back * .08 + const V(0, 0, .10), .018);
    box(s, const V(.17, .74, 0), .034, .15, .17, r: .026);
    box(s, const V(.30, .55, 0), .026, .55, .05, m: Mats.frame);
    box(s, const V(.16, .022, 0), .34, .022, .05, m: Mats.frame);
    rod(s, const V(.30, 1.08, 0), const V(.46, 1.12, 0), .016);
    rod(s, const V(.46, 1.12, -.26), const V(.46, 1.12, .26), .015, m: Mats.grip);
  }),
  Fig('curl-femoral-balon', 'Ball Leg Curl', az: 28, el: 12, m: 'hamstrings;glutes,calves', poses: [
    const Pose(hip: V(0, .36, 0), lean: -119, arm: Arm(38, 90, 4, hand: Hand.flat, sup: -90), leg: Leg.foot(V(.86, .60, .08), tip: 40, out: 0, pole: V(0, 1, 0))),
    const Pose(hip: V(0, .42, 0), lean: -126, arm: Arm(40, 90, 4, hand: Hand.flat, sup: -90), leg: Leg.foot(V(.42, .62, .08), tip: 0, out: 0, pole: V(0, 1, 0))),
  ], props: (s, b, t) {
    ballAt(s, V(mix(.72, .42, t), .31, 0), .30);
    floorMat(s, x0: -.85, x1: 1.05);
  }),
  Fig('curl-femoral-banda', 'Seated Band Hamstring Curl', az: 34, m: 'hamstrings;calves', poses: [
    for (final k in const [22.0, 104.0]) Pose(hip: const V(0, .55, 0), lean: -4, arm: const Arm.to(V(.02, .42, .20), pole: V(-1, 0, .5), thumb: V(1, 0, 0)), leg: Leg(86, 6, k, ankle: 92)),
  ], props: (s, b, t) {
    bench(s, x0: -.34, x1: .26, hz: .16);
    for (final k in const [1, -1]) {
      band(s, b.leg[k]!.c - const V(.03, .02, 0), V(1.05, .30, .06 * k));
    }
    band(s, b.leg[1]!.c - const V(.045, .02, 0), b.leg[-1]!.c - const V(.045, .02, 0), r: .014);
    box(s, const V(1.08, .30, 0), .03, .30, .06, m: Mats.frame);
  }),
  Fig('ghd-femoral', 'Glute Ham Raise|Floor Glute-Ham Raise|Natural Glute Ham Raise', az: -34, m: 'hamstrings;glutes,calves', poses: [
    const Pose(hip: V(.40, .72, 0), lean: 86, nod: -12, arm: Arm.to(V(.12, .02, .05), chest: true, pole: V(0, -.6, 1), thumb: V(0, 1, 0)), leg: Leg.foot(V(-.55, .72, .09), tip: 88, out: 0, pole: V(0, -1, 0))),
    const Pose(hip: V(.10, 1.05, 0), lean: 16, arm: Arm.to(V(.12, .02, .05), chest: true, pole: V(0, -.6, 1), thumb: V(0, 1, 0)), leg: Leg.foot(V(-.55, .72, .09), tip: 88, out: 0, pole: V(.4, -1, 0))),
  ], props: (s, b, t) {
    s.prop(() => s.cyl(const V(.02, .56, -.24), const V(.02, .56, .24), .13, rd: .03, m: Mats.pad));
    box(s, const V(-.60, .70, 0), .018, .16, .20, m: Mats.frame);
    roller(s, const V(-.44, .80, 0), half: .20);
    box(s, const V(-.26, .40, 0), .36, .026, .03, m: Mats.frame);
    for (final x in const [-.58, .02]) {
      box(s, V(x, .24, 0), .026, .24, .04, m: Mats.frame);
      box(s, V(x, .022, 0), .03, .022, .24, m: Mats.frame);
    }
  }),
];
