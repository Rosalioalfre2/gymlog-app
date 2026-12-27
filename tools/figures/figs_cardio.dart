// Cardio, saltos, trineo y levantamientos de fuerza (strongman).
import 'dart:math' as math;
import 'sdf.dart';
import 'body.dart';
import 'props.dart';
import 'fig.dart';
import 'figs_piernas.dart';

const _rh = [38.0, 18.0, -6.0, -24.0, -8.0, 26.0, 52.0, 52.0], _rk = [12.0, 36.0, 26.0, 18.0, 72.0, 116.0, 96.0, 42.0], _ra = [96.0, 84.0, 88.0, 128.0, 130.0, 112.0, 98.0, 94.0];
const _kh = [4.0, -4.0, -10.0, 8.0, 48.0, 88.0, 98.0, 52.0], _kk = [4.0, 6.0, 12.0, 46.0, 96.0, 108.0, 96.0, 44.0], _ka = [96.0, 92.0, 120.0, 128.0, 112.0, 100.0, 94.0, 96.0];
const _wh = [26.0, 16.0, 4.0, -8.0, -14.0, 4.0, 24.0, 30.0], _wk = [4.0, 16.0, 8.0, 6.0, 34.0, 62.0, 44.0, 10.0], _wa = [96.0, 96.0, 88.0, 84.0, 112.0, 104.0, 94.0, 92.0];
double _cos(double t) => math.cos(2 * math.pi * t);
double _sin(double t) => math.sin(2 * math.pi * t);

/// Paso de carrera o caminata. [arm]: brazos propios en vez del balanceo; [off]: grados que se suman a la cadera
/// cuando el tronco va muy inclinado.
Pose gait(double t, {bool run = true, bool high = false, double lean = 8, double amp = 1, double x = 0, double y = 0, double off = 0, Arm? arm, Arm? armL, double knees = 1, double bend = 0}) {
  final h = high ? _kh : (run ? _rh : _wh), k = high ? _kk : (run ? _rk : _wk), a = high ? _ka : (run ? _ra : _wa);
  Leg leg(double p) => Leg(off + cyc(h, p) * amp * (cyc(h, p) > 0 ? knees : 1), 4, cyc(k, p) * (amp * .4 + .6), ankle: cyc(a, p));
  final sw = (run ? 40 : 22) * amp;
  Arm sA(double s) => Arm(-sw * s + (run ? 4 : 6), run ? 8 : 14, (run ? 92 : 22) - (run ? 12 : 10) * s, rot: run ? -12 : 0, hand: run ? Hand.fist : Hand.open);
  final fly = run ? .045 * amp * math.pow(math.max(0, _cos(2 * (t - .44))), 2) : 0.0;
  return grounded(Pose(hip: V(x, 1, 0), lean: lean, bend: bend, nod: -lean * .4, twist: 5 * _cos(t), arm: arm ?? sA(_cos(t)), armL: armL ?? arm ?? sA(-_cos(t)), leg: leg(t), legL: leg(t + .5)), y + fly);
}

void _treadmill(Scene s) => s.prop(() {
      s.box(world.at(const V(.05, .10, 0)), .78, .035, .27, .020, m: Mats.pad);
      s.box(world.at(const V(-.02, .137, 0)), .68, .008, .20, .004, m: Mats.grip);
      s.box(world.at(const V(.70, .13, 0)), .16, .065, .28, .030, m: Mats.frame);
      for (final k in const [-1.0, 1.0]) {
        s.cone(V(.72, .12, .27 * k), V(.86, 1.18, .27 * k), .024, .024, m: Mats.frame);
        s.cone(V(.85, 1.10, .27 * k), V(.46, 1.02, .27 * k), .019, .019, m: Mats.frame);
      }
      s.box(tiltF(const V(.86, 1.22, 0), 58), .15, .022, .30, .018, m: Mats.frame);
      s.box(tiltF(const V(.848, 1.228, 0), 58), .10, .022, .20, .010, m: Mats.soft);
    });

/// Pierna que sigue un pedal.
Leg _pedal(V c, double r, double ph, double z, {double tip = 0}) => Leg.foot(V(c.x + r * _sin(ph) - .06, c.y + r * _cos(ph) + .02, z), tip: tip == 0 ? .01 : tip, out: 0, pole: const V(1, .6, 0));
void _crank(Scene s, V c, double r, double t, {double z = .10}) => s.prop(() {
      s.cyl(c - const V(0, 0, .02), c + const V(0, 0, .02), .10, m: Mats.steel);
      s.cone(c - V(0, 0, z), c + V(0, 0, z), .018, .018, m: Mats.steel);
      for (final (k, ph) in [(1.0, t), (-1.0, t + .5)]) {
        final e = c + V(r * _sin(ph), r * _cos(ph), 0);
        s.cone(c + V(0, 0, z * k), e + V(0, 0, z * k), .015, .013, m: Mats.steel);
        s.box(world.at(e + V(0, 0, (z + .055) * k)), .055, .014, .045, .008, m: Mats.grip);
      }
    });

Pose _bike(double t, {V hip = const V(-.24, 1.03, 0), double lean = 40, V hand = const V(.44, 1.02, .20), V c = const V(-.02, .29, 0), double r = .165}) =>
    Pose(hip: hip, lean: lean, bend: 12, nod: -lean * .7, arm: Arm.to(hand, pole: const V(-.2, -1, .5), thumb: const V(.5, 0, -1)), leg: _pedal(c, r, t, .15), legL: _pedal(c, r, t + .5, .15));

void _swimmer(Scene s, double y) => water(s, y, x0: -1.25, x1: 1.30, hz: .46);

/// Recorrido de la mano respecto al hombro: al frente, tracción bajo el cuerpo y recobro fuera del agua.
Arm _stroke(double p, {double wide = .04, double fly = 0}) => Arm.to(
      V(cyc(const [.04, .26, .40, .30, .02, -.22, -.26, -.12], p), cyc(const [.52, .38, .06, -.30, -.44, -.18, .14, .40], p), wide + fly * math.max(0, _cos(p - .72))),
      chest: true, pole: const V(-.75, .15, .8), hand: Hand.open, thumb: const V(.2, 0, -1),
    );
Pose _swim(double t, {required Arm arm, required Arm armL, double kick = 9, double lean = 87, double roll = 0, double y = .40}) =>
    Pose(hip: V(0, y, 0), lean: lean, spin: roll, turn: lean > 0 ? roll * 1.6 : 0, nod: lean > 0 ? -16 : 0, arm: arm, armL: armL, leg: Leg(kick * _sin(t * 2), 4, 8 + 7 * _cos(t * 2), ankle: 158), legL: Leg(-kick * _sin(t * 2), 4, 8 - 7 * _cos(t * 2), ankle: 158));

final cardio = <Fig>[
  Fig('caminar', '', az: 30, m: 'quadriceps,calves;glutes,hamstrings', cycle: (t) => gait(t, run: false, lean: 2)),
  Fig('correr', 'Side Hop-Sprint', az: 28, m: 'quadriceps,hamstrings;calves,glutes', cycle: (t) => gait(t)),
  Fig('rodillas-arriba', 'Fast Skipping|Moving Claw Series|Single-Cone Sprint Drill|Carioca Quick Step', az: 30, m: 'quadriceps,hamstrings;calves,glutes', key: .67, cycle: (t) => gait(t, high: true, lean: 2)),
  Fig('senderismo', 'Trail Running/Walking', az: 30, m: 'quadriceps,calves;glutes,hamstrings', cycle: (t) {
    final p = gait(t, run: false, lean: 16, amp: 1.25, knees: 1.3);
    return p.copy(arm: Arm(18 - 22 * _cos(t), 10, 74, world: true, thumb: up), armL: Arm(18 + 22 * _cos(t), 10, 74, world: true, thumb: up));
  }, props: (s, b, t) {
    // mochila y bastones
    final c = b.chest;
    s.prop(() {
      s.box(F(c.p(-.205, .12, 0), c.x, c.y, c.z), .085, .21, .135, .06, m: Mats.soft);
      s.box(F(c.p(-.285, .05, 0), c.x, c.y, c.z), .04, .10, .10, .035, m: Mats.soft);
    });
    for (final k in const [1, -1]) {
      final g = b.grip[k]!.c;
      final foot = V(g.x - .22 + .10 * _cos(t) * -k, 0.0, g.z + .03 * k);
      rod(s, g + (g - foot).unit * .07, foot, .010, m: Mats.steel);
    }
  }),
  Fig('cinta-correr', 'Running, Treadmill|Jogging, Treadmill', az: 34, m: 'quadriceps,hamstrings;calves,glutes', cycle: (t) => gait(t, y: .146, amp: .85), props: (s, b, t) => _treadmill(s)),
  Fig('cinta-caminar', 'Walking, Treadmill', az: 34, m: 'quadriceps,calves;glutes,hamstrings', cycle: (t) => gait(t, run: false, y: .146, lean: 3), props: (s, b, t) => _treadmill(s)),
  Fig('correr-agua', 'Aqua Jogging', az: 28, el: 14, m: 'quadriceps;hamstrings,calves', cycle: (t) => gait(t, lean: 4, amp: .9, y: .10), props: (s, b, t) => water(s, 1.36, x0: -.72, x1: .78, hz: .42)),
  Fig('bicicleta', 'Bicycling', az: 24, m: 'quadriceps;hamstrings,calves,glutes', cycle: _bike, props: (s, b, t) {
    const c = V(-.02, .29, 0), seatTop = V(-.25, .92, 0), head = V(.36, .82, 0), rear = V(-.50, .335, 0), front = V(.56, .335, 0);
    for (final w in const [rear, front]) {
      s.prop(() => s.torus(w, const V(0, 0, 1), .315, .020, m: Mats.grip));
      s.prop(() {
        s.torus(w, const V(0, 0, 1), .290, .010, m: Mats.steel);
        for (var i = 0; i < 5; i++) {
          final a = (i / 10 + t * .5) * 2 * math.pi;
          s.cone(w - V(math.sin(a) * .28, math.cos(a) * .28, 0), w + V(math.sin(a) * .28, math.cos(a) * .28, 0), .003, .003, m: Mats.steel);
        }
        s.cyl(w - const V(0, 0, .04), w + const V(0, 0, .04), .022, m: Mats.steel);
      });
    }
    s.prop(() {
      for (final (p, q) in const [(c, seatTop), (V(-.22, .84, 0), head), (c, V(.38, .74, 0)), (rear, c), (rear, V(-.21, .80, 0)), (front, V(.34, .92, 0))]) {
        s.cone(p, q, .017, .017, m: Mats.soft);
      }
      s.cone(const V(.34, .92, 0), const V(.42, .98, 0), .014, .014, m: Mats.steel);
      s.cone(const V(.42, .98, -.22), const V(.42, .98, .22), .013, .013, m: Mats.steel);
      s.box(world.at(const V(-.25, .925, 0)), .13, .022, .055, .020, m: Mats.grip);
    });
    _crank(s, c, .165, t);
  }),
  Fig('bici-estatica', 'Bicycling, Stationary|Fan Bike', az: 30, m: 'quadriceps;hamstrings,calves,glutes', cycle: (t) => _bike(t, lean: 26, hand: const V(.40, 1.20, .18), hip: const V(-.24, 1.03, 0)), props: (s, b, t) {
    const c = V(-.02, .29, 0);
    s.prop(() => s.cyl(const V(.42, .36, -.045), const V(.42, .36, .045), .26, rd: .02, m: Mats.iron));
    s.prop(() {
      s.cyl(const V(.42, .36, -.052), const V(.42, .36, .052), .10, m: Mats.steel);
      s.box(world.at(const V(0, .03, 0)), .66, .03, .035, .015, m: Mats.frame);
      for (final x in const [-.55, .60]) {
        s.box(world.at(V(x, .03, 0)), .035, .03, .24, .015, m: Mats.frame);
      }
      s.cone(const V(-.16, .04, 0), const V(-.26, .90, 0), .028, .024, m: Mats.frame);
      s.cone(const V(-.20, .30, 0), const V(.42, .36, 0), .026, .026, m: Mats.frame);
      s.cone(const V(.42, .36, 0), const V(.34, 1.14, 0), .026, .022, m: Mats.frame);
      s.cone(const V(.34, 1.14, 0), const V(.38, 1.17, 0), .018, .018, m: Mats.frame);
      s.cone(const V(.38, 1.17, -.21), const V(.38, 1.17, .21), .015, .015, m: Mats.grip);
      s.box(tiltF(const V(.42, 1.28, 0), 60), .07, .014, .10, .010, m: Mats.soft);
      s.box(world.at(const V(-.26, .915, 0)), .13, .028, .085, .024, m: Mats.pad);
    });
    _crank(s, c, .165, t);
  }),
  Fig('bici-reclinada', 'Recumbent Bike', az: 30, m: 'quadriceps;hamstrings,calves,glutes', cycle: (t) => Pose(
      hip: const V(-.34, .56, 0), lean: -24, nod: 12, arm: const Arm.to(V(-.24, .46, .27), pole: V(-1, 0, .4), thumb: V(1, .2, 0)), //
      leg: Leg.foot(V(.37 + .15 * _sin(t), .47 + .15 * _cos(t) + .04, .13), tip: 52, out: 0, pole: const V(.2, 1, 0)), legL: Leg.foot(V(.37 - .15 * _sin(t), .47 - .15 * _cos(t) + .04, .13), tip: 52, out: 0, pole: const V(.2, 1, 0))), props: (s, b, t) {
    seat(s, x: -.34, y: .455, back: 24, h: .60);
    s.prop(() {
      s.box(world.at(const V(.05, .035, 0)), .62, .035, .05, .02, m: Mats.frame);
      s.box(world.at(const V(.62, .035, 0)), .035, .035, .24, .015, m: Mats.frame);
      s.box(world.at(const V(.52, .34, 0)), .19, .27, .065, .055, m: Mats.iron);
      s.cone(const V(.54, .58, 0), const V(.46, 1.02, 0), .024, .024, m: Mats.frame);
      s.box(tiltF(const V(.45, 1.06, 0), 66), .10, .016, .14, .012, m: Mats.soft);
    });
    _crank(s, const V(.45, .44, 0), .15, t, z: .08);
  }),
  Fig('eliptica', 'Elliptical Trainer', az: 30, m: 'quadriceps,glutes;hamstrings,shoulders', cycle: (t) {
    V foot(double p) => V(.22 * _sin(p), .30 + .09 * _cos(p), .13);
    Arm h(double p) => Arm.to(V(.42 + .15 * _sin(p), 1.22, .24), pole: const V(-.4, -1, .5), thumb: up);
    return Pose(hip: V(-.08, 1.16 + .012 * _cos(2 * t), 0), lean: 5, nod: -2, arm: h(t + .5), armL: h(t), leg: Leg.foot(foot(t), heel: 8 + 10 * _sin(t + .55), out: 0), legL: Leg.foot(foot(t + .5), heel: 8 + 10 * _sin(t + .05), out: 0));
  }, props: (s, b, t) {
    for (final (k, p) in [(1.0, t), (-1.0, t + .5)]) {
      final f = V(.22 * _sin(p), .285 + .09 * _cos(p), .13 * k);
      s.prop(() {
        s.box(world.at(f + const V(.06, -.012, 0)), .17, .020, .065, .014, m: Mats.grip);
        s.cone(f + const V(-.08, -.03, 0), V(-.62 + .08 * _sin(p), .30 + .08 * _cos(p), .13 * k), .018, .018, m: Mats.frame);
        s.cone(f + const V(.20, -.03, 0), V(.52 - .05 * _sin(p + .5), .42, .20 * k), .018, .018, m: Mats.frame);
      });
      final h = b.grip[k > 0 ? 1 : -1]!.c;
      s.prop(() {
        s.cone(V(.52 - .05 * _sin(p + .5), .42, .20 * k), V(.56, .92, .22 * k), .018, .018, m: Mats.frame);
        s.cone(V(.56, .92, .22 * k), h - const V(0, .06, 0), .018, .016, m: Mats.frame);
        s.cone(h - const V(0, .07, 0), h + const V(-.02, .09, 0), .017, .017, m: Mats.grip);
      });
    }
    s.prop(() {
      s.box(world.at(const V(.0, .03, 0)), .74, .03, .045, .015, m: Mats.frame);
      for (final x in const [-.66, .70]) {
        s.box(world.at(V(x, .03, 0)), .035, .03, .27, .015, m: Mats.frame);
      }
      s.cone(const V(.62, .04, 0), const V(.58, 1.34, 0), .032, .026, m: Mats.frame);
      s.box(tiltF(const V(.56, 1.40, 0), 62), .10, .016, .13, .012, m: Mats.soft);
      s.cyl(const V(-.62, .30, -.06), const V(-.62, .30, .06), .19, rd: .02, m: Mats.iron);
    });
  }),
  Fig('escaladora', 'Stairmaster|Step Mill', az: 34, m: 'quadriceps,glutes;hamstrings,calves', cycle: (t) {
    // escalones que bajan mientras la persona sube
    Leg leg(double p) => Leg(cyc(const [68, 50, 28, 8, -4, 18, 56, 74], p), 4, cyc(const [84, 66, 40, 14, 12, 66, 98, 98], p), ankle: 96);
    return Pose(hip: const V(-.06, 1.42, 0), lean: 12, nod: -8, arm: const Arm.to(V(.44, 1.62, .27), pole: V(-.4, -1, .5), thumb: V(1, .4, 0)), leg: leg(t), legL: leg(t + .5));
  }, props: (s, b, t) {
    for (var i = 0; i < 4; i++) {
      final q = i - (t * 2) % 1;
      box(s, V(-.24 + .25 * q, .32 + .21 * q, 0), .145, .10, .25, r: .012, m: i.isEven ? Mats.pad : Mats.pad);
    }
    s.prop(() {
      for (final k in const [-1.0, 1.0]) {
        s.box(tiltF(V(.12, .40, .285 * k), 40), .62, .045, .022, .02, m: Mats.frame);
        s.cone(V(-.30, .60, .30 * k), V(-.18, 1.36, .28 * k), .018, .018, m: Mats.frame);
        s.cone(V(-.18, 1.36, .28 * k), V(.56, 1.70, .28 * k), .018, .018, m: Mats.frame);
      }
      s.box(world.at(const V(.18, .06, 0)), .62, .06, .30, .03, m: Mats.frame);
      s.box(world.at(const V(.66, .86, 0)), .06, .84, .16, .03, m: Mats.frame);
      s.box(tiltF(const V(.60, 1.78, 0), 60), .13, .018, .20, .012, m: Mats.soft);
    });
  }),
  Fig('remo-ergometro', 'Rowing, Stationary', az: 26, m: 'quadriceps,lats;middle back,biceps,hamstrings', poses: [
    const Pose(hip: V(.10, .42, 0), lean: 24, bend: 6, nod: -12, arm: Arm.to(V(.78, .80, .12), pole: V(-.2, -1, .3), thumb: pro), leg: Leg.foot(V(.62, .20, .10), tip: 40, out: 4, pole: V(0, 1, .2))),
    const Pose(hip: V(-.30, .42, 0), lean: 10, nod: -4, arm: Arm.to(V(.38, .78, .12), pole: V(-.2, -1, .3), thumb: pro), leg: Leg.foot(V(.62, .20, .10), tip: 40, out: 4, pole: V(0, 1, .2))),
    const Pose(hip: V(-.38, .42, 0), lean: -20, nod: 6, arm: Arm.to(V(-.27, .72, .13), pole: V(-1, -.4, .5), thumb: pro), leg: Leg.foot(V(.62, .20, .10), tip: 40, out: 4, pole: V(0, 1, .2))),
  ], props: (s, b, t) {
    handleBar(s, b, half: .22);
    cable(s, const V(.92, .55, 0), b.mid);
    s.prop(() {
      s.box(world.at(const V(.05, .27, 0)), .78, .022, .035, .010, m: Mats.steel);
      s.box(world.at(const V(-.70, .13, 0)), .024, .13, .16, .010, m: Mats.frame);
      s.box(world.at(const V(.92, .06, 0)), .20, .03, .22, .014, m: Mats.frame);
      s.cyl(const V(1.0, .36, -.055), const V(1.0, .36, .055), .25, rd: .02, m: Mats.iron);
      s.cyl(const V(1.0, .36, -.062), const V(1.0, .36, .062), .12, m: Mats.steel);
      s.cone(const V(.90, .50, 0), const V(.80, .98, 0), .020, .018, m: Mats.frame);
      s.box(tiltF(const V(.78, 1.02, 0), 74), .07, .012, .08, .008, m: Mats.soft);
    });
    s.prop(() => s.box(world.at(V(b.pelvis.o.x, .312, 0)), .14, .024, .14, .020));
    for (final k in const [-1.0, 1.0]) {
      box(s, V(.70, .24, .10 * k), .15, .014, .055, deg: 40, m: Mats.grip);
    }
  }),
  Fig('remo-agua', 'Rowing, On Water', az: 30, el: 16, m: 'lats,middle back;biceps,quadriceps', poses: [
    const Pose(hip: V(.02, .34, 0), lean: 28, bend: 6, nod: -12, arm: Arm.to(V(.66, .74, .22), pole: V(-.2, -1, .5), thumb: pro), leg: Leg.foot(V(.56, .20, .10), tip: 40, out: 4, pole: V(0, 1, .2))),
    const Pose(hip: V(-.36, .34, 0), lean: -18, nod: 6, arm: Arm.to(V(-.20, .66, .24), pole: V(-1, -.4, .8), thumb: pro), leg: Leg.foot(V(.56, .20, .10), tip: 40, out: 4, pole: V(0, 1, .2))),
  ], props: (s, b, t) {
    water(s, .15, x0: -1.10, x1: 1.20, hz: .62);
    s.prop(() {
      s.ell(world.at(const V(.05, .15, 0)), 1.10, .11, .20, m: Mats.wood);
      s.ell(world.at(const V(.05, .20, 0)), .95, .08, .14, m: Mats.pad);
    });
    for (final k in const [1, -1]) {
      final g = b.grip[k]!.c, l = V(.02, .36, .36 * k);
      final d = (l - g).unit;
      final tip = l + d * .62;
      rod(s, g - d * .02, tip, .013, m: Mats.steel);
      s.prop(() => s.box(F(tip + d * .10, d, up.perp(d), d.cross(up.perp(d))), .11, .05, .010, .008, m: Mats.soft));
    }
  }),
  Fig('cuerda', 'Rope Jumping', az: 42, key: .25, m: 'calves,quadriceps;shoulders,forearms', cycle: (t) {
    final j = math.max(0.0, _sin(t)) * .13;
    return Pose(hip: V(0, .925 + j, 0), lean: 3, arm: Arm(20, 70, 74, rot: 34, sup: 40), leg: j > .02 ? const Leg(8, 4, 16, ankle: 140) : const Leg.foot(V(0, 0, .09), heel: 14, out: 4)).copy(leg: j > .02 ? Leg(8, 4, 16, ankle: 130 + 60 * j) : Leg.foot(const V(0, 0, .09), heel: 14, out: 4));
  }, props: (s, b, t) {
    // la cuerda gira alrededor del eje de las manos: abajo cuando el cuerpo está en el aire
    final a = (t - .25) * 2 * math.pi;
    final r = b.grip[1]!.c, l = b.grip[-1]!.c, m = V.lerp(r, l, .5);
    final rad = m.y - .02;
    V? prev;
    s.prop(() {
      for (var i = 0; i <= 16; i++) {
        final q = i / 16, w = math.sin(q * math.pi), z = mix(l.z, r.z, q) * (1 + .22 * w);
        final k = math.pow(w, .62) * rad;
        final p = V(m.x - math.sin(a) * k * .85, m.y - math.cos(a) * k, z);
        if (prev != null) s.cone(prev!, p, .0075, .0075, k: .004, m: Mats.soft);
        prev = p;
      }
    });
    for (final k in const [1, -1]) {
      final g = b.grip[k]!;
      rod(s, g.c - g.axis * .07, g.c + g.axis * .06, .014, m: Mats.grip);
    }
  }),
  // ---- natación ----
  Fig('natacion', 'Swimming, Freestyle', az: 40, el: 28, margin: .04, m: 'lats,shoulders;triceps,glutes', cycle: (t) => _swim(t, arm: _stroke(t), armL: _stroke(t + .5), roll: -24 * _cos(t - .72)), props: (s, b, t) => _swimmer(s, .42)),
  Fig('nado-espalda', 'Swimming, Backstroke', az: 40, el: 28, margin: .04, m: 'lats,shoulders;glutes', cycle: (t) {
    Arm a(double p) => Arm(180 + 360 * p, 8, 8 + 40 * math.max(0, _sin(p)), hand: Hand.open);
    return _swim(t, lean: -86, arm: a(t), armL: a(t + .5), roll: 14 * _sin(t));
  }, props: (s, b, t) => _swimmer(s, .42)),
  Fig('nado-pecho', 'Swimming, Breaststroke', az: 44, el: 30, margin: .04, m: 'chest,shoulders;lats,adductors', cycle: (t) {
    final q = (1 - _cos(t)) / 2; // 0 brazos al frente, 1 brazada recogida
    return Pose(hip: V(0, .38 + .02 * q, 0), lean: 87 - 16 * q, nod: -18 - 16 * q, arm: Arm(174 - 78 * q, 8 + 52 * q, 6 + 96 * q, rot: -50 * q, hand: Hand.open), leg: Leg(4 + 48 * q, 12 + 58 * q, 6 + 112 * q, rot: 30 * q, ankle: 150 - 50 * q));
  }, props: (s, b, t) => _swimmer(s, .42)),
  Fig('nado-mariposa', 'Swimming, Butterfly', az: 44, el: 30, margin: .04, m: 'lats,shoulders;chest,abdominals', cycle: (t) => Pose(
      hip: V(0, .39 + .03 * _cos(t - .1), 0), lean: 86 - 9 * _cos(t - .6), nod: -18, arm: _stroke(t, wide: .06, fly: .34), leg: Leg(9 * _cos(t - .1), 2, 14 - 11 * _cos(t - .2), ankle: 158)), props: (s, b, t) => _swimmer(s, .42)),
  Fig('nado-tabla', 'Kickboard Swimming', az: 40, el: 28, margin: .04, m: 'quadriceps,glutes;hamstrings,calves', cycle: (t) => _swim(t, arm: const Arm.to(V(.98, .45, .12), pole: V(0, -1, .4), thumb: pro), armL: const Arm.to(V(.98, .45, .12), pole: V(0, -1, .4), thumb: pro), kick: 15), props: (s, b, t) {
    _swimmer(s, .42);
    box(s, const V(1.08, .425, 0), .20, .025, .15, r: .024, m: Mats.soft);
  }),
  // ---- saltos ----
  Fig('salto-cajon', 'Front Box Jump|Box Jump (Multiple Response)|Quick Leap|Box Skip', az: 30, key: .55, m: 'quadriceps,hamstrings;glutes,calves', poses: [
    const Pose(hip: V(-.62, .62, 0), lean: 38, nod: -18, arm: Arm(36, 170, 16, hand: Hand.open), leg: Leg.foot(V(-.42, 0, .13), out: 8)),
    const Pose(hip: V(-.10, 1.18, 0), lean: 18, nod: -8, arm: Arm(112, 14, 20, hand: Hand.open), leg: Leg(82, 8, 88, ankle: 104)),
    const Pose(hip: V(.10, 1.02, 0), lean: 34, nod: -16, arm: Arm(70, 14, 24, hand: Hand.open), leg: Leg.foot(V(.26, .48, .13), out: 8)),
  ], props: (s, b, t) => box(s, const V(.38, .24, 0), .25, .24, .28, r: .02, m: Mats.wood)),
  Fig('salto-profundidad', 'Depth Jump Leap|Linear Depth Jump', az: 28, m: 'quadriceps,hamstrings;glutes,calves', poses: [
    const Pose(hip: V(-.70, 1.20, 0), lean: 6, arm: Arm(18, 160, 14, hand: Hand.open), leg: Leg.foot(V(-.64, .36, .11), out: 6)),
    const Pose(hip: V(-.16, .64, 0), lean: 36, nod: -18, arm: Arm(36, 170, 16, hand: Hand.open), leg: Leg.foot(V(0, 0, .13), out: 8)),
    const Pose(hip: V(.36, 1.22, 0), lean: 18, nod: -8, arm: Arm(112, 14, 20, hand: Hand.open), leg: Leg(82, 8, 88, ankle: 104)),
    const Pose(hip: V(.54, 1.04, 0), lean: 32, nod: -14, arm: Arm(70, 14, 24, hand: Hand.open), leg: Leg.foot(V(.68, .48, .13), out: 8)),
  ], props: (s, b, t) {
    box(s, const V(-.68, .18, 0), .20, .18, .26, r: .02, m: Mats.wood);
    box(s, const V(.78, .24, 0), .22, .24, .26, r: .02, m: Mats.wood);
  }),
  Fig('salto-cajon-sentado', 'Dumbbell Seated Box Jump', az: 30, key: .5, m: 'quadriceps;glutes,calves', poses: [
    const Pose(hip: V(-.62, .55, 0), lean: 28, nod: -12, arm: goblet, leg: Leg.foot(V(-.30, 0, .14), out: 8)),
    const Pose(hip: V(-.02, 1.16, 0), lean: 18, nod: -8, arm: goblet, leg: Leg(80, 8, 88, ankle: 104)),
    const Pose(hip: V(.24, 1.02, 0), lean: 32, nod: -14, arm: goblet, leg: Leg.foot(V(.40, .48, .13), out: 8)),
  ], props: (s, b, t) {
    dumbbell(s, b.mid, up, r: .055);
    bench(s, x0: -.86, x1: -.46, hz: .22);
    box(s, const V(.50, .24, 0), .23, .24, .28, r: .02, m: Mats.wood);
  }),
  Fig('salto-lateral-cajon', 'Lateral Box Jump|Side to Side Box Shuffle', az: 76, el: 12, key: .5, m: 'adductors,abductors;quadriceps,glutes', poses: [
    const Pose(hip: V(-.12, .66, .42), lean: 34, nod: -14, arm: Arm(36, 160, 20, hand: Hand.open), leg: Leg.foot(V(0, 0, .54), out: 6), legL: Leg.foot(V(0, 0, -.30), out: 6)),
    const Pose(hip: V(-.02, 1.10, .06), lean: 16, nod: -6, arm: Arm(100, 40, 20, hand: Hand.open), leg: Leg(70, 14, 86, ankle: 106)),
    const Pose(hip: V(-.13, .98, -.22), lean: 32, nod: -14, arm: Arm(70, 30, 24, hand: Hand.open), leg: Leg.foot(V(0, .40, -.10), out: 6), legL: Leg.foot(V(0, .40, .34), out: 6)),
  ], props: (s, b, t) => box(s, const V(.04, .20, -.22), .24, .20, .28, r: .02, m: Mats.wood)),
  Fig('salto-lateral', 'Lateral Bound|Lateral Cone Hops|Side Standing Long Jump|Single-Leg Lateral Hop', az: 78, key: .5, m: 'adductors,abductors;quadriceps,glutes', poses: [
    const Pose(hip: V(-.12, .70, .46), lean: 30, nod: -12, arm: Arm(36, 160, 20, hand: Hand.open), leg: Leg.foot(V(0, 0, .56), out: 6), legL: Leg.foot(V(0, 0, -.34), out: 6)),
    const Pose(hip: V(0, 1.06, 0), lean: 10, nod: -4, arm: Arm(100, 60, 20, hand: Hand.open), leg: Leg(56, 14, 84, ankle: 112)),
    const Pose(hip: V(-.12, .70, -.46), lean: 30, nod: -12, arm: Arm(70, 40, 30, hand: Hand.open), leg: Leg.foot(V(0, 0, -.34), out: 6), legL: Leg.foot(V(0, 0, .56), out: 6)),
  ], props: (s, b, t) => trafficCone(s, const V(.02, 0, 0))),
  Fig('patinador', 'Skating|Alternate Leg Diagonal Bound', az: 70, key: 0, m: 'quadriceps,abductors;glutes,adductors', poses: [
    const Pose(hip: V(-.06, .68, .34), lean: 42, twist: -20, nod: -20, arm: Arm(50, 0, 40, hand: Hand.open), armL: Arm(40, 170, 30, hand: Hand.open), leg: Leg.foot(V(0, 0, .42), out: 10), legL: Leg(18, 150, 60, ankle: 120)),
    const Pose(hip: V(0, .86, 0), lean: 26, nod: -12, arm: Arm(30, 90, 30, hand: Hand.open), leg: Leg(20, 60, 50, ankle: 120)),
    const Pose(hip: V(-.06, .68, -.34), lean: 42, twist: 20, nod: -20, arm: Arm(40, 170, 30, hand: Hand.open), armL: Arm(50, 0, 40, hand: Hand.open), leg: Leg(18, 150, 60, ankle: 120), legL: Leg.foot(V(0, 0, .42), out: 10)),
  ]),
  Fig('salto-vallas', 'Hurdle Hops|Front Cone Hops (or hurdle hops)', az: 28, key: .5, m: 'quadriceps,hamstrings;glutes,calves', poses: [
    const Pose(hip: V(-.62, .66, 0), lean: 34, nod: -16, arm: Arm(36, 170, 16, hand: Hand.open), leg: Leg.foot(V(-.44, 0, .12), out: 6)),
    const Pose(hip: V(-.04, 1.12, 0), lean: 16, nod: -6, arm: Arm(100, 14, 24, hand: Hand.open), leg: Leg(94, 8, 104, ankle: 104)),
    const Pose(hip: V(.40, .70, 0), lean: 30, nod: -14, arm: Arm(60, 14, 24, hand: Hand.open), leg: Leg.foot(V(.56, 0, .12), out: 6)),
  ], props: (s, b, t) => hurdle(s, .06, h: .40)),
  Fig('salto-una-pierna', 'Single-Leg Hop Progression', az: 28, key: .5, m: 'quadriceps;glutes,calves,hamstrings', poses: [
    const Pose(hip: V(-.50, .78, 0), lean: 22, nod: -10, arm: Arm(30, 170, 30, hand: Hand.open), leg: Leg.foot(V(-.36, 0, .06), out: 4), legL: Leg(40, 0, 90)),
    const Pose(hip: V(0, 1.08, 0), lean: 8, arm: Arm(90, 14, 40, hand: Hand.open), leg: Leg(20, 0, 40, ankle: 120), legL: Leg(84, 0, 92)),
    const Pose(hip: V(.36, .80, 0), lean: 20, nod: -8, arm: Arm(50, 14, 40, hand: Hand.open), leg: Leg.foot(V(.50, 0, .06), out: 4), legL: Leg(50, 0, 90)),
  ], props: (s, b, t) => trafficCone(s, const V(.06, 0, 0))),
  Fig('salto-largo', 'Standing Long Jump', az: 26, key: .5, m: 'quadriceps;glutes,hamstrings,calves', poses: [
    const Pose(hip: V(-.74, .62, 0), lean: 40, nod: -18, arm: Arm(44, 170, 10, hand: Hand.open), leg: Leg.foot(V(-.56, 0, .12), out: 6)),
    const Pose(hip: V(-.04, 1.04, 0), lean: 26, nod: -10, arm: Arm(128, 8, 10, hand: Hand.open), leg: Leg(24, 4, 50, ankle: 130)),
    const Pose(hip: V(.50, .72, 0), lean: 36, nod: -16, arm: Arm(76, 8, 12, hand: Hand.open), leg: Leg.foot(V(.74, 0, .12), out: 6)),
  ]),
  Fig('salto-rodillas-pecho', 'Knee Tuck Jump', az: 32, m: 'hamstrings,quadriceps;abdominals,calves', poses: [
    sqLow.copy(hip: const V(-.20, .62, 0), lean: 34, arm: const Arm(30, 170, 16, hand: Hand.open), leg: const Leg.foot(V(0, 0, .13), out: 8)),
    const Pose(hip: V(0, 1.10, 0), lean: 12, bend: 14, nod: -4, arm: Arm(60, 14, 60, hand: Hand.open), leg: Leg(118, 4, 112, ankle: 110)),
  ]),
  Fig('salto-talones', 'Double Leg Butt Kick|Single Leg Butt Kick', az: 28, m: 'quadriceps,hamstrings;calves,glutes', poses: [
    sqLow.copy(hip: const V(-.18, .66, 0), lean: 30, arm: const Arm(30, 170, 16, hand: Hand.open), leg: const Leg.foot(V(0, 0, .13), out: 8)),
    const Pose(hip: V(0, 1.12, 0), lean: 2, arm: Arm(60, 30, 60, hand: Hand.open), leg: Leg(-4, 4, 132, ankle: 140)),
  ]),
  Fig('salto-tijera', 'Scissors Jump|Split Jump', az: 28, m: 'quadriceps;glutes,hamstrings,calves', poses: [
    const Pose(hip: V(-.03, .56, 0), lean: 4, arm: Arm(30, 170, 60), armL: Arm(40, 0, 80), leg: Leg.foot(V(.38, 0, .10), out: 2), legL: Leg.foot(V(-.56, 0, .10), heel: 52, out: 0, pole: V(.6, -1, 0))),
    const Pose(hip: V(0, 1.06, 0), arm: Arm(20, 20, 80), leg: Leg(8, 0, 20, ankle: 140)),
    const Pose(hip: V(-.03, .56, 0), lean: 4, arm: Arm(40, 0, 80), armL: Arm(30, 170, 60), leg: Leg.foot(V(-.56, 0, .10), heel: 52, out: 0, pole: V(.6, -1, 0)), legL: Leg.foot(V(.38, 0, .10), out: 2)),
  ]),
  Fig('salto-estrella', 'Star Jump', az: 78, m: 'quadriceps;glutes,shoulders', poses: [
    sqLow.copy(hip: const V(-.20, .58, 0), lean: 36, arm: const Arm(30, 20, 30, hand: Hand.open), leg: const Leg.foot(V(0, 0, .13), out: 10)),
    const Pose(hip: V(0, 1.14, 0), arm: Arm(138, 90, 4, hand: Hand.open), leg: Leg(38, 88, 4, ankle: 140)),
  ]),
  Fig('jumping-jacks', 'Jumping Jacks', az: 78, m: 'quadriceps;calves,shoulders', poses: [
    const Pose(hip: V(0, .94, 0), arm: Arm(10, 90, 8, hand: Hand.open), leg: Leg.foot(V(0, 0, .08), out: 6)),
    const Pose(hip: V(0, .92, 0), arm: Arm(164, 90, 10, hand: Hand.open), leg: Leg.foot(V(0, 0, .40), out: 14, heel: 12)),
  ]),
  Fig('salto-rana', 'Frog Hops', az: 32, key: 0, m: 'quadriceps;glutes,calves', poses: [
    const Pose(hip: V(-.42, .34, 0), lean: 40, nod: -22, arm: Arm.to(V(-.04, .06, .05), pole: V(-.2, 0, 1), hand: Hand.open), leg: Leg.foot(V(-.18, 0, .20), out: 30, heel: 20)),
    const Pose(hip: V(.10, .82, 0), lean: 24, nod: -10, arm: Arm(90, 10, 14, hand: Hand.open), leg: Leg(20, 20, 40, ankle: 140)),
    const Pose(hip: V(.36, .34, 0), lean: 40, nod: -22, arm: Arm.to(V(.74, .06, .05), pole: V(-.2, 0, 1), hand: Hand.open), leg: Leg.foot(V(.60, 0, .20), out: 30, heel: 20)),
  ]),
  Fig('impulso-cajon', 'Single Leg Push-off|Single-Leg Stride Jump|Stride Jump Crossover|Bench Sprint', az: 28, m: 'quadriceps;glutes,hamstrings,calves', poses: [
    const Pose(hip: V(-.02, .84, 0), lean: 18, nod: -8, arm: Arm(24, 170, 70), armL: Arm(40, 0, 90), leg: Leg.foot(V(.36, .34, .10), out: 4), legL: Leg.foot(V(-.18, 0, .10), heel: 16, out: 4)),
    const Pose(hip: V(.28, 1.42, 0), lean: 2, arm: Arm(120, 0, 60), armL: Arm(20, 170, 80), leg: Leg(4, 0, 12, ankle: 146), legL: Leg(88, 0, 92, ankle: 110)),
  ], props: (s, b, t) => box(s, const V(.40, .17, 0), .22, .17, .26, r: .02, m: Mats.wood)),
  Fig('salida-sprint', 'Linear 3-Part Start Technique', az: 28, key: 0, m: 'hamstrings,quadriceps;glutes,calves', poses: [
    const Pose(hip: V(-.36, .74, 0), lean: 82, nod: -20, arm: Arm.to(V(.22, .02, .14), pole: V(-1, 0, .4), hand: Hand.flat), armL: Arm(60, 170, 60), leg: Leg.foot(V(-.72, 0, .09), heel: 46, out: 0), legL: Leg.foot(V(-.30, 0, .09), heel: 26, out: 0)),
    const Pose(hip: V(.10, .84, 0), lean: 48, nod: -20, arm: Arm(56, 170, 90), armL: Arm(70, 0, 92), leg: Leg(118, 0, 96, ankle: 96), legL: Leg.foot(V(-.62, 0, .09), heel: 52, out: 0)),
  ]),
  Fig('sprint-pared', 'Linear Acceleration Wall Drill', az: 26, m: 'hamstrings,quadriceps;glutes,calves', poses: [
    for (final (a, b) in const [(0, 1), (1, 0)])
      Pose(hip: const V(0, .80, 0), lean: 36, nod: -14, arm: const Arm.to(V(.80, 1.32, .18), pole: V(0, -1, .4), hand: Hand.flat, fingers: V(0, 1, 0), palm: V(1, 0, 0)), leg: a == 0 ? const Leg(96, 0, 92, ankle: 96) : const Leg(4, 0, 2, ankle: 112), legL: b == 0 ? const Leg(96, 0, 92, ankle: 96) : const Leg(4, 0, 2, ankle: 112)),
  ], props: (s, b, t) => wall(s, .84)),
  Fig('burpee', 'Burpees', az: 28, key: .4, m: 'quadriceps;chest,shoulders,abdominals', poses: [
    const Pose(hip: V(0, .94, 0), arm: Arm(10, 80, 10, hand: Hand.open), leg: Leg.foot(V(0, 0, .12), out: 6)),
    const Pose(hip: V(-.24, .40, 0), lean: 52, nod: -20, arm: Arm.to(V(.36, 0, .18), pole: V(-1, 0, .6), hand: Hand.flat), leg: Leg.foot(V(0, 0, .12), out: 6, heel: 20)),
    const Pose(hip: V(-.13, .44, 0), lean: 71, nod: -14, arm: Arm.to(V(.36, 0, .20), pole: V(-1, 0, .6), hand: Hand.flat), leg: Leg.foot(V(-1.12, 0, .08), heel: 78, out: 0)),
    const Pose(hip: V(-.24, .40, 0), lean: 52, nod: -20, arm: Arm.to(V(.36, 0, .18), pole: V(-1, 0, .6), hand: Hand.flat), leg: Leg.foot(V(0, 0, .12), out: 6, heel: 20)),
    const Pose(hip: V(0, 1.16, 0), arm: Arm(168, 40, 8, hand: Hand.open), leg: Leg(4, 20, 8, ankle: 146)),
  ]),
  Fig('escaladores', 'Mountain Climbers|Spider Crawl', az: 26, m: 'quadriceps,abdominals;shoulders,hamstrings', poses: [
    for (final k in const [0, 1])
      Pose(hip: const V(-.02, .48, 0), lean: 74, nod: -14, arm: const Arm.to(V(.47, 0, .20), pole: V(-1, 0, .6), hand: Hand.flat), leg: k == 0 ? const Leg.foot(V(-.98, 0, .08), heel: 74, out: 0) : const Leg.foot(V(.02, .05, .10), heel: 50, out: 0, pole: V(1, .4, 0)), legL: k == 1 ? const Leg.foot(V(-.98, 0, .08), heel: 74, out: 0) : const Leg.foot(V(.02, .05, .10), heel: 50, out: 0, pole: V(1, .4, 0))),
  ]),
  Fig('salto-plancha-cuclillas', 'Groiners', az: 28, m: 'adductors;quadriceps,abdominals', poses: [
    const Pose(hip: V(-.02, .45, 0), lean: 71, nod: -14, arm: Arm.to(V(.47, 0, .18), pole: V(-1, 0, .6), hand: Hand.flat), leg: Leg.foot(V(-1.01, 0, .08), heel: 78, out: 0)),
    const Pose(hip: V(-.06, .40, 0), lean: 60, nod: -26, arm: Arm.to(V(.47, 0, .14), pole: V(-1, 0, .6), hand: Hand.flat), leg: Leg.foot(V(.34, 0, .34), out: 24, pole: V(.7, .6, .6))),
  ]),
  Fig('gusano', 'Inchworm', az: 26, key: .5, m: 'hamstrings;abdominals,shoulders', poses: [
    const Pose(hip: V(-.12, .93, 0), lean: 132, bend: 26, nod: 10, arm: Arm.to(V(.34, 0, .15), pole: V(-1, 0, .6), hand: Hand.flat), leg: Leg.foot(V(0, 0, .09), out: 4)),
    const Pose(hip: V(.10, .84, 0), lean: 122, bend: 10, nod: 4, arm: Arm.to(V(.86, 0, .17), pole: V(-1, 0, .6), hand: Hand.flat), leg: Leg.foot(V(0, 0, .09), out: 4, heel: 20)),
    const Pose(hip: V(.90, .45, 0), lean: 71, nod: -14, arm: Arm.to(V(1.39, 0, .20), pole: V(-1, 0, .6), hand: Hand.flat), leg: Leg.foot(V(-.08, 0, .09), heel: 78, out: 0)),
  ]),
  // ---- trineo y fuerza ----
  Fig('trineo-empujar', 'Sled Push|Prowler Sprint', az: 28, m: 'quadriceps,hamstrings;glutes,calves', cycle: (t) => gait(t, lean: 50, x: -.30, off: 38, amp: 1.05, y: -.04, arm: const Arm.to(V(.50, .90, .22), pole: V(-.2, -1, .7), thumb: up)).copy(nod: -30), props: (s, b, t) => sled(s, .84)),
  Fig('trineo-arrastre-atras', 'Backward Drag', az: 30, m: 'quadriceps;glutes,calves', cycle: (t) => gait(1 - t, run: false, lean: -14, x: -.62, off: 4, amp: 1.1, arm: const Arm.to(V(-.20, .98, .14), pole: V(0, -1, .6), thumb: up)).copy(nod: 8), props: (s, b, t) {
    sled(s, .82, posts: false);
    for (final k in const [1, -1]) {
      band(s, b.grip[k]!.c, V(.42, .08, .18 * k));
    }
  }),
  Fig('trineo-arnes', 'Sled Drag - Harness', az: 28, m: 'quadriceps,hamstrings;glutes,calves', cycle: (t) => gait(t, run: false, lean: 30, x: .34, off: 20, amp: 1.25).copy(nod: -18), props: (s, b, t) {
    sled(s, -.92, posts: false);
    final c = b.chest;
    s.prop(() {
      for (final k in const [-1.0, 1.0]) {
        s.cone(c.p(.10, .20, .09 * k), c.p(-.10, .27, .07 * k), .014, .014, m: Mats.soft);
        s.cone(c.p(.10, .20, .09 * k), c.p(-.02, .02, .13 * k), .014, .014, m: Mats.soft);
        s.cone(c.p(-.02, .02, .13 * k), c.p(-.11, .03, .03 * k), .014, .014, m: Mats.soft);
      }
    });
    for (final k in const [-1.0, 1.0]) {
      band(s, c.p(-.11, .03, .03 * k), V(-.54, .08, .18 * k));
    }
  }),
  Fig('trineo-oso', 'Bear Crawl Sled Drags', az: 28, m: 'quadriceps;shoulders,hamstrings,abdominals', poses: [
    const Pose(hip: V(.10, .62, 0), lean: 92, nod: -24, arm: Arm.to(V(.74, 0, .18), pole: V(-1, 0, .6), hand: Hand.flat), armL: Arm.to(V(.46, 0, .18), pole: V(-1, 0, .6), hand: Hand.flat), leg: Leg.foot(V(-.30, 0, .12), heel: 50, out: 0), legL: Leg.foot(V(.10, 0, .12), heel: 40, out: 0)),
    const Pose(hip: V(.18, .62, 0), lean: 92, nod: -24, arm: Arm.to(V(.54, 0, .18), pole: V(-1, 0, .6), hand: Hand.flat), armL: Arm.to(V(.82, 0, .18), pole: V(-1, 0, .6), hand: Hand.flat), leg: Leg.foot(V(.16, 0, .12), heel: 40, out: 0), legL: Leg.foot(V(-.24, 0, .12), heel: 50, out: 0)),
  ], props: (s, b, t) {
    sled(s, -1.05, posts: false);
    final p = b.pelvis;
    s.prop(() => s.torus(p.p(.01, .09, 0), p.y, .125, .014, m: Mats.soft));
    band(s, p.p(-.10, .06, 0), const V(-.66, .08, 0));
  }),
  Fig('volteo-llanta', 'Tire Flip', az: 30, key: .5, m: 'quadriceps;glutes,lower back,chest', poses: [
    const Pose(hip: V(-.46, .50, 0), lean: 58, nod: -30, arm: Arm.to(V(.02, .10, .24), pole: V(-.4, 0, 1), thumb: sup), leg: Leg.foot(V(-.40, 0, .22), out: 14, heel: 12)),
    const Pose(hip: V(-.20, .74, 0), lean: 40, nod: -20, arm: Arm.to(V(.22, .70, .24), pole: V(-.4, -.6, 1), thumb: sup), leg: Leg.foot(V(-.08, 0, .14), out: 6), legL: Leg.foot(V(-.60, 0, .14), out: 4, heel: 40)),
    const Pose(hip: V(.24, .80, 0), lean: 38, nod: -16, arm: Arm.to(V(.86, .98, .22), pole: V(0, -1, .7), hand: Hand.flat, fingers: V(.2, 1, 0), palm: V(1, -.2, 0)), leg: Leg.foot(V(.34, 0, .14), out: 6), legL: Leg.foot(V(-.32, 0, .14), out: 4, heel: 44)),
  ], props: (s, b, t) {
    // gira sobre el borde lejano
    final a = mix(3, 76, t) * math.pi / 180;
    final d = V(-math.cos(a), math.sin(a), 0), n = V(math.sin(a), math.cos(a), 0);
    final c = const V(1.12, 0, 0) + d * .55 + n * .14;
    s.prop(() {
      s.torus(c, n, .42, .13, m: Mats.grip);
      s.cyl(c - n * .10, c + n * .10, .40, rd: .03, m: Mats.grip);
      s.torus(c, n, .24, .035, m: Mats.iron);
    });
  }),
  Fig('caminata-granjero', "Farmer's Walk|Rickshaw Carry", az: 34, m: 'forearms,traps;quadriceps,glutes', cycle: (t) => gait(t, run: false, lean: 3, amp: .8, arm: hang), props: (s, b, t) => dbs(s, b, r: .085)),
  Fig('caminata-yugo', 'Yoke Walk', az: 44, m: 'quadriceps;traps,abdominals,glutes', cycle: (t) => gait(t, run: false, lean: 6, amp: .7, arm: const Arm.to(V(.02, .05, .40), chest: true, pole: V(-.3, -1, .1), thumb: pro)), props: (s, b, t) {
    final y = b.chest.p(-.06, .28, 0).y;
    s.prop(() {
      s.cyl(V(-.03, y, -.62), V(-.03, y, .62), .032, m: Mats.frame);
      for (final k in const [-1.0, 1.0]) {
        s.box(world.at(V(-.03, y * .54, .60 * k)), .026, y * .50, .026, .008, m: Mats.frame);
        s.box(world.at(V(-.03, .12, .60 * k)), .32, .026, .03, .010, m: Mats.frame);
        s.cyl(V(.14, .30, .56 * k), V(.14, .30, .66 * k), .18, rd: .01, m: Mats.iron);
        s.cyl(V(-.20, .30, .56 * k), V(-.20, .30, .66 * k), .18, rd: .01, m: Mats.iron);
      }
    });
  }),
  Fig('rueda-conan', "Conan's Wheel", az: 40, m: 'quadriceps;biceps,abdominals,forearms', cycle: (t) => gait(t, run: false, lean: -2, amp: .7, arm: const Arm(30, 0, 112, rot: -30, sup: 60)), props: (s, b, t) {
    final c = V.lerp(b.arm[1]!.b, b.arm[-1]!.b, .5) + b.chest.x * .09 + up * .02;
    rod(s, c - const V(0, 0, .30), c + const V(0, 0, .30), .024, m: Mats.steel);
    rod(s, c, c + const V(.62, -.20, 0), .028, m: Mats.frame);
    for (var i = 0; i < 2; i++) {
      final q = c + V(.40 + .10 * i, -.13 - .032 * i, 0);
      s.prop(() => s.cyl(q - const V(.028, -.009, 0), q + const V(.028, -.009, 0), .17, rd: .01, m: Mats.iron));
    }
  }),
  Fig('carga-saco', 'Sandbag Load|Keg Load|Power Stairs', az: 14, el: 12, key: .5, m: 'quadriceps,lower back;glutes,biceps', poses: [
    const Pose(hip: V(-.26, .56, 0), lean: 58, bend: 6, nod: -24, arm: Arm.to(V(.20, .22, .22), pole: V(-.4, 0, 1), hand: Hand.open, thumb: V(0, 1, 0)), leg: Leg.foot(V(0, 0, .18), out: 14)),
    const Pose(hip: V(-.06, .88, 0), lean: 4, nod: -6, arm: Arm.to(V(.32, 1.08, .20), pole: V(-.3, -1, .8), hand: Hand.open, thumb: V(0, 1, 0)), leg: Leg.foot(V(0, 0, .18), out: 14)),
    const Pose(hip: V(.04, .92, 0), lean: 22, nod: -10, arm: Arm.to(V(.62, 1.16, .20), pole: V(-.3, -1, .8), hand: Hand.open, thumb: V(0, 1, 0)), leg: Leg.foot(V(0, 0, .18), out: 14)),
  ], props: (s, b, t) {
    final c = b.mid + const V(.02, .02, 0);
    s.prop(() => s.cyl(c - const V(0, 0, .25), c + const V(0, 0, .25), .155, rd: .06, m: Mats.wood));
    box(s, const V(.86, .47, 0), .22, .47, .28, r: .02);
  }),
  Fig('piedra-atlas', 'Atlas Stones|Atlas Stone Trainer', az: 14, el: 12, key: .5, m: 'lower back;quadriceps,glutes,biceps', poses: [
    const Pose(hip: V(-.24, .58, 0), lean: 72, bend: 14, nod: -14, arm: Arm.to(V(.17, .20, .235), pole: V(-.4, 0, 1), hand: Hand.open, thumb: V(0, 1, 0)), leg: Leg.foot(V(0, 0, .24), out: 14)),
    const Pose(hip: V(-.10, .84, 0), lean: 6, bend: 6, nod: -6, arm: Arm.to(V(.32, 1.04, .235), pole: V(-.3, -1, .8), hand: Hand.open, thumb: V(0, 1, 0)), leg: Leg.foot(V(0, 0, .24), out: 14)),
    const Pose(hip: V(.02, .93, 0), lean: 14, nod: -6, arm: Arm.to(V(.58, 1.18, .235), pole: V(-.3, -1, .8), hand: Hand.open, thumb: V(0, 1, 0)), leg: Leg.foot(V(0, 0, .24), out: 14)),
  ], props: (s, b, t) {
    ballAt(s, b.mid + const V(.03, .04, 0), .225, m: Mats.iron);
    box(s, const V(.86, .46, 0), .22, .46, .28, r: .02);
  }),
];
