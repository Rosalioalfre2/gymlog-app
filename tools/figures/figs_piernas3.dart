// Glúteos, pantorrillas y cadera.
import 'sdf.dart';
import 'body.dart';
import 'props.dart';
import 'fig.dart';
import 'figs_piernas.dart';

const flatDown = Arm(16, 90, 4, hand: Hand.flat, sup: -90); // acostado boca arriba, palmas al suelo
const quadArm = Arm.to(V(.47, .01, .17), pole: V(-1, 0, .6), hand: Hand.flat);
const quadLeg = Leg(80, 0, 88, ankle: 164);
const quadruped = Pose(hip: V(0, .51, 0), lean: 80, nod: -14, arm: quadArm, leg: quadLeg);
const standT = Pose(hip: V(0, .943, 0), arm: Arm(10, 80, 10, hand: Hand.open), leg: Leg.foot(V(0, 0, .10), out: 8));
const _bf = Leg.foot(V(.42, 0, .13), out: 6, pole: V(.2, 1, .1));
const bridgeLow = Pose(hip: V(0, .11, 0), lean: -90, arm: flatDown, leg: _bf);
const bridgeTop = Pose(hip: V(-.05, .37, 0), lean: -124, nod: 24, arm: Arm.to(V(.04, .012, .30), pole: V(0, 1, .4), hand: Hand.flat), leg: _bf);
const _onStep = Leg.foot(V(0, .10, .10), heel: -16, out: 4), _onStepUp = Leg.foot(V(0, .10, .10), heel: 34, out: 4);
void _step(Scene s) => box(s, const V(.21, .05, 0), .13, .05, .27, r: .012);
Pose _calf(Arm a, bool top, {double lean = 0}) => Pose(hip: V(.0, top ? 1.10 : 1.02, 0), lean: lean, arm: a, leg: top ? _onStepUp : _onStep);
const holdFront = Arm.to(V(.42, 1.12, .16), pole: V(-.4, -1, .5), thumb: V(0, 1, 0));
void _support(Scene s) {
  for (final k in const [-1.0, 1.0]) {
    rod(s, V(.44, .02, k * .26), V(.44, 1.12, k * .26), .018);
  }
  rod(s, const V(.44, 1.12, -.26), const V(.44, 1.12, .26), .018);
}

Pose _seatCalf(bool top, {Arm? arm}) => Pose(hip: const V(0, .55, 0), lean: 4, arm: arm ?? const Arm.to(V(.40, .74, .16), pole: V(-.4, -1, .6), thumb: V(0, .3, -1)), leg: Leg.foot(V(.44, .08, .12), heel: top ? 32 : -12, out: 2, pole: const V(.6, 1, 0)));

final piernas3 = <Fig>[
  Fig('zancada-lateral-barra', 'Barbell Side Split Squat', az: 74, m: 'quadriceps,adductors;glutes', poses: [
    sqTop.copy(hip: const V(-.02, .86, 0), leg: const Leg.foot(V(0, 0, .44), out: 26)),
    sqLow.copy(hip: const V(-.18, .52, .24), lean: 26, nod: -14, leg: const Leg.foot(V(0, 0, .44), out: 26)),
  ], props: (s, b, t) => bar(s, b)),
  Fig('sentadilla-cinturon', 'Weighted Squat', az: 56, m: 'quadriceps;glutes,hamstrings', poses: [
    sqTop.copy(hip: const V(-.02, 1.20, 0), arm: const Arm(24, 60, 100, rot: -40), leg: const Leg.foot(V(0, .28, .28), out: 24)),
    sqLow.copy(hip: const V(-.22, .80, 0), lean: 30, nod: -18, arm: const Arm(40, 30, 90, rot: -30), leg: const Leg.foot(V(0, .28, .28), out: 24)),
  ], props: (s, b, t) {
    for (final k in const [-1.0, 1.0]) {
      box(s, V(.05, .14, .30 * k), .24, .14, .12, r: .015);
    }
    final p = b.pelvis;
    final c = p.p(.03, -.42, 0);
    band(s, p.p(.09, .05, .06), V(c.x, c.y + .15, 0), r: .006);
    band(s, p.p(.09, .05, -.06), V(c.x, c.y + .15, 0), r: .006);
    plate(s, V(c.x, c.y, 0), const V(0, 0, 1), r: .15);
  }),
  // ---- glúteos ----
  Fig('puente-gluteo', 'Butt Lift (Bridge)|Pelvic Tilt Into Bridge', az: 26, el: 12, m: 'glutes;hamstrings,lower back', poses: [bridgeLow, bridgeTop], props: (s, b, t) => floorMat(s, x0: -.88, x1: .72)),
  Fig('puente-gluteo-barra', 'Barbell Glute Bridge', az: 32, el: 13, m: 'glutes;hamstrings', poses: [
    for (final p in [bridgeLow, bridgeTop]) p.copy(arm: Arm.to(p.hip + V(.03, .135, .24), pole: const V(0, -1, .6), thumb: pro)),
  ], props: (s, b, t) {
    bar(s, b, at: b.pelvis.p(.135, .0, 0), axis: const V(0, 0, 1));
    floorMat(s, x0: -.88, x1: .72);
  }),
  Fig('hip-thrust', 'Barbell Hip Thrust', az: 32, el: 11, m: 'glutes;hamstrings', poses: [
    const Pose(hip: V(-.04, .24, 0), lean: -62, nod: 20, arm: Arm.to(V(.05, .36, .25), pole: V(-.3, -1, .8), thumb: pro), leg: Leg.foot(V(.46, 0, .14), out: 8, pole: V(0, 1, .1))),
    const Pose(hip: V(.0, .50, 0), lean: -92, nod: 26, arm: Arm.to(V(.02, .64, .25), pole: V(-.3, -1, .8), thumb: pro), leg: Leg.foot(V(.46, 0, .14), out: 8, pole: V(0, 1, .1))),
  ], props: (s, b, t) {
    bar(s, b, at: b.pelvis.p(.135, .0, 0), axis: const V(0, 0, 1));
    box(s, const V(-.60, .355, 0), .15, .042, .50, r: .026);
    for (final k in const [-1.0, 1.0]) {
      box(s, V(-.60, .16, .36 * k), .035, .16, .03, m: Mats.frame);
      box(s, V(-.60, .02, .36 * k), .16, .02, .035, m: Mats.frame);
    }
  }),
  Fig('puente-una-pierna', 'Single Leg Glute Bridge', az: 26, el: 12, m: 'glutes;hamstrings', poses: [
    bridgeLow.copy(leg: const Leg(38, 0, 0, ankle: 100), legL: _bf), bridgeTop.copy(leg: const Leg(4, 0, 0, ankle: 100), legL: _bf),
  ], props: (s, b, t) => floorMat(s, x0: -.88, x1: .72)),
  Fig('puente-banda', 'Hip Lift with Band', az: 30, el: 13, m: 'glutes;hamstrings', poses: [bridgeLow, bridgeTop], props: (s, b, t) {
    final p = b.pelvis;
    band(s, p.p(.125, .02, -.14), p.p(.125, .02, .14), r: .014);
    for (final k in const [-1.0, 1.0]) {
      band(s, p.p(.125, .02, .14 * k), V(-.02, .06, .44 * k), r: .012);
      dumbbell(s, V(-.02, .055, .44 * k), const V(1, 0, 0), r: .055);
    }
    floorMat(s, x0: -.88, x1: .72);
  }),
  Fig('puente-balon', 'Physioball Hip Bridge', az: 28, m: 'glutes;hamstrings', poses: [
    const Pose(hip: V(.02, .30, 0), lean: -56, nod: 14, arm: Arm(24, 90, 30, hand: Hand.open), leg: Leg.foot(V(.50, 0, .14), out: 8, pole: V(0, 1, .1))),
    const Pose(hip: V(.02, .54, 0), lean: -90, nod: 14, arm: Arm(40, 90, 20, hand: Hand.open), leg: Leg.foot(V(.50, 0, .14), out: 8, pole: V(0, 1, .1))),
  ], props: (s, b, t) => ballAt(s, const V(-.48, .28, 0), .28)),
  Fig('patada-gluteo', 'Glute Kickback|Rear Leg Raises', az: -26, m: 'glutes;hamstrings', poses: [quadruped, quadruped.copy(leg: const Leg(-14, 0, 20, ankle: 130), legL: quadLeg)], props: (s, b, t) => floorMat(s, x0: -.80, x1: .85)),
  Fig('patada-gluteo-polea', 'One-Legged Cable Kickback', az: -28, m: 'glutes;hamstrings', poses: [
    for (final e in const [6.0, -44.0]) Pose(hip: const V(0, .935, 0), lean: 16, nod: -6, arm: holdFront, leg: Leg(e, 0, 6, ankle: 96), legL: const Leg.foot(V(0, 0, .08), out: 4)),
  ], props: (s, b, t) {
    tower(s, const V(.62, .12, .0), null, h: 1.75);
    ankleStrap(s, b.leg[1]!, const V(.62, .12, 0), steel: true);
  }),
  Fig('extension-cadera-banda', 'Hip Extension with Bands', az: -28, m: 'glutes;hamstrings', poses: [
    for (final e in const [2.0, -42.0]) Pose(hip: const V(0, .935, 0), lean: 12, nod: -6, arm: const Arm.to(V(.50, 1.05, .05), pole: V(-.4, -1, .5), thumb: V(0, 1, 0)), leg: Leg(e, 0, 4, ankle: 96), legL: const Leg.foot(V(0, 0, .08), out: 4)),
  ], props: (s, b, t) {
    post(s, .56);
    ankleStrap(s, b.leg[1]!, const V(.53, .12, 0));
  }),
  Fig('flexion-cadera-banda', 'Hip Flexion with Band', az: 34, m: 'quadriceps;abdominals', poses: [
    const Pose(hip: V(0, .935, 0), lean: 2, arm: Arm(14, 60, 80, rot: -30), leg: Leg(-14, 0, 10), legL: Leg.foot(V(0, 0, .08), out: 4)),
    const Pose(hip: V(0, .935, 0), lean: 2, arm: Arm(14, 60, 80, rot: -30), leg: Leg(88, 0, 88), legL: Leg.foot(V(0, 0, .08), out: 4)),
  ], props: (s, b, t) {
    post(s, -.72, h: .8);
    ankleStrap(s, b.leg[1]!, const V(-.69, .12, 0));
  }),
  Fig('elevacion-pierna-atras', 'Leg Lift', az: -28, m: 'glutes;hamstrings', poses: [
    for (final (e, k) in const [(0.0, 8.0), (-22.0, 62.0)]) Pose(hip: const V(0, .935, 0), lean: 10, nod: -4, arm: holdFront, leg: Leg(e, 0, k, ankle: 100), legL: const Leg.foot(V(0, 0, .08), out: 4)),
  ], props: (s, b, t) => _support(s)),
  Fig('sentadilla-arrodillado', 'Kneeling Squat|Kneeling Jump Squat', az: 36, m: 'glutes;quadriceps,hamstrings', poses: [
    const Pose(hip: V(-.24, .27, 0), lean: 30, nod: -14, arm: onBack, leg: Leg(99, 14, 148, ankle: 165)),
    const Pose(hip: V(0, .52, 0), lean: 2, arm: onBack, leg: Leg(3, 14, 92, ankle: 165)),
  ], props: (s, b, t) {
    bar(s, b);
    floorMat(s, x0: -.72, x1: .42);
  }),
  Fig('aleteo-banco', 'Flutter Kicks', az: -30, el: 14, m: 'glutes;hamstrings', cycle: (t) {
    final a = 14 * cyc(const [1, 0, -1, 0], t);
    return Pose(hip: const V(-.04, .565, 0), lean: 90, nod: -10, arm: const Arm.to(V(.66, .44, .18), pole: V(0, 0, 1), thumb: V(0, 0, -1)), leg: Leg(a - 4, 0, 4, ankle: 150), legL: Leg(-a - 4, 0, 4, ankle: 150));
  }, props: (s, b, t) => bench(s, x0: -.10, x1: 1.0)),
  Fig('equilibrio-balon', 'Downward Facing Balance', az: -30, m: 'glutes;abdominals,hamstrings', poses: [
    const Pose(hip: V(-.05, .60, 0), lean: 100, nod: -20, arm: Arm.to(V(.46, .0, .20), pole: V(-1, .2, .5), hand: Hand.flat), leg: Leg(28, 8, 40, ankle: 120)),
    const Pose(hip: V(0, .64, 0), lean: 93, nod: -24, arm: Arm.to(V(.52, .0, .20), pole: V(-1, .2, .5), hand: Hand.flat), leg: Leg(-8, 8, 2, ankle: 150)),
  ], props: (s, b, t) => ballAt(s, const V(.05, .27, 0), .27)),
  Fig('puente-aductor-tijera', 'Windmills', az: 58, el: 34, m: 'abductors;glutes,lower back', poses: [
    const Pose(hip: V(0, .11, 0), lean: -90, arm: Arm(88, 90, 3, hand: Hand.flat, sup: -90), leg: Leg(4, 40, 2, ankle: 104)),
    const Pose(hip: V(0, .13, 0), lean: -90, spin: -26, twist: 24, arm: Arm(88, 92, 3, hand: Hand.flat, sup: -90), leg: Leg(84, -52, 4, ankle: 104), legL: Leg(4, 30, 2, ankle: 104)),
  ], props: (s, b, t) => floorMat(s, x0: -.88, x1: .95, hz: .72)),
  // ---- pantorrillas ----
  Fig('gemelos-maquina', 'Standing Calf Raises', az: -34, m: 'calves', poses: [for (final u in const [false, true]) _calf(const Arm.to(V(.16, .02, .20), chest: true, pole: V(-.1, -1, .7), thumb: V(0, 1, 0)), u)], props: (s, b, t) {
    _step(s);
    s.prop(() {
      for (final k in const [-1.0, 1.0]) {
        s.box(F(b.chest.p(.02, .318, k * .15), b.chest.x, b.chest.y, b.chest.z), .10, .032, .052, .026);
        s.cone(b.chest.p(.11, .32, k * .15), V(.42, b.chest.p(0, .30, 0).y + .02, k * .15), .018, .018, m: Mats.frame);
      }
      s.cone(V(.42, b.chest.p(0, .30, 0).y + .02, -.15), V(.42, b.chest.p(0, .30, 0).y + .02, .15), .020, .020, m: Mats.frame);
    });
    stack(s, const V(.54, 0, 0), h: 1.75, lift: .10 * t);
  }),
  Fig('gemelos-barra', 'Standing Barbell Calf Raise|Rocking Standing Calf Raise', az: -34, m: 'calves', poses: [for (final u in const [false, true]) _calf(onBack, u)], props: (s, b, t) {
    _step(s);
    bar(s, b);
  }),
  Fig('gemelos-smith', 'Smith Machine Calf Raise', az: -34, m: 'calves', poses: [for (final u in const [false, true]) _calf(onBack, u)], props: (s, b, t) {
    _step(s);
    bar(s, b, half: .80);
    smith(s, x: -.05, z: .60);
  }),
  Fig('tibial-smith', 'Smith Machine Reverse Calf Raises', az: 38, m: 'tibialis;calves', poses: [
    for (final k in const [-22.0, 18.0]) Pose(hip: const V(0, 1.03, 0), arm: onBack, leg: Leg.foot(const V(0, .10, .10), tip: k, out: 4)),
  ], props: (s, b, t) {
    box(s, const V(-.10, .05, 0), .13, .05, .27, r: .012);
    bar(s, b, half: .80);
    smith(s, x: -.05, z: .60);
  }),
  Fig('gemelos-mancuerna', 'Standing Dumbbell Calf Raise|Calf Raise On A Dumbbell', az: -34, m: 'calves', poses: [for (final u in const [false, true]) _calf(hang, u)], props: (s, b, t) {
    _step(s);
    dbs(s, b);
  }),
  Fig('gemelos-banda', 'Calf Raises - With Bands', az: -34, m: 'calves', poses: [
    for (final h in const [0.0, 36.0]) Pose(hip: V(0, h > 0 ? 1.02 : .943, 0), arm: const Arm(30, 60, 142, rot: 6, sup: -80), leg: Leg.foot(const V(0, 0, .10), heel: h, out: 4)),
  ], props: (s, b, t) {
    for (final k in const [1, -1]) {
      band(s, V(.12, .02, .10 * k), b.grip[k]!.c);
    }
  }),
  Fig('gemelos-burro', 'Donkey Calf Raises', az: -30, m: 'calves', poses: [
    for (final u in const [false, true]) Pose(hip: V(.04, u ? 1.08 : 1.00, 0), lean: u ? 88 : 80, nod: -20, arm: const Arm.to(V(.62, .74, .18), pole: V(0, 0, 1), thumb: pro), leg: u ? _onStepUp : _onStep),
  ], props: (s, b, t) {
    _step(s);
    box(s, b.pelvis.p(-.145, .02, 0), .034, .11, .19, r: .026, deg: -(84.0));
    rod(s, b.pelvis.p(-.19, .02, 0), V(-.30, b.pelvis.o.y + .24, 0), .02);
    rod(s, const V(.62, .74, -.28), const V(.62, .74, .28), .018);
    for (final k in const [-1.0, 1.0]) {
      rod(s, V(.62, .02, .28 * k), V(.62, .74, .28 * k), .018);
    }
  }),
  Fig('gemelos-sentado-maquina', 'Seated Calf Raise', az: 40, m: 'calves', poses: [for (final u in const [false, true]) _seatCalf(u)], props: (s, b, t) {
    bench(s, x0: -.24, x1: .16, hz: .17);
    box(s, const V(.66, .04, 0), .12, .04, .24, r: .012);
    final k = V.lerp(b.leg[1]!.b, b.leg[-1]!.b, .5);
    s.prop(() => s.box(world.at(k + const V(-.05, .085, 0)), .075, .034, .21, .026));
    rod(s, k + const V(-.02, .12, 0), k + const V(.12, .28, 0), .018);
    rod(s, k + const V(-.02, .12, 0), k + const V(.62, .02, 0), .022);
    plate(s, k + const V(.44, .05, .06), const V(0, 0, 1), r: .15);
    rod(s, V(k.x + .62, 0, 0), V(k.x + .62, k.y + .02, 0), .022);
  }),
  Fig('gemelos-sentado-barra', 'Barbell Seated Calf Raise', az: 40, m: 'calves', poses: [
    for (final u in const [false, true]) _seatCalf(u, arm: Arm.to(V(.33, u ? .755 : .68, .24), pole: const V(-.6, -1, .6), thumb: pro)),
  ], props: (s, b, t) {
    bench(s, x0: -.40, x1: .16, hz: .17);
    box(s, const V(.66, .04, 0), .12, .04, .24, r: .012);
    bar(s, b, r: .14);
  }),
  Fig('gemelos-sentado-mancuerna', 'Dumbbell Seated One-Leg Calf Raise', az: 40, m: 'calves', poses: [
    for (final u in const [false, true]) _seatCalf(u, arm: Arm.to(V(.33, u ? .775 : .70, .13), pole: const V(-.6, -1, .6), thumb: pro)).copy(legL: const Leg.foot(V(.40, 0, .16), out: 10, pole: V(.6, 1, 0)), armL: const Arm.to(V(.28, .67, .16), pole: V(-.6, -1, .6), hand: Hand.open, thumb: pro)),
  ], props: (s, b, t) {
    bench(s, x0: -.40, x1: .16, hz: .17);
    box(s, const V(.66, .04, .10), .12, .04, .12, r: .012);
    dumbbell(s, b.grip[1]!.c, b.grip[1]!.axis, r: .058);
  }),
  Fig('tabla-equilibrio', 'Balance Board', az: 72, m: 'calves;tibialis,quadriceps', poses: [
    for (final k in const [-1.0, 1.0]) Pose(hip: V(-.03, 1.00, .03 * k), tilt: -5 * k, side: -8 * k, lean: 4, arm: Arm(66 + 14 * k, 90, 10, hand: Hand.open), armL: Arm(66 - 14 * k, 90, 10, hand: Hand.open), leg: Leg.foot(V(0, .115 - .030 * k, .17), out: 8), legL: Leg.foot(V(0, .115 + .030 * k, .17), out: 8)),
  ], props: (s, b, t) {
    final a = mix(-1, 1, t) * -10.0;
    s.prop(() {
      s.box(world.at(const V(.05, .105, 0)).rot(const V(1, 0, 0), -a), .17, .012, .32, .010, m: Mats.wood);
      s.cyl(const V(-.12, .048, 0), const V(.22, .048, 0), .046, m: Mats.iron);
    });
  }),
  Fig('circulos-tobillo', 'Ankle Circles', az: 34, m: 'calves;tibialis', cycle: (t) => Pose(
      hip: const V(0, .943, 0), arm: const Arm(10, 80, 10, hand: Hand.open), armL: const Arm.to(V(.40, 1.12, .16), pole: V(-.4, -1, .5), thumb: V(0, 1, 0)), //
      leg: Leg(30 + 3 * cyc(const [0, 1, 0, -1], t), 6, 22, ankle: 108 + 26 * cyc(const [1, 0, -1, 0], t), rot: 16 * cyc(const [0, 1, 0, -1], t)), legL: const Leg.foot(V(0, 0, .08), out: 4)), props: (s, b, t) => _support(s)),
  Fig('circulos-rodilla', 'Knee Circles', az: 40, m: 'calves;quadriceps', cycle: (t) {
    final a = cyc(const [0, 1, 0, -1], t), c = cyc(const [1, 0, -1, 0], t);
    return Pose(hip: V(-.10 - .03 * c, .80, .03 * a), lean: 32, nod: -12, arm: const Arm.to(V(.16, .56, .10), pole: V(-.4, .2, 1), hand: Hand.open, thumb: V(0, 0, -1)), leg: Leg.foot(const V(0, 0, .07), out: 2, pole: V(1, 0, .8 * a)), legL: Leg.foot(const V(0, 0, .07), out: 2, pole: V(1, 0, -.8 * a)));
  }),
  // ---- aductores y abductores ----
  for (final (id, name, m, a, b) in const [
    ('maquina-aductor', 'Thigh Adductor', 'adductors', 44.0, 8.0),
    ('maquina-abductor', 'Thigh Abductor', 'abductors;glutes', 8.0, 44.0),
  ])
    Fig(id, name, az: 70, el: 14, m: m, poses: [
      for (final p in [a, b]) Pose(hip: const V(0, .58, 0), lean: -14, nod: 8, arm: const Arm.to(V(.05, .52, .27), pole: V(-1, 0, .6), thumb: V(1, 0, 0)), leg: Leg(78, p, 74, ankle: 92)),
    ], props: (s, b, t) {
      seat(s, y: .475, back: 14, h: .66);
      for (final k in const [1, -1]) {
        final l = b.leg[k]!;
        final o = l.n * k.toDouble() * (id == 'maquina-aductor' ? -1 : 1);
        s.prop(() {
          final u = (l.b - l.a).unit;
          s.box(F(l.b - u * .05 + o * .092, u, o, u.cross(o)), .085, .024, .060, .020);
          s.cone(l.b - u * .05 + o * .11, V(.16, .36, .16 * k), .018, .018, m: Mats.frame);
        });
        final f = b.sole[k]!;
        s.prop(() => s.box(F(f.p(.04, -.095, 0), f.x, f.y, f.z), .13, .012, .05, .008, m: Mats.frame));
      }
    }),
  Fig('aductor-polea', 'Cable Hip Adduction', az: 78, m: 'adductors', poses: [
    for (final (e, p) in const [(30.0, 90.0), (12.0, -90.0)]) Pose(hip: const V(0, .94, 0), arm: const Arm(24, 90, 60, rot: -40, hand: Hand.open), armL: const Arm.to(V(.05, 1.02, .52), pole: V(-.4, -1, .3), thumb: V(0, 1, 0)), leg: Leg(e, p, 4, ankle: 94), legL: const Leg.foot(V(0, 0, .09), out: 4)),
  ], props: (s, b, t) {
    tower(s, const V(0, .12, .86), null, h: 1.75, face: const V(0, 0, -1));
    ankleStrap(s, b.leg[1]!, const V(0, .12, .86), steel: true);
    post(s, .05, z: -.55, h: 1.05);
  }),
  Fig('abductor-banda', 'Band Hip Adductions|Side Leg Raises', az: 78, m: 'abductors,adductors', poses: [
    for (final (e, p) in const [(4.0, -90.0), (42.0, 90.0)]) Pose(hip: const V(0, .94, 0), arm: const Arm(24, 90, 60, rot: -40, hand: Hand.open), armL: const Arm.to(V(.05, 1.02, .52), pole: V(-.4, -1, .3), thumb: V(0, 1, 0)), leg: Leg(e, p, 4, ankle: 94), legL: const Leg.foot(V(0, 0, .09), out: 4)),
  ], props: (s, b, t) {
    post(s, .05, z: -.55, h: 1.05);
    ankleStrap(s, b.leg[1]!, const V(.05, .12, -.52));
  }),
  Fig('paso-monstruo', 'Monster Walk', az: 72, m: 'abductors;glutes', poses: [
    const Pose(hip: V(-.10, .84, 0), lean: 20, nod: -8, arm: Arm(30, 50, 100, rot: -40), leg: Leg.foot(V(0, 0, .16), out: 6), legL: Leg.foot(V(0, 0, .16), out: 6)),
    const Pose(hip: V(-.10, .82, .06), lean: 20, nod: -8, arm: Arm(30, 50, 100, rot: -40), leg: Leg.foot(V(0, 0, .46), out: 6), legL: Leg.foot(V(0, 0, .16), out: 6)),
  ], props: (s, b, t) {
    final a = b.leg[1]!, c = b.leg[-1]!;
    V at(Limb l, double q) => l.b + (l.c - l.b) * q;
    for (final q in const [.72, .80]) {
      band(s, at(a, q) + const V(.045, 0, 0), at(c, q) + const V(.045, 0, 0), r: .012);
      band(s, at(a, q) - const V(.055, 0, 0), at(c, q) - const V(.055, 0, 0), r: .012);
    }
  }),
  Fig('circulos-cadera-cuadrupedia', 'Hip Circles (prone)', az: -44, el: 14, m: 'abductors;glutes', poses: [quadruped, quadruped.copy(leg: const Leg(84, 74, 88, rot: 78, ankle: 150), legL: quadLeg)], props: (s, b, t) => floorMat(s, x0: -.80, x1: .85)),
  Fig('circulos-cadera-pie', 'Standing Hip Circles', az: 66, m: 'abductors;glutes', poses: [
    for (final p in const [0.0, 78.0]) Pose(hip: const V(0, .943, 0), arm: const Arm(24, 90, 60, rot: -40, hand: Hand.open), armL: const Arm.to(V(.05, 1.02, .52), pole: V(-.4, -1, .3), thumb: V(0, 1, 0)), leg: Leg(88, p, 88, rot: p, ankle: 108), legL: const Leg.foot(V(0, 0, .09), out: 4)),
  ], props: (s, b, t) => post(s, .05, z: -.55, h: 1.05)),
  Fig('balanceo-pierna', 'Front Leg Raises', az: 28, m: 'hamstrings;quadriceps', poses: [
    for (final e in const [-34.0, 78.0]) Pose(hip: const V(0, .943, 0), arm: const Arm(24, 90, 60, rot: -40, hand: Hand.open), armL: const Arm.to(V(.05, 1.02, .48), pole: V(-.4, -1, .3), thumb: V(0, 1, 0)), leg: Leg(e, 0, 4, ankle: 96), legL: const Leg.foot(V(0, 0, .09), out: 4)),
  ], props: (s, b, t) => post(s, .05, z: -.51, h: 1.05)),
];
