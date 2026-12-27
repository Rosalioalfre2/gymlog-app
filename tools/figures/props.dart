// Equipo de gimnasio: barra, mancuernas, bancos, poleas, máquinas…
import 'dart:math' as math;
import 'sdf.dart';
import 'body.dart';

const _wx = V(1, 0, 0), _wz = V(0, 0, 1);
const world = F(V(0, 0, 0), _wx, up, _wz);
F tiltF(V o, double deg) => world.at(o).rot(_wz, deg); // +deg levanta el extremo +x

/// Barra con discos, centrada en las manos (o en [at]).
void bar(Scene s, Body b, {double r = .165, double half = .66, V? at, V? axis, bool small = false}) {
  final c = at ?? b.mid, ax = (axis ?? b.barAxis).unit;
  s.prop(() {
    s.cyl(c - ax * half, c + ax * half, .0135);
    for (final k in const [-1.0, 1.0]) {
      final p = c + ax * (k * (half - .115));
      s.cyl(p - ax * .021, p + ax * .021, r, rd: .010, m: Mats.iron);
      s.cyl(p - ax * .024, p + ax * .024, r * .30, rd: .004, m: Mats.steel);
      if (!small) s.cyl(p + ax * (k * .026), p + ax * (k * .054), r * .72, rd: .008, m: Mats.iron);
      s.cyl(p + ax * (k * .040), c + ax * (k * half), .023, m: Mats.steel);
    }
  });
}

/// Barra Z.
void ezBar(Scene s, Body b, {double r = .105, double half = .46}) {
  final c = b.mid, ax = b.barAxis;
  final q = up.perp(ax, _wx);
  V p(double l, double h) => c + ax * l + q * h;
  s.prop(() {
    final xs = [-half, -.24, -.17, -.09, 0.0, .09, .17, .24, half], ys = [0.0, 0.0, .022, -.012, .012, -.012, .022, 0.0, 0.0];
    for (var i = 0; i < xs.length - 1; i++) {
      s.cone(p(xs[i], ys[i]), p(xs[i + 1], ys[i + 1]), .0125, .0125, m: Mats.steel);
    }
    for (final k in const [-1.0, 1.0]) {
      final e = c + ax * (k * (half - .085));
      s.cyl(e - ax * .020, e + ax * .020, r, rd: .010, m: Mats.iron);
      s.cyl(e - ax * .023, e + ax * .023, r * .35, m: Mats.steel);
    }
  });
}

void dumbbell(Scene s, V c, V axis, {double r = .050}) {
  final a = axis.unit;
  s.prop(() {
    s.cyl(c - a * .07, c + a * .07, .0145, m: Mats.steel);
    for (final k in const [-1.0, 1.0]) {
      s.cyl(c + a * (k * .058), c + a * (k * .112), r, rd: .012, m: Mats.iron);
      s.cyl(c + a * (k * .100), c + a * (k * .117), r * .45, rd: .004, m: Mats.steel);
    }
  });
}

void dbs(Scene s, Body b, {double r = .050, int? only}) {
  for (final k in only == null ? const [1, -1] : [only]) {
    dumbbell(s, b.grip[k]!.c, b.grip[k]!.axis, r: r);
  }
}

/// Pesa rusa: asa en la mano, cuerpo hacia [dir].
void kettlebell(Scene s, V c, V axis, V dir, {double r = .080}) {
  final a = axis.unit, d = dir.perp(a, const V(0, -1, 0));
  s.prop(() {
    s.cone(c - a * .038, c + a * .038, .0135, .0135, k: .01, m: Mats.steel);
    for (final k in const [-1.0, 1.0]) {
      s.cone(c + a * (k * .038), c + a * (k * .052) + d * .075, .0135, .015, k: .01, m: Mats.steel);
    }
    s.ball(c + d * (.058 + r), r, k: .015, m: Mats.iron);
    s.cyl(c + d * (.058 + r * 1.70), c + d * (.058 + r * 1.98), r * .62, k: .02, m: Mats.iron);
  });
}

void kbs(Scene s, Body b, {V dir = const V(0, -1, 0), int? only, bool rack = false, double r = .080}) {
  for (final k in only == null ? const [1, -1] : [only]) {
    final g = b.grip[k]!;
    // en rack o arriba la pesa descansa sobre el dorso del antebrazo
    kettlebell(s, g.c, g.axis, rack ? g.dir * -.55 - g.palm * .85 : dir, r: r);
  }
}

void plate(Scene s, V c, V axis, {double r = .19}) {
  final a = axis.unit;
  s.prop(() {
    s.cyl(c - a * .019, c + a * .019, r, rd: .010, m: Mats.iron);
    s.torus(c, a, r * .80, .016, k: .01, m: Mats.iron);
    s.cyl(c - a * .024, c + a * .024, r * .20, rd: .004, m: Mats.steel);
  });
}

void ballAt(Scene s, V c, double r, {int m = Mats.soft}) => s.prop(() => s.ball(c, r, m: m));

void box(Scene s, V c, double hx, double hy, double hz, {double r = .012, int m = Mats.pad, double deg = 0}) => s.prop(() => s.box(tiltF(c, deg), hx, hy, hz, r, m: m));
void rod(Scene s, V a, V b, double r, {int m = Mats.frame}) => s.prop(() => s.cone(a, b, r, r, m: m));

/// Banco plano: acolchado de [x0] a [x1] con la superficie a [y].
void bench(Scene s, {double x0 = -.62, double x1 = .56, double y = .44, double hz = .14}) => s.prop(() {
      final c = (x0 + x1) / 2;
      s.box(world.at(V(c, y - .038, 0)), (x1 - x0) / 2, .038, hz, .026);
      s.box(world.at(V(c, y - .092, 0)), (x1 - x0) / 2 - .06, .018, .035, .008, m: Mats.frame);
      for (final x in [x0 + .14, x1 - .14]) {
        s.box(world.at(V(x, (y - .10) / 2, 0)), .024, (y - .10) / 2, .030, .008, m: Mats.frame);
        s.box(world.at(V(x, .020, 0)), .026, .020, .20, .010, m: Mats.frame);
      }
    });

/// Banco con respaldo a [deg]°: el asiento termina en [seat] (borde de la cadera), a la altura y.
void inclineBench(Scene s, V seat, double deg, {double len = .86, double seatLen = .34, double hz = .14, bool flip = false}) => s.prop(() {
      final k = flip ? -1.0 : 1.0;
      final a = deg * math.pi / 180;
      final dir = V(-math.cos(a) * k, math.sin(a), 0), n = V(math.sin(a) * k, math.cos(a), 0);
      final bc = seat + dir * (len / 2 + .02) - n * .038;
      s.box(F(bc, dir, n, _wz), len / 2, .038, hz, .026);
      s.box(F(bc - n * .052, dir, n, _wz), len / 2 - .07, .016, .034, .008, m: Mats.frame);
      final sc = seat + V(seatLen / 2 * k, -.038, 0);
      if (seatLen > 0) s.box(world.at(sc).rot(_wz, 6 * k), seatLen / 2, .038, hz, .026);
      final base = V(seat.x, .03, 0);
      s.cone(seat + V(.10 * k, -.08, 0), base + V(.14 * k, 0, 0), .022, .022, m: Mats.frame);
      s.cone(seat + dir * (len * .62) - n * .08, V(seat.x + dir.x * len * .72, .03, 0), .022, .022, m: Mats.frame);
      s.box(world.at(V(seat.x + dir.x * len * .36, .022, 0)), len * .36 * dir.x.abs() + .22, .020, .030, .010, m: Mats.frame);
      for (final x in [seat.x + .20 * k, seat.x + dir.x * len * .72]) {
        s.box(world.at(V(x, .022, 0)), .026, .020, .20, .010, m: Mats.frame);
      }
    });

/// Colchoneta.
void floorMat(Scene s, {double x0 = -.9, double x1 = .9, double hz = .34}) => s.prop(() => s.box(world.at(V((x0 + x1) / 2, .004, 0)), (x1 - x0) / 2, .008, hz, .006, m: Mats.mat));

void cable(Scene s, V a, V b, {double r = .0065, int m = Mats.steel}) => s.prop(() => s.cone(a, b, r, r, m: m));

/// Torre de polea en (x, z) con la polea a la altura [y]; el cable va hasta [to].
void tower(Scene s, V pulley, V? to, {double h = 2.05, double back = .13, double lift = 0, V? face}) {
  final dir = face ?? (to == null ? _wx * -1.0 : V(to.x - pulley.x, 0, to.z - pulley.z).unit);
  final base = pulley - dir * back;
  final side = dir.cross(up);
  // la columna puede salirse del cuadro: importa que se vea la polea y el cuerpo grande
  s.offFrame(() => s.prop(() {
    for (final k in const [-1.0, 1.0]) {
      final p = V(base.x, 0, base.z) + side * (k * .105);
      s.box(F(p + up * (h / 2), dir, up, side), .024, h / 2, .020, .008, m: Mats.frame);
    }
    s.box(F(V(base.x, h, base.z), dir, up, side), .030, .030, .130, .010, m: Mats.frame);
    s.box(F(V(base.x, .025, base.z), dir, up, side), .15, .025, .150, .010, m: Mats.frame);
    // pila de pesas
    for (var i = 0; i < 7; i++) {
      s.box(F(V(base.x, .10 + .062 * i + (i > 3 ? lift : 0), base.z), dir, up, side), .036, .028, .080, .006, m: Mats.iron);
    }
  }));
  s.prop(() {
    s.cone(V(base.x, math.min(h, pulley.y), base.z), pulley, .018, .018, m: Mats.frame);
    s.cyl(pulley - side * .014, pulley + side * .014, .042, m: Mats.steel);
  });
  if (to != null) cable(s, pulley, to);
}

/// Agarres para polea.
void handleBar(Scene s, Body b, {double half = .26, V? from}) => s.prop(() {
      final c = b.mid, a = b.barAxis;
      s.cyl(c - a * half, c + a * half, .0145, m: Mats.steel);
      if (from != null) s.cone(c, c + (from - c).unit * .06, .012, .010, m: Mats.steel);
    });
void stirrup(Scene s, Grip g, V from) => s.prop(() {
      final d = (from - g.c).unit;
      final a = g.axis;
      s.cone(g.c - a * .060, g.c + a * .060, .0145, .0145, m: Mats.grip);
      s.cone(g.c - a * .060, g.c + d * .115, .007, .007, m: Mats.steel);
      s.cone(g.c + a * .060, g.c + d * .115, .007, .007, m: Mats.steel);
    });
void ropeGrip(Scene s, Body b, V knot) => s.prop(() {
      for (final k in const [1, -1]) {
        final g = b.grip[k]!;
        final e = g.axis.dot(knot - g.c) > 0 ? g.axis : -g.axis;
        s.cone(knot, g.c + e * .05, .013, .015, k: .01, m: Mats.soft);
        s.cone(g.c + e * .05, g.c - e * .07, .015, .015, k: .01, m: Mats.soft);
        s.ball(g.c - e * .078, .022, k: .01, m: Mats.soft);
      }
    });

/// Barra de dominadas a la altura [y].
void pullBar(Scene s, {double x = 0, double y = 2.25, double half = .62, bool posts = true}) => s.prop(() {
      s.cyl(V(x, y, -half), V(x, y, half), .0165, m: Mats.steel);
      if (posts) {
        for (final k in const [-1.0, 1.0]) {
          s.box(world.at(V(x, y / 2 + .02, k * half)), .026, y / 2 + .02, .022, .008, m: Mats.frame);
          s.box(world.at(V(x, .02, k * half)), .24, .02, .03, .010, m: Mats.frame);
        }
      }
    });

void wall(Scene s, double x, {double h = 2.1, double hz = .62}) => s.prop(() => s.box(world.at(V(x, h / 2, 0)), .03, h / 2, hz, .008, m: Mats.wall));

/// Banda o cuerda entre dos puntos.
void band(Scene s, V a, V b, {double r = .010}) => s.prop(() => s.cone(a, b, r, r, m: Mats.soft));

/// Rieles de máquina Smith a los lados.
void smith(Scene s, {double x = 0, double h = 2.05, double z = .74}) => s.offFrame(() => s.prop(() {
      for (final k in const [-1.0, 1.0]) {
        s.box(world.at(V(x, h / 2, k * z)), .024, h / 2, .024, .008, m: Mats.frame);
        s.box(world.at(V(x, .022, k * z)), .34, .022, .034, .010, m: Mats.frame);
      }
      s.box(world.at(V(x, h, 0)), .024, .024, z, .008, m: Mats.frame);
    }));

/// Asiento de máquina: base, respaldo inclinado [back]° desde la vertical y poste.
void seat(Scene s, {double x = 0, double y = .44, double back = 8, double len = .20, double h = .60, bool rest = true, double hz = .17}) => s.prop(() {
      s.box(world.at(V(x + .05, y - .04, 0)), len, .04, hz, .026);
      s.box(world.at(V(x + .02, (y - .08) / 2, 0)), .032, (y - .08) / 2, .040, .008, m: Mats.frame);
      s.box(world.at(V(x + .02, .022, 0)), .26, .022, .040, .010, m: Mats.frame);
      s.box(world.at(V(x - .18, .022, 0)), .030, .022, .22, .010, m: Mats.frame);
      if (rest) {
        final f = world.at(V(x - .135, y + .02, 0)).rot(_wz, back);
        s.box(F(f.p(-.035, h / 2, 0), f.x, f.y, f.z), .036, h / 2, hz * .85, .026);
        s.cone(f.p(-.09, h * .7, 0), V(x - .20, .04, 0), .022, .022, m: Mats.frame);
      }
    });

/// Rodillo acolchado a lo ancho.
void roller(Scene s, V c, {double half = .22, double r = .045}) => s.prop(() => s.cyl(c - _wz * half, c + _wz * half, r, rd: .018, m: Mats.pad));

/// Pila de pesas de una máquina con [n] placas levantadas [lift].
void stack(Scene s, V base, {double h = 1.45, double lift = 0}) => s.prop(() {
      for (final k in const [-1.0, 1.0]) {
        s.cone(base + V(0, .04, k * .11), base + V(0, h, k * .11), .014, .014, m: Mats.steel);
      }
      s.box(world.at(base + V(0, h, 0)), .05, .025, .16, .010, m: Mats.frame);
      s.box(world.at(base + V(0, .025, 0)), .10, .025, .17, .010, m: Mats.frame);
      for (var i = 0; i < 10; i++) {
        s.box(world.at(base + V(0, .085 + .062 * i + (i > 4 ? lift : 0), 0)), .075, .028, .145, .006, m: Mats.iron);
      }
    });

/// Cono de entrenamiento y valla.
void trafficCone(Scene s, V p) => s.prop(() {
      s.cone(p + up * .02, p + up * .26, .085, .020, m: Mats.soft);
      s.box(world.at(p + up * .010), .12, .010, .12, .008, m: Mats.soft);
    });
void hurdle(Scene s, double x, {double h = .34, double hz = .42}) => s.prop(() {
      s.cone(V(x, h, -hz), V(x, h, hz), .014, .014, m: Mats.soft);
      for (final k in const [-1.0, 1.0]) {
        s.cone(V(x, .02, k * hz), V(x, h, k * hz), .012, .012, m: Mats.frame);
        s.cone(V(x - .12, .012, k * hz), V(x + .12, .012, k * hz), .014, .014, m: Mats.frame);
      }
    });

/// Poste fijo para sujetar bandas.
void post(Scene s, double x, {double z = 0, double h = 1.1}) => s.prop(() {
      s.box(world.at(V(x, h / 2, z)), .030, h / 2, .030, .010, m: Mats.frame);
      s.box(world.at(V(x, .02, z)), .16, .02, .16, .012, m: Mats.frame);
    });

/// Tobillera con banda o cable hasta [to].
void ankleStrap(Scene s, Limb l, V to, {bool steel = false}) {
  final d = (l.c - l.b).unit, c = l.c - d * .035;
  s.prop(() => s.cyl(c - d * .028, c + d * .028, .043, rd: .012, m: steel ? Mats.grip : Mats.soft));
  steel ? cable(s, c, to) : band(s, c, to);
}

/// Trineo con discos.
void sled(Scene s, double x, {bool posts = true}) {
  s.prop(() {
    for (final k in const [-1.0, 1.0]) {
      s.box(world.at(V(x, .035, k * .24)), .40, .035, .030, .020, m: Mats.frame);
      if (posts) s.cone(V(x - .30, .06, k * .24), V(x - .34, .98, k * .22), .020, .020, m: Mats.frame);
    }
    for (final dx in const [-.28, .0, .26]) {
      s.box(world.at(V(x + dx, .07, 0)), .030, .020, .24, .008, m: Mats.frame);
    }
    s.cone(V(x + .06, .07, 0), V(x + .06, .44, 0), .022, .022, m: Mats.steel);
  });
  for (var i = 0; i < 3; i++) {
    s.prop(() => s.cyl(V(x + .06, .10 + .062 * i, 0), V(x + .06, .152 + .062 * i, 0), .20, rd: .01, m: Mats.iron));
  }
}

/// Agua translúcida hasta la altura [y].
void water(Scene s, double y, {double x0 = -1.1, double x1 = 1.1, double hz = .55, double y0 = .02}) {
  s.water = (V(x0, y0, -hz), V(x1, y, hz));
  for (final x in [x0, x1]) {
    for (final z in [-hz, hz]) {
      s.fitPts.addAll([(V(x, y0, z), 0.0), (V(x, y, z), 0.0)]);
    }
  }
}

/// Cadena de eslabones entre dos puntos.
void chain(Scene s, V a, V b) => s.prop(() {
      final n = ((b - a).len / .042).ceil(), d = (b - a).unit, q = up.perp(d, _wx), w = d.cross(q);
      for (var i = 0; i < n; i++) {
        s.torus(V.lerp(a, b, (i + .5) / n), i.isEven ? q : w, .018, .0065, m: Mats.steel);
      }
    });

/// Banco declinado para cadera en [hip] con el tronco a [lean]°, y rodillos para las piernas.
void declineBench(Scene s, V hip, double lean, {double len = .46}) {
  final a = lean * math.pi / 180, dir = V(math.sin(a), math.cos(a), 0), n = V(dir.y, -dir.x, 0);
  s.prop(() {
    final c = hip + dir * (len - .12) - n * .138;
    s.box(F(c, dir, n, _wz), len, .038, .14, .026);
    s.box(F(c - n * .054, dir, n, _wz), len - .06, .016, .034, .008, m: Mats.frame);
    for (final q in [len * .70, -len * .72]) {
      final p = c + dir * q - n * .07;
      s.cone(p, V(p.x, .03, 0), .024, .024, m: Mats.frame);
      s.box(world.at(V(p.x, .020, 0)), .026, .020, .20, .010, m: Mats.frame);
    }
    final e = c - dir * (len * .72) - n * .07;
    s.cone(e, V(.52, .42, 0), .022, .022, m: Mats.frame);
  });
  roller(s, const V(.335, .745, 0), half: .20, r: .050);
  roller(s, const V(.556, .500, 0), half: .20, r: .045);
  rod(s, const V(.335, .745, 0), const V(.47, .40, 0), .020);
  rod(s, const V(.556, .500, 0), const V(.47, .40, 0), .020);
}

/// Barras paralelas a la altura [y].
void dipBars(Scene s, {double y = 1.15, double z = .27, double x0 = -.42, double x1 = .42}) => s.prop(() {
      for (final k in const [-1.0, 1.0]) {
        s.cone(V(x0, y, z * k), V(x1, y, z * k), .0165, .0165, m: Mats.steel);
        for (final x in [x0 + .05, x1 - .05]) {
          s.cone(V(x, .03, z * k), V(x, y, z * k), .020, .020, m: Mats.frame);
        }
        s.box(world.at(V((x0 + x1) / 2, .022, z * k)), (x1 - x0) / 2 + .08, .022, .032, .010, m: Mats.frame);
      }
    });

/// Correa con asa o anilla que baja desde [top] hasta el agarre.
void strap(Scene s, Grip g, V top, {bool ring = false}) {
  final d = (top - g.c).unit;
  band(s, top, g.c + d * (ring ? .11 : .10), r: .008);
  s.prop(() {
    if (ring) {
      final n = g.axis.cross(d).unit;
      s.torus(g.c + d * .095, n, .095, .013, m: Mats.wood);
    } else {
      s.cone(g.c - g.axis * .060, g.c + g.axis * .060, .0145, .0145, m: Mats.grip);
      for (final k in const [-1.0, 1.0]) {
        s.cone(g.c + g.axis * (.060 * k), g.c + d * .10, .006, .006, m: Mats.soft);
      }
    }
  });
}

/// Brazo de máquina con discos: del pivote [p] al agarre.
void lever(Scene s, Grip g, V p, {double r = .13, bool disc = true, double z = .06}) => s.prop(() {
      s.cone(g.c - g.axis * .065, g.c + g.axis * .065, .0155, .0155, m: Mats.grip);
      final side = V(0, 0, g.c.z.sign * z), e = g.c + side;
      s.cone(g.c + g.axis * (.065 * (g.axis.z * g.c.z > 0 ? 1 : -1)), e, .015, .015, k: .01, m: Mats.frame);
      s.cone(e, p, .019, .022, k: .01, m: Mats.frame);
      if (disc) {
        final q = V.lerp(p, e, .42), o = V(0, 0, g.c.z.sign);
        s.cyl(q + o * .02, q + o * .07, r, rd: .01, m: Mats.iron);
        s.cyl(q, q + o * .11, .018, m: Mats.steel);
      }
    });
