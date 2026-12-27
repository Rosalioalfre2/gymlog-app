// Bíceps y antebrazo: curls de pie, en banco, Scott y polea, y trabajo de muñeca.
import 'dart:math' as math;
import 'sdf.dart';
import 'body.dart';
import 'props.dart';
import 'fig.dart';
import 'figs_empuje.dart';
import 'figs_hombro.dart';
import 'figs_piernas.dart';
import 'figs_triceps.dart';

const _bi = 'biceps;forearms';
const _fwd = V(1, 0, 0), _lat = V(0, 0, 1);
const _backPole = V(-1, -.2, .25);

/// Mano en [p] con el codo atrás; [thumb] define el agarre.
Arm curlTo(double x, double y, double z, V thumb, {V pole = _backPole, Hand hand = Hand.fist}) => Arm.to(V(x, y, z), pole: pole, thumb: thumb, hand: hand);
List<Pose> _barCurl(double z, V thumb) => [stand(curlTo(.10, .82, z, thumb)), stand(curlTo(.26, 1.34, z, thumb))];

// curls con mancuerna (por ángulos: el brazo queda quieto)
const _down = Arm(4, 14, 10, sup: 85), _top = Arm(12, 10, 138, sup: 85);
const _hDown = Arm(4, 14, 10, sup: 0), _hTop = Arm(12, 10, 132, sup: 0);
const _rDown = Arm(4, 14, 10, sup: -85), _rTop = Arm(12, 10, 130, sup: -85);

// acostado en banco inclinado: brazo colgando respecto a la vertical
Arm _hung(double elbow, {double sup = 85, double plane = 30, double elev = 6}) => Arm(elev, plane, elbow, sup: sup, world: true);

/// Sentado, piernas abiertas e inclinado: el codo apoya por dentro del muslo.
Pose _braced(Arm a, {Arm? l}) => Pose(hip: const V(0, .55, 0), lean: 49, nod: -20, arm: a, armL: l, leg: const Leg.foot(V(.34, 0, .35), out: 30, pole: V(1, 0, .9)));

/// Banco Scott: apoyo bajo los brazos y su poste.
void preacher(Scene s, Body b) {
  final a = b.arm[1]!, q = b.arm[-1]!;
  final u = ((a.b - a.a) + (q.b - q.a)).unit;
  var n = V(u.y, -u.x, 0).unit;
  if (n.y > 0) n = -n;
  final c = V.lerp(V.lerp(a.a, q.a, .5), V.lerp(a.b, q.b, .5), .62) + n * .078;
  s.prop(() {
    s.box(F(c, u, -n, _lat), .17, .032, .30, .024);
    s.cone(c + n * .03, V(c.x + .08, .03, 0), .030, .030, m: Mats.frame);
    s.box(world.at(V(c.x + .08, .022, 0)), .16, .022, .24, .010, m: Mats.frame);
  });
}

Pose _scott(Arm a, {Arm? l}) => sitting(a, l: l, lean: 10, leg: const Leg.foot(V(.34, 0, .22), out: 14));
const _sc0 = Arm(56, 6, 18, sup: 85), _sc1 = Arm(52, 6, 122, sup: 85);
Arm _sc(Arm a, double sup) => Arm(a.elev, a.plane, a.elbow, sup: sup);
void _scottSeat(Scene s, Body b) {
  seat(s, y: .45, rest: false);
  preacher(s, b);
}

// ---- muñeca ----
/// Muñeca fija en [w] con el antebrazo hacia [f]; la mano gira [deg] hacia la palma [n].
Arm wristAt(V w, double deg, {V f = _fwd, V n = up, V pole = const V(-.5, -1, .3), Hand hand = Hand.fist}) {
  final a = deg * math.pi / 180, c = math.cos(a), k = math.sin(a);
  final grip = w + f * (.070 * c - .028 * k) + n * (.070 * k + .028 * c);
  return Arm.to(grip, pole: pole, thumb: n.cross(f) * -1, wrist: deg, hand: hand);
}

const _thighWrist = V(.43, .665, .13);
Pose _onThighs(double deg, {bool palmUp = true, double? other}) => Pose(
    hip: const V(0, .55, 0),
    lean: 34,
    nod: -6,
    arm: wristAt(_thighWrist, deg, n: palmUp ? up : -up),
    armL: other == null ? null : const Arm.to(V(.36, .66, .14), pole: V(-.5, -.6, .7), hand: Hand.open, thumb: V(0, 0, -1)),
    leg: const Leg.foot(V(.43, 0, .13), out: 6));
List<Pose> _wristSeated(bool palmUp, {bool one = false}) => [
      for (final d in palmUp ? const [-48.0, 48.0] : const [38.0, -48.0]) _onThighs(d, palmUp: palmUp, other: one ? 0 : null),
    ];

/// De rodillas frente al banco, antebrazos apoyados.
List<Pose> _wristBench(bool palmUp) => [
      for (final d in palmUp ? const [-48.0, 48.0] : const [38.0, -48.0])
        Pose(hip: const V(-.14, .52, 0), lean: 36, nod: -12, arm: wristAt(const V(.47, .475, .14), d, n: palmUp ? up : -up), leg: const Leg(3, 4, 92, ankle: 168)),
    ];
void _crossBench(Scene s) {
  floorMat(s, x0: -.66, x1: .12);
  s.prop(() {
    s.box(world.at(const V(.37, .40, 0)), .14, .038, .50, .026);
    for (final z in const [-.34, .34]) {
      s.box(world.at(V(.37, .18, z)), .030, .18, .024, .008, m: Mats.frame);
      s.box(world.at(V(.37, .02, z)), .18, .02, .030, .010, m: Mats.frame);
    }
  });
}

void _smallBar(Scene s, Body b, double t) => bar(s, b, r: .11, half: .48);

final brazos = <Fig>[
  // ---- barra ----
  Fig('curl-barra', 'Barbell Curl', az: 38, from: .5, m: _bi, poses: _barCurl(.22, sup), props: _smallBar),
  Fig('curl-barra-cerrado', 'Close-Grip Standing Barbell Curl', az: 46, from: .5, m: _bi, poses: _barCurl(.10, sup), props: _smallBar),
  Fig('curl-barra-ancho', 'Wide-Grip Standing Barbell Curl', az: 48, from: .5, m: _bi, poses: _barCurl(.36, sup), props: (s, b, t) => bar(s, b, r: .11, half: .60)),
  Fig('curl-barra-z', 'EZ-Bar Curl', az: 40, from: .5, m: _bi, poses: _barCurl(.19, sup), props: (s, b, t) => ezBar(s, b)),
  Fig('curl-barra-z-cerrado', 'Close-Grip EZ Bar Curl', az: 46, from: .5, m: _bi, poses: _barCurl(.09, sup), props: (s, b, t) => ezBar(s, b)),
  Fig('curl-barra-z-banda', 'Close-Grip EZ-Bar Curl with Band', az: 40, m: _bi, poses: _barCurl(.10, sup), props: (s, b, t) {
    ezBar(s, b);
    for (final k in const [1, -1]) {
      band(s, b.grip[k]!.c + _lat * (.06 * k), V(.06, .02, .12 * k));
    }
  }),
  Fig('curl-arrastre', 'Drag Curl', az: 22, from: .5, m: _bi, poses: [stand(curlTo(.11, .83, .22, sup)), stand(curlTo(.13, 1.21, .22, sup, pole: const V(-1, .1, .15)))], props: _smallBar),
  Fig('curl-inverso-barra', 'Reverse Barbell Curl', az: 38, from: .5, m: 'biceps,forearms', poses: _barCurl(.20, pro), props: _smallBar),
  Fig('curl-inverso-disco', 'Reverse Plate Curls', az: 40, from: .5, m: 'biceps,forearms', poses: _barCurl(.17, pro), props: (s, b, t) => plate(s, b.mid, const V(1, 0, 0), r: .17)),
  // ---- mancuernas de pie ----
  Fig('curl-mancuernas', 'Dumbbell Bicep Curl', az: 40, from: .5, m: _bi, poses: [stand(_down), stand(_top)], props: (s, b, t) => dbs(s, b)),
  Fig('curl-alterno', 'Dumbbell Alternate Bicep Curl', az: 40, from: .5, key: 0, m: _bi, poses: [stand(_top, l: _down), stand(_down, l: _down), stand(_down, l: _top)], props: (s, b, t) => dbs(s, b)),
  Fig('curl-martillo', 'Hammer Curls', az: 34, from: .5, m: 'biceps,forearms', poses: [stand(_hDown), stand(_hTop)], props: (s, b, t) => dbs(s, b)),
  Fig('curl-martillo-alterno', 'Alternate Hammer Curl', az: 34, from: .5, key: 0, m: 'biceps,forearms', poses: [stand(_hTop, l: _hDown), stand(_hDown, l: _hDown), stand(_hDown, l: _hTop)], props: (s, b, t) => dbs(s, b)),
  Fig('curl-martillo-cruzado', 'Cross Body Hammer Curl', az: 56, from: .5, m: 'biceps,forearms', poses: [
    stand(_hDown, l: _hDown), stand(curlTo(.22, 1.31, -.09, const V(.2, 1, -.6), pole: const V(-.4, -1, .3)), l: _hDown),
  ], props: (s, b, t) => dbs(s, b)),
  Fig('curl-interno', 'Standing Inner-Biceps Curl', az: 68, from: .5, m: _bi, poses: [stand(const Arm(4, 70, 10, rot: 20, sup: 85)), stand(const Arm(10, 72, 130, rot: 70, sup: 85))], props: (s, b, t) => dbs(s, b)),
  Fig('curl-zottman', 'Zottman Curl', az: 40, from: .5, key: .33, m: 'biceps,forearms', poses: [stand(_down), stand(_top), stand(_rTop), stand(_rDown)], props: (s, b, t) => dbs(s, b)),
  Fig('curl-inverso-mancuernas', 'Standing Dumbbell Reverse Curl', az: 40, from: .5, m: 'biceps,forearms', poses: [stand(_rDown), stand(_rTop)], props: (s, b, t) => dbs(s, b)),
  Fig('curl-concentrado-pie', 'Standing Concentration Curl', az: 52, m: _bi, poses: [
    for (final e in const [10.0, 126.0])
      Pose(hip: const V(-.22, .84, 0), lean: 66, nod: -16, arm: Arm(10, 90, e, rot: -25, sup: 85, world: true), armL: const Arm.to(V(.10, .62, .16), pole: V(-.3, 0, 1), hand: Hand.open, thumb: V(0, 0, -1)), leg: const Leg.foot(V(0, 0, .22), out: 14)),
  ], props: (s, b, t) => dbs(s, b, only: 1)),
  // ---- sentado ----
  Fig('curl-mancuernas-sentado', 'Seated Dumbbell Curl', az: 40, m: _bi, poses: [sitting(_down), sitting(_top)], props: (s, b, t) {
    seatBench(s);
    dbs(s, b);
  }),
  Fig('curl-interno-sentado', 'Seated Dumbbell Inner Biceps Curl', az: 68, m: _bi, poses: [sitting(const Arm(4, 70, 10, rot: 20, sup: 85)), sitting(const Arm(10, 72, 130, rot: 70, sup: 85))], props: (s, b, t) {
    seatBench(s);
    dbs(s, b);
  }),
  Fig('curl-concentrado', 'Concentration Curls', az: 58, m: _bi, poses: [
    for (final e in const [10.0, 128.0]) _braced(Arm(24, 100, e, rot: -35, sup: 85, world: true), l: const Arm.to(V(.30, .60, .33), pole: V(-.4, .2, 1), hand: Hand.open, thumb: V(0, 0, -1))),
  ], props: (s, b, t) {
    seatBench(s);
    dbs(s, b, only: 1);
  }),
  Fig('curl-concentrado-barra', 'Seated Close-Grip Concentration Barbell Curl', az: 56, m: _bi, poses: [
    for (final e in const [10.0, 122.0]) _braced(Arm(20, 96, e, rot: -6, sup: 85, world: true)),
  ], props: (s, b, t) {
    seatBench(s);
    ezBar(s, b, r: .09);
  }),
  // ---- banco inclinado ----
  Fig('curl-inclinado', 'Incline Dumbbell Curl', az: 30, el: 12, m: _bi, poses: [onIncline(_hung(10)), onIncline(_hung(132))], props: (s, b, t) {
    incBench(s);
    dbs(s, b);
  }),
  Fig('curl-inclinado-alterno', 'Alternate Incline Dumbbell Curl', az: 30, el: 12, key: 0, m: _bi, poses: [
    onIncline(_hung(132), l: _hung(10)), onIncline(_hung(10), l: _hung(10)), onIncline(_hung(10), l: _hung(132)),
  ], props: (s, b, t) {
    incBench(s);
    dbs(s, b);
  }),
  Fig('curl-inclinado-martillo', 'Incline Hammer Curls', az: 30, el: 12, m: 'biceps,forearms', poses: [onIncline(_hung(10, sup: 0)), onIncline(_hung(130, sup: 0))], props: (s, b, t) {
    incBench(s);
    dbs(s, b);
  }),
  Fig('curl-inclinado-interno', 'Incline Inner Biceps Curl', az: 56, el: 12, m: _bi, poses: [onIncline(_hung(10, sup: 100, plane: 70, elev: 10)), onIncline(_hung(128, sup: 100, plane: 70, elev: 14))], props: (s, b, t) {
    incBench(s);
    dbs(s, b);
  }),
  Fig('curl-inclinado-flexor', 'Flexor Incline Dumbbell Curls', az: 44, el: 14, m: _bi, poses: [onIncline(_hung(10, sup: 100, plane: 46)), onIncline(_hung(134, sup: 100, plane: 46))], props: (s, b, t) {
    incBench(s);
    dbs(s, b);
  }),
  Fig('curl-inclinado-barra', 'Barbell Curls Lying Against An Incline', az: 30, el: 12, m: _bi, poses: [onIncline(_hung(10, plane: 16)), onIncline(_hung(128, plane: 16))], props: (s, b, t) {
    incBench(s);
    bar(s, b, r: .10, half: .46);
  }),
  Fig('curl-inclinado-boca-abajo', 'Dumbbell Prone Incline Curl', az: 16, el: 12, m: _bi, poses: [proneIncline(_hung(8, plane: 20, elev: 4)), proneIncline(_hung(126, plane: 20, elev: 8))], props: (s, b, t) {
    proneBench(s);
    dbs(s, b);
  }),
  Fig('curl-banco-alto', 'Lying High Bench Barbell Curl', az: 18, el: 12, m: _bi, poses: [proneFlat(_hung(10, plane: 10), y: 1.06), proneFlat(_hung(122, plane: 10), y: 1.06)], props: (s, b, t) {
    proneFlatBench(s, y: .94);
    bar(s, b, r: .10, half: .46);
  }),
  Fig('curl-acostado-mancuernas', 'Lying Supine Dumbbell Curl', az: 30, el: 14, m: _bi, poses: [
    for (final (x, y) in const [(-.20, .30), (-.34, .78)]) onBench(Arm.to(V(x, y, .30), pole: const V(.4, -.6, 1), thumb: sup)),
  ], props: (s, b, t) {
    flatBench(s);
    dbs(s, b);
  }),
  Fig('curl-una-mano-banco', 'Standing One-Arm Dumbbell Curl Over Incline Bench', az: 30, m: _bi, poses: [
    for (final e in const [14.0, 124.0])
      Pose(hip: const V(-.16, .90, 0), lean: 24, nod: -10, arm: Arm(46, 4, e, sup: 85), armL: const Arm.to(V(.20, .96, .16), pole: V(-.3, -.4, 1), hand: Hand.open, thumb: V(0, 0, -1)), leg: const Leg.foot(V(-.08, 0, .16), out: 8)),
  ], props: (s, b, t) {
    final a = b.arm[1]!, u = (a.b - a.a).unit;
    var n = V(u.y, -u.x, 0).unit;
    if (n.y > 0) n = -n;
    final c = V.lerp(a.a, a.b, .66) + n * .082;
    s.prop(() {
      s.box(F(c, u, -n, _lat), .22, .034, .20, .026);
      s.cone(c + n * .03, V(c.x + .12, .03, 0), .028, .028, m: Mats.frame);
      s.box(world.at(V(c.x + .12, .022, 0)), .22, .022, .22, .010, m: Mats.frame);
    });
    dbs(s, b, only: 1);
  }),
  // ---- banco Scott ----
  Fig('curl-scott', 'Preacher Curl', az: 34, el: 14, m: _bi, poses: [_scott(_sc0), _scott(_sc1)], props: (s, b, t) {
    _scottSeat(s, b);
    ezBar(s, b);
  }),
  Fig('curl-scott-inverso', 'Reverse Barbell Preacher Curls', az: 34, el: 14, m: 'biceps,forearms', poses: [_scott(_sc(_sc0, -85)), _scott(_sc(_sc1, -85))], props: (s, b, t) {
    _scottSeat(s, b);
    bar(s, b, r: .10, half: .46);
  }),
  Fig('curl-scott-mancuernas', 'Two-Arm Dumbbell Preacher Curl', az: 34, el: 14, m: _bi, poses: [_scott(_sc0), _scott(_sc1)], props: (s, b, t) {
    _scottSeat(s, b);
    dbs(s, b);
  }),
  Fig('curl-scott-una', 'One Arm Dumbbell Preacher Curl', az: 34, el: 14, m: _bi, poses: [
    for (final a in const [_sc0, _sc1]) _scott(a, l: const Arm(56, 20, 70, sup: 0, hand: Hand.open)),
  ], props: (s, b, t) {
    _scottSeat(s, b);
    dbs(s, b, only: 1);
  }),
  Fig('curl-scott-martillo', 'Preacher Hammer Dumbbell Curl', az: 34, el: 14, m: 'biceps,forearms', poses: [_scott(_sc(_sc0, 0)), _scott(_sc(_sc1, 0))], props: (s, b, t) {
    _scottSeat(s, b);
    dbs(s, b);
  }),
  Fig('curl-scott-zottman', 'Zottman Preacher Curl', az: 34, el: 14, key: .33, m: 'biceps,forearms', poses: [_scott(_sc0), _scott(_sc1), _scott(_sc(_sc1, -85)), _scott(_sc(_sc0, -85))], props: (s, b, t) {
    _scottSeat(s, b);
    dbs(s, b);
  }),
  Fig('curl-arana', 'Spider Curl', az: 20, el: 10, m: _bi, poses: [
    for (final e in const [10.0, 126.0]) Pose(hip: const V(-.22, .86, 0), lean: 52, nod: -20, arm: _hung(e, plane: 8, elev: 14), leg: const Leg.foot(V(-.20, 0, .14), out: 8)),
  ], props: (s, b, t) {
    final c = b.chest.p(.17, -.02, 0);
    s.prop(() {
      s.box(F(c, b.chest.y, b.chest.x, _lat), .19, .030, .24, .024);
      s.cone(c + b.chest.x * .03, V(c.x + .10, .03, 0), .028, .028, m: Mats.frame);
      s.box(world.at(V(c.x + .10, .022, 0)), .22, .022, .22, .010, m: Mats.frame);
    });
    ezBar(s, b);
  }),
  Fig('curl-maquina', 'Machine Bicep Curl', az: 34, el: 14, m: _bi, poses: [_scott(_sc0), _scott(_sc1)], props: (s, b, t) {
    _scottSeat(s, b);
    _machineArms(s, b, t);
  }),
  Fig('curl-scott-maquina', 'Machine Preacher Curls', az: 20, el: 16, m: _bi, poses: [_scott(_sc(_sc0, 40)), _scott(_sc(_sc1, 40))], props: (s, b, t) {
    _scottSeat(s, b);
    _machineArms(s, b, t);
  }),
  // ---- polea ----
  Fig('curl-polea', 'Standing Biceps Cable Curl', az: 30, m: _bi, poses: _barCurl(.17, sup), props: (s, b, t) {
    handleBar(s, b, half: .26, from: const V(.66, .12, 0));
    tower(s, const V(.66, .12, 0), b.mid, h: 1.5, lift: .2 * t);
  }),
  Fig('curl-polea-inverso', 'Reverse Cable Curl', az: 30, m: 'biceps,forearms', poses: _barCurl(.17, pro), props: (s, b, t) {
    handleBar(s, b, half: .26, from: const V(.66, .12, 0));
    tower(s, const V(.66, .12, 0), b.mid, h: 1.5, lift: .2 * t);
  }),
  Fig('curl-polea-una', 'Standing One-Arm Cable Curl', az: 30, m: _bi, poses: [
    for (final (x, y) in const [(.11, .82), (.26, 1.34)]) stand(curlTo(x, y, .21, sup), l: const Arm(20, 70, 70, rot: -30, hand: Hand.open)),
  ], props: (s, b, t) {
    const p = V(.66, .12, .10);
    final g = b.grip[1]!;
    stirrup(s, g, p);
    tower(s, p, g.c + (p - g.c).unit * .115, h: 1.5, lift: .2 * t);
  }),
  Fig('curl-polea-cuerda', 'Cable Hammer Curls - Rope Attachment', az: 30, m: 'biceps,forearms', poses: [stand(curlTo(.12, .82, .08, const V(.3, 1, 0))), stand(curlTo(.27, 1.33, .12, const V(-.4, 1, 0)))], props: (s, b, t) {
    final k = b.mid + (const V(.66, .12, 0) - b.mid).unit * .15;
    ropeGrip(s, b, k);
    tower(s, const V(.66, .12, 0), k, h: 1.5, lift: .2 * t);
  }),
  Fig('curl-polea-scott', 'Cable Preacher Curl', az: 20, el: 14, m: _bi, poses: [_scott(_sc0), _scott(_sc1)], props: (s, b, t) {
    _scottSeat(s, b);
    handleBar(s, b, half: .26);
    tower(s, const V(1.12, .20, 0), b.mid, h: 1.4, lift: .2 * t);
  }),
  Fig('curl-poleas-altas', 'High Cable Curls|Overhead Cable Curl', az: 72, from: .6, m: _bi, poses: [stand(const Arm(92, 84, 18, rot: 90, sup: 85)), stand(const Arm(92, 84, 128, rot: 90, sup: 85))], props: (s, b, t) {
    for (final k in const [1, -1]) {
      final p = V(.0, 1.90, 1.05 * k), g = b.grip[k]!;
      stirrup(s, g, p);
      tower(s, p, g.c + (p - g.c).unit * .115, h: 2.0, face: V(0, 0, -1.0 * k));
    }
  }),
  Fig('curl-polea-acostado', 'Lying Cable Curl', az: 30, el: 14, m: _bi, poses: [
    for (final (x, y) in const [(.14, .16), (-.22, .56)]) onFloor(Arm.to(V(x, y, .20), pole: const V(.2, -1, .4), thumb: sup)),
  ], props: (s, b, t) {
    floorMat(s, x0: -.92, x1: .62);
    handleBar(s, b, half: .30, from: const V(1.00, .14, 0));
    tower(s, const V(1.00, .14, 0), b.mid, h: 1.3, lift: .2 * t);
  }),
  Fig('curl-polea-alta-acostado', 'Lying Close-Grip Bar Curl On High Pulley', az: 30, el: 14, m: _bi, poses: [
    for (final (x, y) in const [(-.50, 1.14), (-.66, .80)]) onBench(Arm.to(V(x, y, .12), pole: const V(.5, .2, .7), thumb: sup)),
  ], props: (s, b, t) {
    flatBench(s);
    handleBar(s, b, half: .22);
    tower(s, const V(-1.20, 1.66, 0), b.mid, h: 1.78, lift: .2 * t);
  }),
  // ---- muñeca ----
  Fig('muneca-barra-supino', 'Seated Palm-Up Barbell Wrist Curl', az: 30, el: 16, from: .3, m: 'forearms', poses: _wristSeated(true), props: (s, b, t) {
    seatBench(s);
    bar(s, b, r: .09, half: .40);
  }),
  Fig('muneca-barra-prono', 'Seated Palms-Down Barbell Wrist Curl', az: 30, el: 16, from: .3, m: 'forearms', poses: _wristSeated(false), props: (s, b, t) {
    seatBench(s);
    bar(s, b, r: .09, half: .40);
  }),
  Fig('muneca-mancuernas-supino', 'Seated Dumbbell Palms-Up Wrist Curl', az: 30, el: 16, from: .3, m: 'forearms', poses: _wristSeated(true), props: (s, b, t) {
    seatBench(s);
    dbs(s, b);
  }),
  Fig('muneca-mancuernas-prono', 'Seated Dumbbell Palms-Down Wrist Curl', az: 30, el: 16, from: .3, m: 'forearms', poses: _wristSeated(false), props: (s, b, t) {
    seatBench(s);
    dbs(s, b);
  }),
  Fig('muneca-una-supino', 'Seated One-Arm Dumbbell Palms-Up Wrist Curl', az: 30, el: 16, from: .3, m: 'forearms', poses: _wristSeated(true, one: true), props: (s, b, t) {
    seatBench(s);
    dbs(s, b, only: 1);
  }),
  Fig('muneca-una-prono', 'Seated One-Arm Dumbbell Palms-Down Wrist Curl', az: 30, el: 16, from: .3, m: 'forearms', poses: _wristSeated(false, one: true), props: (s, b, t) {
    seatBench(s);
    dbs(s, b, only: 1);
  }),
  Fig('muneca-banco-barra-supino', 'Palms-Up Barbell Wrist Curl Over A Bench', az: 34, el: 16, m: 'forearms', poses: _wristBench(true), props: (s, b, t) {
    _crossBench(s);
    bar(s, b, r: .09, half: .40);
  }),
  Fig('muneca-banco-barra-prono', 'Palms-Down Wrist Curl Over A Bench', az: 34, el: 16, m: 'forearms', poses: _wristBench(false), props: (s, b, t) {
    _crossBench(s);
    bar(s, b, r: .09, half: .40);
  }),
  Fig('muneca-banco-mancuernas-supino', 'Palms-Up Dumbbell Wrist Curl Over A Bench', az: 34, el: 16, m: 'forearms', poses: _wristBench(true), props: (s, b, t) {
    _crossBench(s);
    dbs(s, b);
  }),
  Fig('muneca-banco-mancuernas-prono', 'Palms-Down Dumbbell Wrist Curl Over A Bench', az: 34, el: 16, m: 'forearms', poses: _wristBench(false), props: (s, b, t) {
    _crossBench(s);
    dbs(s, b);
  }),
  Fig('muneca-polea', 'Cable Wrist Curl|Seated Two-Arm Palms-Up Low-Pulley Wrist Curl', az: 24, el: 14, m: 'forearms', poses: _wristSeated(true), props: (s, b, t) {
    seatBench(s);
    handleBar(s, b, half: .24);
    tower(s, const V(1.02, .14, 0), b.mid, h: 1.3, lift: .2 * t);
  }),
  Fig('muneca-tras-espalda', 'Standing Palms-Up Barbell Behind The Back Wrist Curl', az: -40, from: .5, m: 'forearms', poses: [
    for (final d in const [-20.0, 55.0]) stand(wristAt(const V(-.10, .90, .22), d, f: const V(0, -1, 0), n: const V(-1, 0, 0), pole: const V(-1, 0, .5))),
  ], props: (s, b, t) => bar(s, b, r: .12, half: .52)),
  Fig('curl-de-dedos', 'Finger Curls', az: 30, el: 16, from: .3, m: 'forearms', poses: [
    _onThighs(16), _onThighs(-30).copy(arm: wristAt(_thighWrist, -30, hand: Hand.open)),
  ], props: (s, b, t) {
    seatBench(s);
    bar(s, b, r: .09, half: .40, at: b.mid + V(t * .075, -t * .045, 0));
  }),
  Fig('pinza-discos', 'Plate Pinch|Standing Olympic Plate Hand Squeeze', az: 44, from: .4, m: 'forearms', poses: [
    stand(const Arm.to(V(.02, .84, .29), pole: V(-.3, 0, 1), thumb: V(1, 0, 0))),
  ], props: (s, b, t) {
    for (final k in const [1, -1]) {
      plate(s, b.grip[k]!.c - up * .135, const V(0, 0, 1), r: .15);
    }
  }),
  Fig('rodillo-muneca', 'Wrist Roller', az: 30, m: 'forearms;shoulders', cycle: (t) {
    final w = 32 * math.sin(2 * math.pi * t);
    Arm a(double d) => Arm.to(const V(.58, 1.40, .16), pole: const V(0, -1, .5), thumb: pro, wrist: d);
    return stand(a(w), l: a(-w));
  }, key: .25, props: (s, b, t) {
    final m = b.mid;
    final h = .62 + .22 * (.5 - .5 * math.cos(2 * math.pi * t));
    rod(s, m - _lat * .26, m + _lat * .26, .022, m: Mats.wood);
    cable(s, m, V(m.x, h + .02, 0), r: .006);
    plate(s, V(m.x, h - .14, 0), const V(1, 0, 0), r: .15);
  }),
  Fig('muneca-rotaciones', 'Wrist Rotations with Straight Bar', az: 54, from: .45, m: 'forearms', cycle: (t) {
    final w = 34 * math.sin(2 * math.pi * t);
    Arm a(double d) => Arm.to(const V(.24, 1.00, .22), pole: const V(-1, -.2, .3), thumb: pro, wrist: d);
    return stand(a(w), l: a(-w));
  }, key: .25, props: (s, b, t) => bar(s, b, r: .09, half: .46)),
  Fig('pronacion-acostado', 'Dumbbell Lying Pronation', az: 58, el: 20, m: 'forearms', poses: [
    for (final q in const [85.0, -85.0]) proneFlat(Arm(92, 84, 88, sup: q), l: const Arm(130, 30, 110, hand: Hand.open), y: .74),
  ], props: (s, b, t) {
    proneFlatBench(s, y: .62);
    dbs(s, b, only: 1);
  }),
  Fig('supinacion-acostado', 'Dumbbell Lying Supination', az: -24, el: 22, m: 'forearms', poses: [
    for (final q in const [-85.0, 85.0]) Pose(hip: const V(0, .56, 0), lean: -90, spin: 90, arm: const Arm(150, 90, 90, hand: Hand.open), armL: Arm(14, 16, 90, sup: q), leg: const Leg(30, 0, 40, ankle: 110)),
  ], props: (s, b, t) {
    bench(s, x0: -.86, x1: .66, y: .40, hz: .18);
    dbs(s, b, only: -1);
  }),
];

void _machineArms(Scene s, Body b, double t) {
  for (final k in const [1, -1]) {
    final g = b.grip[k]!, e = b.arm[k]!.b;
    final o = V(0, 0, .085 * k);
    rod(s, g.c - g.axis * .06, g.c + g.axis * .06, .0155, m: Mats.grip);
    rod(s, g.c + o, e + o, .017);
    rod(s, g.c, g.c + o, .014);
  }
  final e = V.lerp(b.arm[1]!.b, b.arm[-1]!.b, .5);
  rod(s, e - _lat * .34, e + _lat * .34, .020);
  stack(s, const V(.78, 0, 0), h: 1.15, lift: .22 * t);
}
