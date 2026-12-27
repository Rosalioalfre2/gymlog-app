// Piernas y glúteos.
import 'sdf.dart';
import 'body.dart';
import 'props.dart';
import 'fig.dart';

const pro = V(0, 0, -1), sup = V(0, 0, 1); // pulgares adentro (prono) / afuera (supino)
const onBack = Arm.to(V(-.045, .03, .30), chest: true, pole: V(-.3, -1, .1), thumb: pro);
const rack = Arm(84, 10, 148, rot: -14, sup: -90, wrist: -50); // barra apoyada en los hombros
void rackBar(Scene s, Body b, double t) => bar(s, b, at: b.chest.p(.115, .285, 0), axis: b.chest.z);
const hang = Arm(3, 90, 6, world: true);
const goblet = Arm.to(V(.185, -.035, .045), chest: true, pole: V(-.1, -1, .35), thumb: V(.2, 1, -.4));
const feet = Leg.foot(V(0, 0, .19), out: 22);
const sqTop = Pose(hip: V(-.02, .935, 0), lean: 4, nod: -4, arm: onBack, leg: feet);
const sqLow = Pose(hip: V(-.25, .48, 0), lean: 40, nod: -30, arm: onBack, leg: feet);

void Function(Scene, Body, double) both(List<void Function(Scene, Body, double)> l) => (s, b, t) {
      for (final f in l) {
        f(s, b, t);
      }
    };

final piernas = <Fig>[
  Fig('sentadilla-barra', 'Barbell Squat|Barbell Full Squat|Olympic Squat|Narrow Stance Squats|Speed Squats|Squat with Bands|Squat with Chains|Squat with Plate Movers|Reverse Band Power Squat',
      m: 'quadriceps;glutes,adductors', poses: [sqTop, sqLow], props: (s, b, t) => bar(s, b)),
  Fig('sentadilla-ancha', 'Wide Stance Barbell Squat', az: 58,
      m: 'quadriceps,adductors;glutes', poses: [sqTop.copy(hip: const V(-.02, .90, 0), leg: const Leg.foot(V(0, 0, .36), out: 38)), sqLow.copy(hip: const V(-.19, .47, 0), lean: 32, leg: const Leg.foot(V(0, 0, .36), out: 38))], props: (s, b, t) => bar(s, b)),
  Fig('sentadilla-cajon', 'Box Squat|Box Squat with Bands|Box Squat with Chains|Barbell Squat To A Bench|Reverse Band Box Squat|Speed Box Squat', az: 32,
      m: 'quadriceps;glutes,adductors', poses: [sqTop, sqLow.copy(hip: const V(-.30, .515, 0), lean: 36)], props: (s, b, t) {
    bar(s, b);
    box(s, const V(-.40, .20, 0), .19, .20, .23, r: .02);
  }),
  Fig('sentadilla-frontal', 'Front Barbell Squat|Front Squat (Clean Grip)|Front Barbell Squat To A Bench|Frankenstein Squat',
      m: 'quadriceps;glutes,abdominals', poses: [sqTop.copy(lean: 0, arm: rack), sqLow.copy(hip: const V(-.18, .46, 0), lean: 20, nod: -14, arm: rack)], props: rackBar),
  Fig('sentadilla-sobre-cabeza', 'Overhead Squat|Heaving Snatch Balance|Snatch Balance',
      m: 'quadriceps;shoulders,glutes', poses: [
    sqTop.copy(lean: 2, arm: const Arm.to(V(.0, 1.95, .46), pole: V(-.6, -.2, 1), thumb: pro)),
    sqLow.copy(hip: const V(-.20, .45, 0), lean: 27, nod: -16, arm: const Arm.to(V(.02, 1.40, .46), pole: V(-.6, -.2, 1), thumb: pro)),
  ], props: (s, b, t) => bar(s, b)),
  Fig('sentadilla-zercher', 'Zercher Squats',
      m: 'quadriceps;glutes,abdominals', poses: [
    sqTop.copy(lean: 0, arm: const Arm(28, 8, 122, rot: -14, sup: 60)),
    sqLow.copy(hip: const V(-.20, .47, 0), lean: 26, nod: -16, arm: const Arm(28, 8, 122, rot: -14, sup: 60)),
  ], props: (s, b, t) => bar(s, b, at: V.lerp(b.arm[1]!.b, b.arm[-1]!.b, .5) + b.chest.x * .05 + up * .035, axis: const V(0, 0, 1))),
  Fig('sentadilla-hack-barra', 'Barbell Hack Squat', az: 28,
      m: 'quadriceps;glutes,hamstrings', poses: [
    sqTop.copy(arm: const Arm.to(V(-.17, .80, .22), pole: V(-1, 0, .4), thumb: pro)),
    sqLow.copy(hip: const V(-.16, .50, 0), lean: 24, nod: -14, arm: const Arm.to(V(-.21, .33, .24), pole: V(-1, 0, .4), thumb: pro)),
  ], props: (s, b, t) => bar(s, b)),
  Fig('sentadilla-jefferson', 'Jefferson Squats', az: 62,
      m: 'quadriceps;glutes,adductors', poses: [
    const Pose(hip: V(0, .90, 0), lean: 3, arm: Arm.to(V(.18, .76, .03), pole: V(1, .1, .6), thumb: V(0, 1, 0)), armL: Arm.to(V(-.17, .76, .03), pole: V(-1, .1, .6), thumb: V(0, 1, 0)), leg: Leg.foot(V(0, 0, .30), out: 30)),
    const Pose(hip: V(0, .52, 0), lean: 12, nod: -6, arm: Arm.to(V(.18, .42, .03), pole: V(1, .1, .6), thumb: V(0, 1, 0)), armL: Arm.to(V(-.17, .42, .03), pole: V(-1, .1, .6), thumb: V(0, 1, 0)), leg: Leg.foot(V(0, 0, .30), out: 30)),
  ], props: (s, b, t) => bar(s, b, axis: const V(1, 0, 0))),
  Fig('sentadilla-una-pierna-barra', 'One Leg Barbell Squat', az: 30,
      m: 'quadriceps;glutes,hamstrings', poses: [
    sqTop.copy(hip: const V(.05, .88, 0), leg: const Leg.foot(V(.16, 0, .10), out: 4), legL: const Leg.foot(V(-.66, .44, .10), heel: 50, out: 0, pole: V(.5, -1, 0))),
    sqLow.copy(hip: const V(-.02, .55, 0), lean: 24, nod: -16, leg: const Leg.foot(V(.16, 0, .10), out: 4), legL: const Leg.foot(V(-.66, .44, .10), heel: 50, out: 0, pole: V(.5, -1, 0))),
  ], props: (s, b, t) {
    bar(s, b);
    box(s, const V(-.62, .40, 0), .14, .04, .30, r: .02);
    box(s, const V(-.62, .18, 0), .03, .18, .04, m: Mats.frame);
    box(s, const V(-.62, .02, 0), .16, .02, .20, m: Mats.frame);
  }),
  Fig('sentadilla-libre', 'Bodyweight Squat',
      m: 'quadriceps;glutes,hamstrings', poses: [
    sqTop.copy(arm: const Arm(40, 8, 20, sup: -70, hand: Hand.open)),
    sqLow.copy(hip: const V(-.26, .47, 0), lean: 38, arm: const Arm(118, 4, 8, sup: -70, hand: Hand.open)),
  ]),
  Fig('sentadilla-salto', 'Freehand Jump Squat|Rocket Jump', key: .55,
      m: 'quadriceps;glutes,calves', poses: [
    sqLow.copy(hip: const V(-.24, .52, 0), lean: 38, arm: const Arm(28, 170, 14, hand: Hand.open)),
    const Pose(hip: V(0, .97, 0), lean: 6, arm: Arm(110, 20, 20, hand: Hand.open), leg: Leg.foot(V(0, 0, .16), heel: 35)),
    const Pose(hip: V(0, 1.24, 0), lean: 0, arm: Arm(168, 40, 8, hand: Hand.open), leg: Leg(4, 40, 10, ankle: 140)),
  ]),
  Fig('sentadilla-salto-barra', 'Weighted Jump Squat', key: 1,
      m: 'quadriceps;glutes,calves', poses: [
    sqLow.copy(hip: const V(-.21, .60, 0), lean: 32),
    sqTop.copy(hip: const V(0, .98, 0), leg: const Leg.foot(V(0, 0, .19), out: 15, heel: 30)),
    sqTop.copy(hip: const V(0, 1.16, 0), leg: const Leg(3, 60, 10, ankle: 138)),
  ], props: (s, b, t) => bar(s, b)),
  Fig('sentadilla-mancuernas', 'Dumbbell Squat|Dumbbell Squat To A Bench',
      m: 'quadriceps;glutes,hamstrings', poses: [sqTop.copy(arm: hang), sqLow.copy(hip: const V(-.24, .48, 0), lean: 34, arm: hang)], props: (s, b, t) => dbs(s, b)),
  Fig('sentadilla-copa', 'Goblet Squat',
      m: 'quadriceps;glutes,abdominals', poses: [sqTop.copy(arm: goblet), sqLow.copy(hip: const V(-.20, .45, 0), lean: 26, nod: -16, arm: goblet, leg: const Leg.foot(V(0, 0, .23), out: 30))],
      props: (s, b, t) => kettlebell(s, b.mid + b.chest.y * .035, const V(0, 0, 1), -b.chest.y)),
  Fig('sentadilla-plie', 'Plie Dumbbell Squat', az: 66,
      m: 'quadriceps,adductors;glutes', poses: [
    const Pose(hip: V(0, .88, 0), lean: 2, arm: Arm.to(V(.09, .74, .035), pole: V(-.4, 0, 1), thumb: V(.9, 0, -.4)), leg: Leg.foot(V(0, 0, .38), out: 50)),
    const Pose(hip: V(-.07, .52, 0), lean: 12, nod: -6, arm: Arm.to(V(.10, .38, .035), pole: V(-.4, 0, 1), thumb: V(.9, 0, -.4)), leg: Leg.foot(V(0, 0, .38), out: 50)),
  ], props: (s, b, t) => dumbbell(s, b.mid - up * .05, up, r: .06)),
  Fig('sentadilla-frontal-pesas', 'Front Squats With Two Kettlebells',
      m: 'quadriceps;glutes,shoulders', poses: [
    sqTop.copy(lean: 0, arm: const Arm(22, 35, 138, rot: -20, sup: 10)),
    sqLow.copy(hip: const V(-.18, .46, 0), lean: 22, nod: -14, arm: const Arm(30, 35, 138, rot: -20, sup: 10)),
  ], props: (s, b, t) => kbs(s, b, rack: true)),
  Fig('sentadilla-pesa-arriba', 'One-Arm Overhead Kettlebell Squats',
      m: 'quadriceps;shoulders,glutes', poses: [
    sqTop.copy(lean: 0, arm: const Arm(172, 60, 4, sup: -60), armL: const Arm(60, 90, 10, hand: Hand.open)),
    sqLow.copy(hip: const V(-.18, .46, 0), lean: 20, nod: -12, arm: const Arm(158, 170, 4, sup: -60), armL: const Arm(80, 80, 10, hand: Hand.open)),
  ], props: (s, b, t) => kbs(s, b, only: 1, rack: true)),
  Fig('sentadilla-pistola', 'Kettlebell Pistol Squat|Smith Machine Pistol Squat', az: 30,
      m: 'quadriceps;glutes,hamstrings', poses: [
    sqTop.copy(lean: 4, arm: goblet, leg: const Leg(28, 0, 10, ankle: 95), legL: const Leg.foot(V(0, 0, .05), out: 6)),
    sqLow.copy(hip: const V(-.16, .32, 0), lean: 38, arm: goblet, leg: const Leg(118, 0, 4, ankle: 92), legL: const Leg.foot(V(0, 0, .05), out: 6)),
  ], props: (s, b, t) => kettlebell(s, b.mid + b.chest.y * .035, const V(0, 0, 1), -b.chest.y)),
];
