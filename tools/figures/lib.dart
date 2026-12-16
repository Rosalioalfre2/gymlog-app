// Biblioteca de figuras de ejercicios (vista lateral, SVG animado SMIL).
// Cada figura es una función pose(t); las cargas (barra, mancuerna, polea…) se dibujan aparte.
import 'dart:math' as math;

typedef P = (double, double);
typedef Attrs = Map<String, Object>;

const body = '#F2F5F7', dim = '#8A949E', lime = '#C6F432', gray = '#3A4452', bg = '#14191F';
const steps = 16; // fotogramas por mitad del ciclo

P add(P a, P b) => (a.$1 + b.$1, a.$2 + b.$2);
P sub(P a, P b) => (a.$1 - b.$1, a.$2 - b.$2);
P mul(P a, double k) => (a.$1 * k, a.$2 * k);
double len(P a) => math.sqrt(a.$1 * a.$1 + a.$2 * a.$2);
P unit(P a) => mul(a, 1 / len(a));
P polar(double deg, double r) => (r * math.sin(deg * math.pi / 180), r * math.cos(deg * math.pi / 180)); // 0° = abajo
double lerp(double a, double b, double t) => a + (b - a) * t;
P lerpP(P a, P b, double t) => (lerp(a.$1, b.$1, t), lerp(a.$2, b.$2, t));

/// Cinemática inversa de 2 huesos: rodilla/codo entre [a] y [target].
/// [side] = +1 o -1 elige hacia qué lado se dobla.
P ik(P a, P target, double l1, double l2, double side) {
  final d = sub(target, a);
  final dist = math.min(len(d), l1 + l2 - 0.01);
  final x = (l1 * l1 - l2 * l2 + dist * dist) / (2 * dist);
  final h = math.sqrt(math.max(0, l1 * l1 - x * x));
  final u = unit(d);
  final n = (-u.$2 * side, u.$1 * side);
  return add(add(a, mul(u, x)), mul(n, h));
}

class El {
  El(this.tag, this.fn);
  final String tag;
  final Attrs Function(double t) fn;
}

class Exercise {
  Exercise(this.id, this.name, this.els, {this.loop = false});
  final String id, name;
  final List<El> els;
  final bool loop; // true: t es una fase cíclica 0..1 (caminar, pedalear); false: va y vuelve
}

El bone(P Function(double) a, P Function(double) b, {String c = body, double w = 9}) => El('line', (t) {
      final p = a(t), q = b(t);
      return {'x1': p.$1, 'y1': p.$2, 'x2': q.$1, 'y2': q.$2, 'stroke': c, 'stroke-width': w, 'stroke-linecap': 'round'};
    });
El head(P Function(double) c) => El('circle', (t) => {'cx': c(t).$1, 'cy': c(t).$2, 'r': 11, 'fill': body});
El line(P a, P b, {String c = gray, double w = 4}) =>
    El('line', (_) => {'x1': a.$1, 'y1': a.$2, 'x2': b.$1, 'y2': b.$2, 'stroke': c, 'stroke-width': w, 'stroke-linecap': 'round'});
El rect(double x, double y, double w, double h, {String c = gray, double r = 3}) =>
    El('rect', (_) => {'x': x, 'y': y, 'width': w, 'height': h, 'rx': r, 'fill': c});
El dot(P Function(double) c, double r, String col) =>
    El('circle', (t) => {'cx': c(t).$1, 'cy': c(t).$2, 'r': r, 'fill': col});

// ---------- prensa de piernas (máquina) ----------
Exercise legPress() {
  const hip = (56.0, 146.0);
  final dir = unit((0.78, -0.62));
  final up = (-dir.$2, dir.$1) == (0.0, 0.0) ? dir : (dir.$2, -dir.$1); // perpendicular
  P ankle(double t) => add(hip, mul(dir, lerp(64, 96, t)));
  P knee(double t) => ik(hip, ankle(t), 50, 50, -1);
  P sh = (26.0, 116.0);
  return Exercise('prensa', 'Prensa de piernas', [
    line((20, 178), (180, 178), w: 3),
    // asiento reclinado y riel
    line((30, 150), (74, 150), w: 8), line((26, 116), (40, 156), w: 8),
    line(add(hip, mul(dir, 40)), add(hip, mul(dir, 112)), c: gray, w: 5),
    line((70, 156), (112, 178), w: 4),
    // pila de pesas
    El('rect', (t) => {'x': 156.0, 'y': lerp(70, 40, t), 'width': 18, 'height': 70, 'rx': 3, 'fill': gray}),
    // plataforma (lima) se desliza por el riel
    El('line', (t) {
      final a = ankle(t);
      final p = add(a, mul(up, 28)), q = add(a, mul(up, -28));
      return {'x1': p.$1, 'y1': p.$2, 'x2': q.$1, 'y2': q.$2, 'stroke': lime, 'stroke-width': 7, 'stroke-linecap': 'round'};
    }),
    bone((t) => sh, (t) => hip), bone((t) => hip, knee), bone(knee, ankle),
    head((t) => (16, 104)),
    bone((t) => sh, (t) => (46, 128), w: 6),
  ]);
}

// ---------- jalón al pecho (máquina de polea) ----------
Exercise latPulldown() {
  const hip = (96.0, 142.0), sh = (96.0, 94.0), knee = (136.0, 138.0), ankle = (138.0, 176.0);
  P hand(double t) => (118, lerp(26, 80, t));
  P elbow(double t) => ik(sh, hand(t), 34, 34, 1);
  return Exercise('jalon', 'Jalón al pecho', [
    line((20, 178), (180, 178), w: 3),
    rect(76, 144, 40, 8), rect(120, 126, 24, 6), // asiento y rodillera
    line((118, 8), (118, 8), w: 1),
    El('circle', (_) => {'cx': 118.0, 'cy': 10.0, 'r': 7.0, 'fill': gray}),
    El('rect', (t) => {'x': 160.0, 'y': lerp(40, 10, t), 'width': 18, 'height': 70, 'rx': 3, 'fill': gray}),
    El('line', (t) => {'x1': 125.0, 'y1': 10.0, 'x2': 169.0, 'y2': lerp(40, 10, t), 'stroke': gray, 'stroke-width': 2}),
    El('line', (t) => {'x1': 118.0, 'y1': 10.0, 'x2': 118.0, 'y2': hand(t).$2, 'stroke': dim, 'stroke-width': 2}),
    bone((t) => hip, (t) => sh), bone((t) => hip, (t) => knee), bone((t) => knee, (t) => ankle), bone((t) => ankle, (t) => (152, 176)),
    head((t) => (96, 72)),
    bone((t) => sh, elbow, w: 7), bone(elbow, hand, w: 7),
    El('line', (t) => {'x1': 104.0, 'y1': hand(t).$2, 'x2': 138.0, 'y2': hand(t).$2, 'stroke': lime, 'stroke-width': 5, 'stroke-linecap': 'round'}),
  ]);
}

// ---------- helpers de figura ----------
const floorY = 176.0;
El floorLine() => line((20, 178), (180, 178), w: 3);
double sinp(double t) => math.sin(2 * math.pi * t);
double cosp(double t) => math.cos(2 * math.pi * t);

/// Figura de pie caminando/corriendo. [stride] = zancada, [lift] = altura del paso, [lean] = inclinación del torso.
Exercise gait(String id, String name, {required double stride, required double lift, required double lean, required double armBend, double bounce = 0}) {
  P hip(double t) => (100, 98 - bounce * (cosp(2 * t)).abs());
  P up(double t) => polar(180 - lean, 1);
  P neck(double t) => add(hip(t), mul(up(t), 46));
  P sh(double t) => add(hip(t), mul(up(t), 42));
  P hd(double t) => add(neck(t), mul(up(t), 17));
  P ankle(double t, double ph) => (100 + stride * cosp(t + ph), floorY - lift * math.max(0, -sinp(t + ph)));
  P knee(double t, double ph) => ik(hip(t), ankle(t, ph), 46, 46, -1);
  double swing(double t, double ph) => -sinp(t + ph) * 38; // brazo opuesto a la pierna
  P elbow(double t, double ph) => add(sh(t), polar(swing(t, ph), 30));
  P hand(double t, double ph) => add(elbow(t, ph), polar(swing(t, ph) + armBend, 28));
  return Exercise(id, name, [
    floorLine(),
    bone(hip, (t) => neck(t)),
    for (final ph in [0.5, 0.0]) ...[
      bone((t) => hip(t), (t) => knee(t, ph), c: ph == 0 ? body : dim),
      bone((t) => knee(t, ph), (t) => ankle(t, ph), c: ph == 0 ? body : dim),
      bone((t) => ankle(t, ph), (t) => add(ankle(t, ph), (13, 0)), c: ph == 0 ? body : dim),
      bone((t) => sh(t), (t) => elbow(t, ph + 0.5), w: 7, c: ph == 0 ? body : dim),
      bone((t) => elbow(t, ph + 0.5), (t) => hand(t, ph + 0.5), w: 7, c: ph == 0 ? body : dim),
    ],
    head(hd),
  ], loop: true);
}

// ---------- bicicleta ----------
Exercise bike() {
  const crank = (96.0, 150.0), seat = (80.0, 100.0), bar = (140.0, 96.0);
  const hip = (84.0, 94.0), sh = (112.0, 66.0), hand = (136.0, 92.0);
  P pedal(double t, double ph) => add(crank, polar(90 + 360 * (t + ph), 17));
  P ankle(double t, double ph) => add(pedal(t, ph), (0, -3));
  P knee(double t, double ph) => ik(hip, ankle(t, ph), 44, 44, -1);
  El spokes(double cx, double r) => El('line', (t) => {'x1': cx, 'y1': 150.0, 'x2': cx + r * sinp(t), 'y2': 150 + r * cosp(t), 'stroke': dim, 'stroke-width': 2});
  return Exercise('bicicleta', 'Bicicleta', [
    floorLine(),
    El('circle', (_) => {'cx': 48.0, 'cy': 150.0, 'r': 27.0, 'fill': 'none', 'stroke': gray, 'stroke-width': 4}),
    El('circle', (_) => {'cx': 148.0, 'cy': 150.0, 'r': 27.0, 'fill': 'none', 'stroke': gray, 'stroke-width': 4}),
    spokes(48, 24), spokes(148, 24),
    line((48, 150), (80, 108), c: lime, w: 4), line((80, 108), (96, 150), c: lime, w: 4), line((80, 108), (136, 98), c: lime, w: 4),
    line((136, 98), (148, 150), c: lime, w: 4), line((96, 150), (48, 150), c: lime, w: 4), line((136, 98), (bar.$1 + 2, bar.$2 - 4), c: lime, w: 4),
    line((seat.$1 - 8, seat.$2), (seat.$1 + 8, seat.$2), c: gray, w: 5), line((seat.$1, seat.$2), (80, 108), c: gray, w: 3),
    for (final ph in [0.5, 0.0]) ...[
      bone((t) => hip, (t) => knee(t, ph), c: ph == 0 ? body : dim),
      bone((t) => knee(t, ph), (t) => ankle(t, ph), c: ph == 0 ? body : dim),
      El('line', (t) => {'x1': crank.$1, 'y1': crank.$2, 'x2': pedal(t, ph).$1, 'y2': pedal(t, ph).$2, 'stroke': gray, 'stroke-width': 3, 'stroke-linecap': 'round'}),
    ],
    bone((t) => hip, (t) => sh), bone((t) => sh, (t) => hand, w: 7),
    head((t) => (120, 48)),
  ], loop: true);
}

// ---------- natación (crol, vista lateral) ----------
Exercise swim() {
  const sh = (66.0, 112.0), hip = (130.0, 116.0);
  P hand(double t) => add(sh, (44 * cosp(t), 44 * sinp(t)));
  P elbow(double t) => ik(sh, hand(t), 24, 26, sinp(t) > 0 ? 1 : -1);
  P ankle(double t, double ph) => (176, 116 + 12 * sinp(t + ph));
  P knee(double t, double ph) => ik(hip, ankle(t, ph), 24, 24, 1);
  return Exercise('natacion', 'Natación', [
    El('rect', (_) => {'x': 14.0, 'y': 122.0, 'width': 172.0, 'height': 58.0, 'rx': 6.0, 'fill': '#1F3F66', 'opacity': 0.35}),
    line((14, 122), (186, 122), c: '#5AA8FA', w: 2),
    bone((t) => sh, (t) => hip),
    for (final ph in [0.5, 0.0]) ...[
      bone((t) => hip, (t) => knee(t, ph), c: ph == 0 ? body : dim),
      bone((t) => knee(t, ph), (t) => ankle(t, ph), c: ph == 0 ? body : dim),
    ],
    head((t) => (46, 108)),
    bone((t) => sh, elbow, w: 7), bone(elbow, hand, w: 7),
  ], loop: true);
}

// ---------- saltar la cuerda ----------
Exercise rope() {
  P jump(double t) => (0, -12 * sinp(t).abs());
  P hip(double t) => add((100, 100), jump(t));
  P hand(double t) => add((118, 112), jump(t));
  return Exercise('cuerda', 'Saltar la cuerda', [
    floorLine(),
    bone(hip, (t) => add(hip(t), (0, -46))), head((t) => add(hip(t), (0, -64))),
    bone((t) => add(hip(t), (0, -42)), (t) => add((108, 100), jump(t)), w: 7), bone((t) => add((108, 100), jump(t)), hand, w: 7),
    bone(hip, (t) => add((104, 138), jump(t))), bone((t) => add((104, 138), jump(t)), (t) => add((100, 176), jump(t) * 0.6)),
    bone((t) => add((100, 176), jump(t) * 0.6), (t) => add((113, 176), jump(t) * 0.6)),
    El('path', (t) {
      final h = hand(t);
      final r = (h.$1 - 6, 110 + 76 * sinp(t));
      final m = (h.$2 + r.$2) / 2;
      return {'d': 'M${fmt(h.$1)} ${fmt(h.$2)} Q${fmt(h.$1 + 50)} ${fmt(m)} ${fmt(r.$1)} ${fmt(r.$2)} Q${fmt(h.$1 - 44)} ${fmt(m)} ${fmt(h.$1)} ${fmt(h.$2)}', 'fill': 'none', 'stroke': lime, 'stroke-width': 3};
    }),
  ], loop: true);
}

// ---------- extensión de cuádriceps (máquina) ----------
Exercise legExt() {
  const hip = (84.0, 140.0), sh = (84.0, 90.0), knee = (126.0, 140.0);
  P ankle(double t) => add(knee, polar(lerp(4, 84, t), 46));
  return Exercise('extension-cuadriceps', 'Extensión de cuádriceps', [
    floorLine(),
    rect(66, 144, 52, 8), rect(70, 84, 8, 62), rect(120, 150, 10, 28),
    El('rect', (t) => {'x': 160.0, 'y': lerp(50, 24, t), 'width': 18, 'height': 70, 'rx': 3, 'fill': gray}),
    bone((t) => sh, (t) => hip), bone((t) => hip, (t) => knee), bone((t) => knee, ankle), bone(ankle, (t) => add(ankle(t), (11, 0))),
    El('line', (t) {
      final a = ankle(t);
      return {'x1': a.$1 + 4, 'y1': a.$2 - 8, 'x2': a.$1 + 4, 'y2': a.$2 + 8, 'stroke': lime, 'stroke-width': 8, 'stroke-linecap': 'round'};
    }),
    head((t) => (84, 70)), bone((t) => sh, (t) => (104, 120), w: 6), bone((t) => (104, 120), (t) => (110, 138), w: 6),
  ]);
}

// ---------- remo sentado en máquina ----------
Exercise seatedRow() {
  const hip = (92.0, 142.0), ankle = (150.0, 162.0);
  P up(double t) => polar(180 - lerp(18, -14, t), 1);
  P sh(double t) => add(hip, mul(up(t), 46));
  P hd(double t) => add(hip, mul(up(t), 66));
  P hand(double t) => (lerp(sh(t).$1 + 60, sh(t).$1 + 14, t), sh(t).$2 + lerp(8, 24, t));
  P elbow(double t) => ik(sh(t), hand(t), 32, 32, 1);
  P knee = ik(hip, ankle, 46, 46, -1);
  return Exercise('remo-sentado', 'Remo sentado', [
    floorLine(),
    rect(72, 146, 36, 8), rect(150, 150, 6, 28, c: gray), line((156, 168), (176, 168), w: 5),
    El('rect', (t) => {'x': 162.0, 'y': lerp(70, 40, t), 'width': 16, 'height': 64, 'rx': 3, 'fill': gray}),
    El('line', (t) => {'x1': 178.0, 'y1': 100.0, 'x2': hand(t).$1, 'y2': hand(t).$2, 'stroke': dim, 'stroke-width': 2}),
    bone((t) => hip, sh), bone((t) => hip, (t) => knee), bone((t) => knee, (t) => ankle), bone((t) => ankle, (t) => (160, 176)),
    head(hd), bone(sh, elbow, w: 7), bone(elbow, hand, w: 7),
    El('line', (t) => {'x1': hand(t).$1, 'y1': hand(t).$2 - 9, 'x2': hand(t).$1, 'y2': hand(t).$2 + 9, 'stroke': lime, 'stroke-width': 5, 'stroke-linecap': 'round'}),
  ]);
}

// ---------- flexiones ----------
Exercise pushup() {
  const toe = (28.0, 170.0), hand = (150.0, 172.0);
  P sh(double t) {
    final a = lerp(24, 6, t) * math.pi / 180;
    return (toe.$1 + 124 * math.cos(a), toe.$2 - 124 * math.sin(a));
  }
  P hd(double t) => add(sh(t), unit(sub(sh(t), toe)) * 20);
  P elbow(double t) => ik(sh(t), hand, 32, 34, -1);
  return Exercise('flexiones', 'Flexiones', [
    floorLine(),
    bone((t) => toe, sh), bone((t) => toe, (t) => (toe.$1 - 8, 176), w: 8), head(hd),
    bone(sh, elbow, w: 7), bone(elbow, (t) => hand, w: 7),
  ]);
}

extension on P {
  P operator *(double k) => (this.$1 * k, this.$2 * k);
}

// ================= cargas =================
enum Load { none, barbell, dumbbell, kettlebell, cable, machine, band, ball }
enum View { across, endOn, vertical }

/// Dibuja la carga sujetada en la mano [h]. [anchor] = punto fijo de polea/banda/palanca.
List<El> loadEls(Load l, P Function(double) h, {View view = View.across, P anchor = (176.0, 14.0), double bar = 46}) {
  El dotAt(P Function(double) c, double r, String col) => El('circle', (t) => {'cx': c(t).$1, 'cy': c(t).$2, 'r': r, 'fill': col});
  El seg(P Function(double) a, P Function(double) b, String c, double w) => El('line', (t) {
        final p = a(t), q = b(t);
        return {'x1': p.$1, 'y1': p.$2, 'x2': q.$1, 'y2': q.$2, 'stroke': c, 'stroke-width': w, 'stroke-linecap': 'round'};
      });
  El plate(P Function(double) c, double dx, double dy, double w, double hh) =>
      El('rect', (t) => {'x': c(t).$1 + dx, 'y': c(t).$2 + dy, 'width': w, 'height': hh, 'rx': 2, 'fill': lime});
  switch (l) {
    case Load.none:
      return [];
    case Load.barbell:
    case Load.dumbbell:
      final big = l == Load.barbell;
      if (view == View.endOn) return [dotAt(h, big ? 11 : 8, lime), dotAt(h, 3.5, bg)];
      if (view == View.vertical) {
        final r = big ? 36.0 : 14.0;
        return [seg((t) => add(h(t), (0, -r)), (t) => add(h(t), (0, r)), lime, 5), plate(h, -7, -r - 2, 14, 6), plate(h, -7, r - 4, 14, 6)];
      }
      final r = big ? bar : 9.0, ph = big ? 28.0 : 16.0;
      return [seg((t) => add(h(t), (-r, 0)), (t) => add(h(t), (r, 0)), lime, 5), plate(h, -r - 4, -ph / 2, 6, ph), plate(h, r - 2, -ph / 2, 6, ph)];
    case Load.kettlebell:
      return [dotAt((t) => add(h(t), (0, 12)), 10, lime), seg((t) => add(h(t), (-5, 3)), (t) => add(h(t), (5, 3)), lime, 3)];
    case Load.cable:
      return [seg((t) => anchor, h, dim, 2), seg((t) => add(h(t), (0, -6)), (t) => add(h(t), (0, 6)), lime, 5)];
    case Load.machine:
      return [seg((t) => anchor, h, gray, 5), seg((t) => add(h(t), (0, -7)), (t) => add(h(t), (0, 7)), lime, 5)];
    case Load.band:
      return [seg((t) => (anchor.$1, 172.0), h, lime, 2)];
    case Load.ball:
      return [El('circle', (t) => {'cx': h(t).$1, 'cy': h(t).$2 - 2, 'r': 13.0, 'fill': 'none', 'stroke': lime, 'stroke-width': 4})];
  }
}

// ================= base de pie =================
const _sh = (100.0, 58.0), _hip = (100.0, 104.0), _knee = (102.0, 140.0), _ankle = (100.0, floorY);
List<El> stand({P sh = _sh, P hipP = _hip, P hd = const (100.0, 38.0)}) => [
      floorLine(),
      bone((t) => sh, (t) => hipP), bone((t) => hipP, (t) => _knee), bone((t) => _knee, (t) => _ankle), bone((t) => _ankle, (t) => (114, floorY)),
      head((t) => hd),
    ];
List<El> armEls(P Function(double) sh, P Function(double) hand, {double side = 1, double l1 = 32, double l2 = 34, String c = body}) {
  P el(double t) => ik(sh(t), hand(t), l1, l2, side);
  return [bone(sh, el, w: 7, c: c), bone(el, hand, w: 7, c: c)];
}

// ================= patrones =================
Exercise squatP(Load l) {
  const ankle = (100.0, floorY);
  P hip(double t) => (lerp(100, 80, t), lerp(98, 128, t));
  P tor(double t) => polar(180 - lerp(0, 42, t), 1);
  P neck(double t) => add(hip(t), mul(tor(t), 46));
  P sh(double t) => add(hip(t), mul(tor(t), 42));
  P hd(double t) => add(neck(t), mul(tor(t), 18));
  P knee(double t) => ik(hip(t), ankle, 46, 46, -1);
  final bar = l == Load.barbell || l == Load.machine || l == Load.cable || l == Load.band;
  final goblet = l == Load.dumbbell || l == Load.kettlebell || l == Load.ball;
  P hand(double t) => bar ? add(sh(t), (-2, -4)) : goblet ? add(sh(t), (18, 12)) : add(sh(t), (34, 4));
  P elbow(double t) => bar ? add(sh(t), (10, 14)) : goblet ? add(sh(t), (12, 26)) : add(sh(t), (16, 3));
  return Exercise('sentadilla', '', [
    floorLine(), bone(hip, neck), bone(sh, elbow, w: 7), bone(elbow, hand, w: 7),
    bone(hip, knee), bone(knee, (t) => ankle), bone((t) => ankle, (t) => (114, floorY)), head(hd),
    ...loadEls(bar && l != Load.machine && l != Load.cable ? (l == Load.band ? Load.band : Load.barbell) : (goblet ? l : Load.none), hand, anchor: (176, 176)),
    if (l == Load.machine) ...[line((60, 20), (60, 176), w: 3), line((140, 20), (140, 176), w: 3), ...loadEls(Load.barbell, hand)],
  ]);
}

Exercise benchP(Load l) {
  const sh = (58.0, 122.0), hip = (120.0, 122.0), knee = (150.0, 100.0), ankle = (152.0, 160.0);
  P hand(double t) => (60, lerp(52, 104, t));
  P elbow(double t) => ik(sh, hand(t), 32, 34, 1);
  return Exercise('press-banca', '', [
    floorLine(), rect(40, 130, 120, 12), rect(60, 142, 6, 36), rect(140, 142, 6, 36),
    bone((t) => sh, (t) => hip), bone((t) => hip, (t) => knee), bone((t) => knee, (t) => ankle), bone((t) => ankle, (t) => (166, 160)),
    head((t) => (40, 120)), bone((t) => sh, elbow, w: 7), bone(elbow, hand, w: 7),
    ...loadEls(l == Load.none ? Load.dumbbell : l, hand, view: View.vertical, anchor: (176, 20)),
  ]);
}

Exercise curlP(Load l) {
  const elbow = (104.0, 92.0);
  P hand(double t) => add(elbow, polar(lerp(4, 140, t), 38));
  return Exercise('curl', '', [
    ...stand(sh: _sh, hd: const (100.0, 36.0)),
    bone((t) => _sh, (t) => elbow, w: 7), bone((t) => elbow, hand, w: 7),
    ...loadEls(l == Load.none ? Load.dumbbell : l, hand, view: View.endOn, anchor: (176, 176)),
  ]);
}

Exercise ohpP(Load l) {
  const hip = (100.0, 112.0), sh = (100.0, 68.0), knee = (102.0, 146.0), ankle = (100.0, floorY);
  P hand(double t) => add(sh, (lerp(10, 2, t), lerp(-14, -52, t)));
  P elbow(double t) => ik(sh, hand(t), 30, 32, 1);
  return Exercise('press-militar', '', [
    floorLine(), bone((t) => sh, (t) => hip), bone((t) => hip, (t) => knee), bone((t) => knee, (t) => ankle), bone((t) => ankle, (t) => (114, floorY)),
    head((t) => (100, 48)), bone((t) => sh, elbow, w: 7), bone(elbow, hand, w: 7),
    ...loadEls(l == Load.none ? Load.dumbbell : l, hand, anchor: (176, 176)),
  ]);
}

Exercise hingeP(Load l) {
  const ankle = (100.0, floorY);
  P hip(double t) => (lerp(66, 98, t), lerp(122, 98, t));
  P up(double t) => polar(180 - lerp(62, 0, t), 1);
  P sh(double t) => add(hip(t), mul(up(t), 44));
  P neck(double t) => add(hip(t), mul(up(t), 48));
  P hd(double t) => add(neck(t), mul(up(t), 17));
  P knee(double t) => ik(hip(t), ankle, 46, 46, -1);
  P hand(double t) => add(sh(t), (3, 50));
  return Exercise('peso-muerto', '', [
    floorLine(), bone(hip, neck), bone(hip, knee), bone(knee, (t) => ankle), bone((t) => ankle, (t) => (114, floorY)),
    bone(sh, hand, w: 7), head(hd),
    if (l == Load.barbell || l == Load.none) ...[
      El('line', (t) => {'x1': hand(t).$1 - 30, 'y1': hand(t).$2, 'x2': hand(t).$1 + 30, 'y2': hand(t).$2, 'stroke': lime, 'stroke-width': 5, 'stroke-linecap': 'round'}),
      dot(hand, 17, lime), dot(hand, 5, bg),
    ] else ...loadEls(l, hand, anchor: (176, 176)),
  ]);
}

Exercise raiseP(Load l, {double maxDeg = 95}) {
  P hand(double t) => add(_sh, polar(lerp(4, maxDeg, t), 62));
  return Exercise('elevacion', '', [
    ...stand(),
    ...[bone((t) => _sh, hand, w: 7)],
    ...loadEls(l, hand, view: View.endOn, anchor: (176, 176)),
  ]);
}

Exercise tricepsExtP(Load l) {
  const sh = (100.0, 68.0), hip = (100.0, 112.0), knee = (102.0, 146.0), ankle = (100.0, floorY), elbow = (108.0, 40.0);
  P hand(double t) => add(elbow, polar(lerp(-35, 180, t), 28));
  return Exercise('extension-triceps', '', [
    floorLine(), bone((t) => sh, (t) => hip), bone((t) => hip, (t) => knee), bone((t) => knee, (t) => ankle), bone((t) => ankle, (t) => (114, floorY)),
    head((t) => (100, 48)), bone((t) => sh, (t) => elbow, w: 7), bone((t) => elbow, hand, w: 7),
    ...loadEls(l == Load.none ? Load.dumbbell : l, hand, view: View.endOn, anchor: (176, 176)),
  ]);
}

Exercise pushdownP(Load l) {
  const elbow = (104.0, 94.0);
  P hand(double t) => add(elbow, polar(lerp(100, 6, t), 34));
  return Exercise('jalon-triceps', '', [
    ...stand(),
    bone((t) => _sh, (t) => elbow, w: 7), bone((t) => elbow, hand, w: 7),
    ...loadEls(l == Load.none ? Load.cable : l, hand, anchor: (150, 6)),
  ]);
}

Exercise shrugP(Load l) {
  P sh(double t) => (100, lerp(58, 49, t));
  P hand(double t) => add(sh(t), (4, 54));
  return Exercise('encogimiento', '', [
    floorLine(), bone(sh, (t) => _hip), bone((t) => _hip, (t) => _knee), bone((t) => _knee, (t) => _ankle), bone((t) => _ankle, (t) => (114, floorY)),
    head((t) => (100, 38)), bone(sh, hand, w: 7),
    ...loadEls(l == Load.none ? Load.dumbbell : l, hand, anchor: (176, 176)),
  ]);
}

Exercise uprightP(Load l) {
  P hand(double t) => add(_sh, (lerp(8, 12, t), lerp(50, -2, t)));
  P elbow(double t) => ik(_sh, hand(t), 30, 32, -1);
  return Exercise('remo-menton', '', [
    ...stand(),
    bone((t) => _sh, elbow, w: 7), bone(elbow, hand, w: 7),
    ...loadEls(l == Load.none ? Load.barbell : l, hand, anchor: (176, 176)),
  ]);
}

Exercise bentRowP(Load l) {
  const hip = (78.0, 102.0), ankle = (100.0, floorY);
  final up = polar(180 - 58, 1);
  final sh = add(hip, mul(up, 44)), hd = add(hip, mul(up, 66));
  final knee = ik(hip, ankle, 46, 46, -1);
  P hand(double t) => add(sh, (lerp(4, -12, t), lerp(54, 22, t)));
  P elbow(double t) => ik(sh, hand(t), 30, 32, 1);
  return Exercise('remo-inclinado', '', [
    floorLine(), bone((t) => hip, (t) => add(hip, mul(up, 48))), bone((t) => hip, (t) => knee), bone((t) => knee, (t) => ankle), bone((t) => ankle, (t) => (114, floorY)),
    head((t) => hd), bone((t) => sh, elbow, w: 7), bone(elbow, hand, w: 7),
    ...loadEls(l == Load.none ? Load.dumbbell : l, hand, view: l == Load.barbell ? View.endOn : View.across, anchor: (176, 150)),
  ]);
}

Exercise lungeP(Load l) {
  const fa = (136.0, floorY), ba = (62.0, floorY - 4);
  P hip(double t) => (100, lerp(102, 130, t));
  P sh(double t) => add(hip(t), (0, -46));
  P fk(double t) => ik(hip(t), fa, 46, 46, -1);
  P bk(double t) => ik(hip(t), ba, 46, 46, -1);
  P hand(double t) => add(sh(t), (4, 50));
  return Exercise('zancada', '', [
    floorLine(), bone(hip, sh),
    bone(hip, bk, c: dim), bone(bk, (t) => ba, c: dim), bone((t) => ba, (t) => (76, floorY), c: dim),
    bone(hip, fk), bone(fk, (t) => fa), bone((t) => fa, (t) => (150, floorY)),
    head((t) => add(hip(t), (0, -66))), bone(sh, hand, w: 7),
    ...loadEls(l == Load.barbell ? Load.dumbbell : l, hand, anchor: (176, 176)),
  ]);
}

Exercise calfP(Load l) {
  double d(double t) => lerp(0, 14, t);
  P dy(P p, double t) => (p.$1, p.$2 - d(t));
  return Exercise('gemelo', '', [
    floorLine(), bone((t) => dy(_sh, t), (t) => dy(_hip, t)), bone((t) => dy(_hip, t), (t) => dy(_knee, t)), bone((t) => dy(_knee, t), (t) => dy(_ankle, t)),
    bone((t) => dy(_ankle, t), (t) => (114, floorY)), head((t) => dy((100, 38), t)),
    if (l == Load.dumbbell || l == Load.kettlebell) ...[bone((t) => dy(_sh, t), (t) => dy((104, 112), t), w: 7), ...loadEls(l, (t) => dy((104, 112), t))]
    else if (l != Load.none) ...loadEls(Load.barbell, (t) => dy((_sh.$1, _sh.$2 - 4), t)),
  ]);
}

Exercise legCurlP(Load l) {
  const hip = (80.0, 140.0), knee = (126.0, 140.0);
  P ank(double t) => add(knee, (46 * math.cos(lerp(0, 100, t) * math.pi / 180), -46 * math.sin(lerp(0, 100, t) * math.pi / 180)));
  return Exercise('curl-femoral', '', [
    floorLine(), rect(12, 146, 140, 10), rect(30, 156, 6, 22), rect(130, 156, 6, 22),
    bone((t) => (30, 140), (t) => hip), bone((t) => hip, (t) => knee), bone((t) => knee, ank), head((t) => (14, 136)),
    El('line', (t) => {'x1': ank(t).$1 + 3, 'y1': ank(t).$2 - 8, 'x2': ank(t).$1 + 3, 'y2': ank(t).$2 + 8, 'stroke': lime, 'stroke-width': 8, 'stroke-linecap': 'round'}),
  ]);
}

Exercise bridgeP(Load l) {
  const sh = (46.0, 168.0), ankle = (124.0, floorY);
  P hip(double t) => (lerp(86, 94, t), lerp(166, 124, t));
  P knee(double t) => ik(hip(t), ankle, 46, 46, -1);
  return Exercise('puente-gluteo', '', [
    floorLine(), bone((t) => sh, hip), bone(hip, knee), bone(knee, (t) => ankle), bone((t) => ankle, (t) => (138, floorY)),
    head((t) => (28, 164)),
    ...loadEls(l == Load.none || l == Load.cable || l == Load.machine || l == Load.band ? Load.none : l, (t) => add(hip(t), (0, -10)), anchor: (176, 176)),
  ]);
}

Exercise crunchP(Load l) {
  const hip = (112.0, 168.0), ankle = (152.0, floorY);
  final knee = ik(hip, ankle, 40, 40, -1);
  P sh(double t) => add(hip, (-46 * math.cos(lerp(2, 52, t) * math.pi / 180), -46 * math.sin(lerp(2, 52, t) * math.pi / 180)));
  P hd(double t) => add(sh(t), (-16 * math.cos(lerp(2, 52, t) * math.pi / 180), -16 * math.sin(lerp(2, 52, t) * math.pi / 180)));
  P hand(double t) => add(sh(t), (20, -8));
  return Exercise('abdominal', '', [
    floorLine(), bone((t) => hip, sh), bone((t) => hip, (t) => knee), bone((t) => knee, (t) => ankle), bone((t) => ankle, (t) => (166, floorY)),
    head(hd), bone(sh, hand, w: 7),
    ...loadEls(l == Load.ball || l == Load.dumbbell || l == Load.kettlebell ? l : Load.none, (t) => add(sh(t), (14, -12))),
  ]);
}

Exercise legRaiseP(Load l) {
  const sh = (44.0, 170.0), hip = (100.0, 170.0);
  P ank(double t) => add(hip, (92 * math.cos(lerp(88, 8, t) * math.pi / 180), -92 * math.sin(lerp(88, 8, t) * math.pi / 180)));
  P knee(double t) => lerpP(hip, ank(t), 0.5);
  return Exercise('elevacion-piernas', '', [
    floorLine(), bone((t) => sh, (t) => hip), bone((t) => hip, knee), bone(knee, ank), head((t) => (26, 166)),
  ]);
}

Exercise chopP(Load l) {
  P hand(double t) => (lerp(134, 80, t), lerp(14, 124, t));
  return Exercise('lena', '', [
    ...stand(),
    ...armEls((t) => _sh, hand, side: -1),
    ...loadEls(l == Load.none ? Load.cable : l, hand, anchor: (176, 10)),
  ]);
}

Exercise backExtP(Load l) {
  const hip = (120.0, 126.0), ankle = (156.0, 172.0);
  P sh(double t) => add(hip, (-46 * math.cos(lerp(72, 4, t) * math.pi / 180), 46 * math.sin(lerp(72, 4, t) * math.pi / 180)));
  P hd(double t) => add(hip, (-66 * math.cos(lerp(72, 4, t) * math.pi / 180), 66 * math.sin(lerp(72, 4, t) * math.pi / 180)));
  return Exercise('hiperextension', '', [
    floorLine(), rect(104, 132, 40, 10), rect(130, 142, 8, 36), rect(150, 164, 16, 8),
    bone((t) => hip, sh), bone((t) => hip, (t) => ankle), head(hd),
    ...loadEls(l == Load.ball || l == Load.dumbbell || l == Load.kettlebell ? l : Load.none, (t) => add(sh(t), (4, 4))),
  ]);
}

Exercise pullupP(Load l) {
  const hx = 104.0;
  P sh(double t) => (100, lerp(80, 46, t));
  P hip(double t) => add(sh(t), (0, 46));
  P hand(double t) => (hx, 24);
  P elbow(double t) => ik(sh(t), (hx, 24), 34, 34, -1);
  P knee(double t) => add(hip(t), (-6, 40));
  P ank(double t) => add(knee(t), (-26, 28));
  return Exercise('dominada', '', [
    line((60, 24), (150, 24), c: gray, w: 6), line((70, 24), (70, 8), w: 3), line((140, 24), (140, 8), w: 3),
    bone(sh, hip), bone(hip, knee), bone(knee, ank), head((t) => add(sh(t), (0, -20))),
    bone(sh, elbow, w: 7), bone(elbow, hand, w: 7),
  ]);
}

Exercise pulloverP(Load l) {
  const sh = (82.0, 122.0), hip = (144.0, 122.0), knee = (172.0, 100.0), ankle = (174.0, 160.0);
  P hand(double t) => add(sh, (62 * math.sin(lerp(-78, 2, t) * math.pi / 180), -62 * math.cos(lerp(-78, 2, t) * math.pi / 180)));
  return Exercise('pullover', '', [
    floorLine(), rect(60, 130, 120, 12), rect(78, 142, 6, 36), rect(158, 142, 6, 36),
    bone((t) => sh, (t) => hip), bone((t) => hip, (t) => knee), bone((t) => knee, (t) => ankle), bone((t) => ankle, (t) => (188, 160)),
    head((t) => (64, 120)), bone((t) => sh, hand, w: 7),
    ...loadEls(l == Load.none ? Load.dumbbell : l, hand, view: View.endOn, anchor: (176, 176)),
  ]);
}

Exercise neckP(Load l) {
  P hd(double t) => (lerp(100, 114, t), lerp(38, 44, t));
  return Exercise('cuello', '', [
    floorLine(), bone((t) => _sh, (t) => _hip), bone((t) => _hip, (t) => _knee), bone((t) => _knee, (t) => _ankle), bone((t) => _ankle, (t) => (114, floorY)),
    bone((t) => _sh, hd, w: 7), head(hd),
    ...loadEls(l == Load.band ? Load.band : Load.none, hd, anchor: (176, 40)),
  ]);
}

Exercise wristP(Load l) {
  const hip = (84.0, 140.0), sh = (84.0, 90.0), knee = (124.0, 140.0), ankle = (126.0, floorY), elbow = (108.0, 120.0), wrist = (140.0, 130.0);
  P hand(double t) => add(wrist, (18 * math.cos(lerp(-40, 50, t) * math.pi / 180), -18 * math.sin(lerp(-40, 50, t) * math.pi / 180)));
  return Exercise('muneca', '', [
    floorLine(), rect(64, 144, 56, 8), rect(70, 84, 6, 64),
    bone((t) => sh, (t) => hip), bone((t) => hip, (t) => knee), bone((t) => knee, (t) => ankle), bone((t) => ankle, (t) => (140, floorY)),
    head((t) => (84, 70)), bone((t) => sh, (t) => elbow, w: 7), bone((t) => elbow, (t) => wrist, w: 7), bone((t) => wrist, hand, w: 6),
    ...loadEls(l == Load.none || l == Load.cable || l == Load.machine || l == Load.band ? Load.dumbbell : l, hand, view: View.endOn),
  ]);
}

Exercise rollP(Load l) {
  P dx(double t) => (lerp(-18, 18, t), 0);
  P g(P p, double t) => add(p, dx(t));
  return Exercise('rodillo', '', [
    floorLine(), El('circle', (_) => {'cx': 100.0, 'cy': 166.0, 'r': 11.0, 'fill': gray}),
    bone((t) => g((46, 150), t), (t) => g((106, 150), t)), bone((t) => g((106, 150), t), (t) => g((132, 130), t)), bone((t) => g((132, 130), t), (t) => g((152, 170), t)),
    head((t) => g((30, 148), t)),
  ]);
}

// ================= máquinas =================
List<El> seatBase({double hipX = 80, double hipY = 140, double shY = 94, bool back = true}) => [
      floorLine(), rect(hipX - 20, hipY + 4, 44, 8), rect(hipX - 6, hipY + 12, 8, 166 - hipY),
      if (back) rect(hipX - 16, shY - 8, 8, hipY - shY + 14, c: gray),
    ];

Exercise maqPecho() {
  const hip = (86.0, 140.0), sh = (88.0, 96.0), knee = (126.0, 140.0), ankle = (128.0, floorY);
  P hand(double t) => (lerp(104, 156, t), 100);
  P elbow(double t) => ik(sh, hand(t), 30, 34, 1);
  return Exercise('maq-pecho', '', [
    ...seatBase(hipX: 86), bone((t) => sh, (t) => hip), bone((t) => hip, (t) => knee), bone((t) => knee, (t) => ankle), bone((t) => ankle, (t) => (142, floorY)),
    head((t) => (88, 76)), bone((t) => sh, elbow, w: 7), bone(elbow, hand, w: 7),
    ...loadEls(Load.machine, hand, anchor: (176, 60)),
    El('rect', (t) => {'x': 174.0, 'y': lerp(110, 84, t), 'width': 8.0, 'height': 50.0, 'rx': 3.0, 'fill': gray}),
  ]);
}

Exercise maqHombro() {
  const hip = (86.0, 140.0), sh = (88.0, 96.0), knee = (126.0, 140.0), ankle = (128.0, floorY);
  P hand(double t) => (lerp(104, 100, t), lerp(92, 30, t));
  P elbow(double t) => ik(sh, hand(t), 30, 34, 1);
  return Exercise('maq-hombro', '', [
    ...seatBase(hipX: 86), bone((t) => sh, (t) => hip), bone((t) => hip, (t) => knee), bone((t) => knee, (t) => ankle), bone((t) => ankle, (t) => (142, floorY)),
    head((t) => (88, 76)), bone((t) => sh, elbow, w: 7), bone(elbow, hand, w: 7),
    ...loadEls(Load.machine, hand, anchor: (164, 70)),
    El('rect', (t) => {'x': 168.0, 'y': lerp(110, 84, t), 'width': 8.0, 'height': 50.0, 'rx': 3.0, 'fill': gray}),
  ]);
}

Exercise maqBiceps() {
  const hip = (56.0, 140.0), sh = (76.0, 98.0), elbow = (116.0, 124.0), knee = (92.0, 142.0), ankle = (92.0, floorY);
  P hand(double t) => add(elbow, polar(lerp(40, 160, t), 36));
  return Exercise('maq-biceps', '', [
    floorLine(), rect(36, 144, 44, 8), rect(52, 152, 8, 24),
    line((92, 108), (136, 146), w: 9), // almohadilla inclinada
    bone((t) => sh, (t) => hip), bone((t) => hip, (t) => knee), bone((t) => knee, (t) => ankle), bone((t) => ankle, (t) => (106, floorY)),
    head((t) => (78, 78)), bone((t) => sh, (t) => elbow, w: 7), bone((t) => elbow, hand, w: 7),
    ...loadEls(Load.machine, hand, anchor: (176, 130)),
  ]);
}

Exercise maqTriceps() {
  const hip = (86.0, 140.0), sh = (88.0, 96.0), knee = (126.0, 140.0), ankle = (128.0, floorY), elbow = (106.0, 114.0);
  P hand(double t) => add(elbow, polar(lerp(100, 12, t), 32));
  return Exercise('maq-triceps', '', [
    ...seatBase(hipX: 86), bone((t) => sh, (t) => hip), bone((t) => hip, (t) => knee), bone((t) => knee, (t) => ankle), bone((t) => ankle, (t) => (142, floorY)),
    head((t) => (88, 76)), bone((t) => sh, (t) => elbow, w: 7), bone((t) => elbow, hand, w: 7),
    ...loadEls(Load.machine, hand, anchor: (156, 70)),
  ]);
}

Exercise maqGemeloSentado() {
  const hip = (66.0, 140.0), sh = (66.0, 94.0);
  double d(double t) => lerp(0, 12, t);
  P knee(double t) => (116, 128 - d(t));
  P ankle(double t) => (126, 172 - d(t));
  return Exercise('maq-gemelo-sentado', '', [
    floorLine(), rect(48, 144, 40, 8), rect(60, 152, 8, 24), rect(128, 172, 36, 6),
    bone((t) => sh, (t) => hip), bone((t) => hip, knee), bone(knee, ankle), bone(ankle, (t) => (142, 174)),
    head((t) => (66, 74)),
    El('rect', (t) => {'x': 106.0, 'y': knee(t).$2 - 20, 'width': 22.0, 'height': 12.0, 'rx': 4.0, 'fill': lime}),
  ]);
}

Exercise maqAbdominal() {
  const hip = (80.0, 140.0), knee = (118.0, 138.0), ankle = (120.0, floorY);
  P up(double t) => polar(180 - lerp(0, 42, t), 1);
  P sh(double t) => add(hip, mul(up(t), 46));
  P hd(double t) => add(hip, mul(up(t), 66));
  return Exercise('maq-abdominal', '', [
    ...seatBase(hipX: 80, back: false), bone((t) => hip, sh), bone((t) => hip, (t) => knee), bone((t) => knee, (t) => ankle), bone((t) => ankle, (t) => (134, floorY)),
    head(hd), bone(sh, (t) => add(sh(t), (22, 8)), w: 7),
    El('line', (t) => {'x1': sh(t).$1 + 8, 'y1': sh(t).$2 - 8, 'x2': sh(t).$1 + 14, 'y2': sh(t).$2 + 12, 'stroke': lime, 'stroke-width': 9, 'stroke-linecap': 'round'}),
    El('rect', (t) => {'x': 168.0, 'y': lerp(90, 62, t), 'width': 8.0, 'height': 50.0, 'rx': 3.0, 'fill': gray}),
  ]);
}

Exercise maqCurlSentado() {
  const hip = (80.0, 134.0), sh = (72.0, 90.0), knee = (122.0, 138.0);
  P ank(double t) => add(knee, polar(lerp(75, 0, t), 46));
  return Exercise('maq-curl-sentado', '', [
    floorLine(), rect(60, 138, 66, 8), rect(70, 146, 8, 30), rect(62, 84, 8, 56, c: gray),
    bone((t) => sh, (t) => hip), bone((t) => hip, (t) => knee), bone((t) => knee, ank), bone(ank, (t) => add(ank(t), (12, 0))),
    head((t) => (72, 70)),
    El('line', (t) => {'x1': ank(t).$1 - 4, 'y1': ank(t).$2 - 10, 'x2': ank(t).$1 - 4, 'y2': ank(t).$2 + 8, 'stroke': lime, 'stroke-width': 8, 'stroke-linecap': 'round'}),
  ]);
}

/// Vista frontal: abductor/aductor con las piernas abriéndose.
Exercise maqAbductor() {
  const hip = (100.0, 134.0);
  double ang(double t) => lerp(10, 36, t) * math.pi / 180;
  P kneeL(double t) => (100 - 46 * math.cos(ang(t)), 134 + 46 * math.sin(ang(t)));
  P kneeR(double t) => (100 + 46 * math.cos(ang(t)), 134 + 46 * math.sin(ang(t)));
  return Exercise('maq-abductor', '', [
    floorLine(), rect(70, 140, 60, 8), rect(96, 148, 8, 28),
    bone((t) => (100, 94), (t) => hip), bone((t) => (78, 98), (t) => (122, 98)), head((t) => (100, 76)),
    bone((t) => hip, kneeL), bone(kneeL, (t) => (kneeL(t).$1, 174)), bone((t) => hip, kneeR), bone(kneeR, (t) => (kneeR(t).$1, 174)),
    El('rect', (t) => {'x': kneeL(t).$1 - 14, 'y': kneeL(t).$2 - 10, 'width': 10.0, 'height': 28.0, 'rx': 4.0, 'fill': lime}),
    El('rect', (t) => {'x': kneeR(t).$1 + 4, 'y': kneeR(t).$2 - 10, 'width': 10.0, 'height': 28.0, 'rx': 4.0, 'fill': lime}),
  ]);
}

Exercise treadmill() {
  final g = gait('cinta', '', stride: 26, lift: 22, lean: 8, armBend: 40, bounce: 4);
  return Exercise('cinta', '', [
    ...g.els,
    rect(24, 177, 150, 8, c: gray), line((150, 176), (164, 92), w: 5), rect(150, 88, 28, 10, c: lime),
  ], loop: true);
}

Exercise elliptical() {
  const hip = (96.0, 100.0), sh = (96.0, 56.0);
  P foot(double t, double ph) => (96 + 24 * cosp(t + ph), 166 - 10 * sinp(t + ph));
  P knee(double t, double ph) => ik(hip, foot(t, ph), 46, 46, -1);
  P hand(double t, double ph) => (128 + 14 * cosp(t + ph), 82 + 4 * sinp(t + ph));
  El pedal(double ph) => El('line', (t) => {'x1': foot(t, ph).$1 - 10, 'y1': foot(t, ph).$2 + 3, 'x2': foot(t, ph).$1 + 14, 'y2': foot(t, ph).$2 + 3, 'stroke': lime, 'stroke-width': 5, 'stroke-linecap': 'round'});
  return Exercise('eliptica', '', [
    floorLine(), rect(40, 172, 130, 6, c: gray), line((150, 172), (150, 60), w: 6),
    for (final ph in [0.5, 0.0]) ...[
      bone((t) => hip, (t) => knee(t, ph), c: ph == 0 ? body : dim), bone((t) => knee(t, ph), (t) => foot(t, ph), c: ph == 0 ? body : dim), pedal(ph),
      bone((t) => sh, (t) => hand(t, ph + 0.5), w: 7, c: ph == 0 ? body : dim),
    ],
    bone((t) => sh, (t) => hip), head((t) => (96, 36)),
  ], loop: true);
}

Exercise rowErg() {
  const ankle = (150.0, 158.0);
  P hip(double t) => (lerp(100, 62, t), 140);
  P up(double t) => polar(180 + lerp(-26, 18, t), 1); // adelante al inicio, atrás al final
  P sh(double t) => add(hip(t), mul(up(t), 46));
  P hd(double t) => add(hip(t), mul(up(t), 66));
  P hand(double t) => (lerp(sh(t).$1 + 62, sh(t).$1 + 18, t), sh(t).$2 + lerp(6, 24, t));
  P knee(double t) => ik(hip(t), ankle, 46, 46, -1);
  P elbow(double t) => ik(sh(t), hand(t), 30, 32, 1);
  return Exercise('remo-ergometro', '', [
    floorLine(), line((30, 156), (150, 156), w: 5), rect(150, 150, 8, 28, c: gray), El('circle', (_) => {'cx': 172.0, 'cy': 140.0, 'r': 16.0, 'fill': 'none', 'stroke': gray, 'stroke-width': 5}),
    El('rect', (t) => {'x': hip(t).$1 - 14, 'y': 146.0, 'width': 28.0, 'height': 6.0, 'rx': 3.0, 'fill': gray}),
    bone(hip, sh), bone(hip, knee), bone(knee, (t) => ankle), bone((t) => ankle, (t) => (160, 160)), head(hd),
    bone(sh, elbow, w: 7), bone(elbow, hand, w: 7),
    El('line', (t) => {'x1': 172.0, 'y1': 140.0, 'x2': hand(t).$1, 'y2': hand(t).$2, 'stroke': dim, 'stroke-width': 2}),
    El('line', (t) => {'x1': hand(t).$1, 'y1': hand(t).$2 - 8, 'x2': hand(t).$1, 'y2': hand(t).$2 + 8, 'stroke': lime, 'stroke-width': 5, 'stroke-linecap': 'round'}),
  ]);
}

Exercise maqHack() {
  const ankle = (108.0, floorY);
  P hip(double t) => (lerp(76, 60, t), lerp(98, 128, t));
  final up = polar(180 + 20, 1);
  P sh(double t) => add(hip(t), mul(up, 42));
  P hd(double t) => add(hip(t), mul(up, 62));
  P knee(double t) => ik(hip(t), ankle, 46, 46, -1);
  return Exercise('maq-hack', '', [
    floorLine(), line((38, 44), (76, 152), w: 6), rect(92, 174, 40, 6, c: gray),
    bone(hip, sh), bone(hip, knee), bone(knee, (t) => ankle), bone((t) => ankle, (t) => (122, floorY)), head(hd),
    El('line', (t) => {'x1': sh(t).$1 + 6, 'y1': sh(t).$2 - 8, 'x2': sh(t).$1 + 6, 'y2': sh(t).$2 + 8, 'stroke': lime, 'stroke-width': 9, 'stroke-linecap': 'round'}),
    El('line', (t) => {'x1': sh(t).$1 - 4, 'y1': sh(t).$2 + 4, 'x2': 150.0, 'y2': sh(t).$2 + 8, 'stroke': gray, 'stroke-width': 3}),
  ]);
}

/// Registro: nombre del patrón -> constructor (según la carga).
final Map<String, Exercise Function(Load)> patterns = {
  'sentadilla': squatP, 'banca': benchP, 'curl': curlP, 'militar': ohpP, 'bisagra': hingeP,
  'elevacion': (l) => raiseP(l), 'estiramiento': (l) => raiseP(Load.none, maxDeg: 175),
  'triceps-sobre-cabeza': tricepsExtP, 'triceps-polea': pushdownP, 'encogimiento': shrugP, 'remo-menton': uprightP,
  'remo-inclinado': bentRowP, 'zancada': lungeP, 'gemelo': calfP, 'curl-femoral': legCurlP, 'puente': bridgeP,
  'abdominal': crunchP, 'elevacion-piernas': legRaiseP, 'lena': chopP, 'hiperextension': backExtP, 'dominada': pullupP,
  'pullover': pullover2, 'cuello': neckP, 'muneca': wristP, 'rodillo': rollP,
  // sin carga variable
  'prensa': (_) => legPress(), 'jalon': (_) => latPulldown(), 'extension-pierna': (_) => legExt(), 'remo-sentado': (_) => seatedRow(),
  'flexiones': (_) => pushup(),
  'maq-pecho': (_) => maqPecho(), 'maq-hombro': (_) => maqHombro(), 'maq-biceps': (_) => maqBiceps(), 'maq-triceps': (_) => maqTriceps(),
  'maq-gemelo-sentado': (_) => maqGemeloSentado(), 'maq-abdominal': (_) => maqAbdominal(), 'maq-curl-sentado': (_) => maqCurlSentado(),
  'maq-abductor': (_) => maqAbductor(), 'cinta': (_) => treadmill(), 'eliptica': (_) => elliptical(), 'remo-ergometro': (_) => rowErg(), 'maq-hack': (_) => maqHack(),
  'caminar': (_) => gait('caminar', '', stride: 24, lift: 10, lean: 3, armBend: 30),
  'correr': (_) => gait('correr', '', stride: 30, lift: 26, lean: 14, armBend: 28, bounce: 8),
  'bicicleta': (_) => bike(), 'natacion': (_) => swim(), 'cuerda': (_) => rope(),
};
Exercise pullover2(Load l) => pulloverP(l);


// ---------- salida ----------
String fmt(Object v) => v is double ? v.toStringAsFixed(1) : '$v';

String svg(Exercise e, {double? still, bool label = true}) {
  final b = StringBuffer('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 200" width="400" height="400">');
  b.write('<rect width="200" height="200" rx="16" fill="$bg"/>');
  final ts = e.loop
      ? [for (var i = 0; i <= 2 * steps; i++) i / (2 * steps)]
      : [for (var i = 0; i <= steps; i++) i / steps, for (var i = steps - 1; i >= 0; i--) i / steps];
  for (final el in e.els) {
    final frames = still != null ? [el.fn(still)] : [for (final t in ts) el.fn(t)];
    final first = frames.first;
    b.write('<${el.tag}');
    for (final k in first.keys) {
      final vals = frames.map((f) => fmt(f[k]!)).toList();
      if (still != null || vals.toSet().length == 1) {
        b.write(' $k="${vals.first}"');
      } else {
        b.write(' $k="${vals.first}"');
      }
    }
    b.write('>');
    if (still == null) {
      for (final k in first.keys) {
        final vals = frames.map((f) => fmt(f[k]!)).toList();
        if (vals.toSet().length > 1) b.write('<animate attributeName="$k" values="${vals.join(';')}" dur="2.4s" repeatCount="indefinite"/>');
      }
    }
    b.write('</${el.tag}>');
  }
  if (label && e.name.isNotEmpty) b.write('<text x="100" y="196" fill="#8A949E" font-family="sans-serif" font-size="9" text-anchor="middle">${e.name}</text>');
  b.write('</svg>');
  return b.toString();
}

