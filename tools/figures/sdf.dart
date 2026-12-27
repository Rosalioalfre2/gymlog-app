// Motor de render: la escena es un conjunto de primitivas (conos, elipsoides, cajas, cilindros,
// toros) unidas con suavidad y trazadas por distancia (sphere tracing). Sin dependencias.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

class V {
  const V(this.x, this.y, this.z);
  final double x, y, z;
  V operator +(V o) => V(x + o.x, y + o.y, z + o.z);
  V operator -(V o) => V(x - o.x, y - o.y, z - o.z);
  V operator *(double k) => V(x * k, y * k, z * k);
  V operator -() => V(-x, -y, -z);
  double dot(V o) => x * o.x + y * o.y + z * o.z;
  V cross(V o) => V(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x);
  double get len => math.sqrt(x * x + y * y + z * z);
  V get unit => len < 1e-9 ? const V(1, 0, 0) : this * (1 / len);
  static V lerp(V a, V b, double t) => a + (b - a) * t;

  /// Rota alrededor de [axis] (unitario) [deg] grados.
  V rot(V axis, double deg) {
    final a = deg * math.pi / 180, c = math.cos(a), s = math.sin(a);
    return this * c + axis.cross(this) * s + axis * (axis.dot(this) * (1 - c));
  }

  /// Componente perpendicular a [n], unitaria. Si es paralelo usa [alt].
  V perp(V n, [V alt = const V(0, 0, 1)]) {
    final q = this - n * dot(n);
    if (q.len > 1e-4) return q.unit;
    final r = alt - n * alt.dot(n);
    return r.len > 1e-4 ? r.unit : const V(1, 0, 0).perp(n, const V(0, 1, 0));
  }

  @override
  String toString() => '(${x.toStringAsFixed(3)}, ${y.toStringAsFixed(3)}, ${z.toStringAsFixed(3)})';
}

const up = V(0, 1, 0);

/// Marco local: origen y tres ejes ortonormales.
class F {
  const F(this.o, this.x, this.y, this.z);
  final V o, x, y, z;
  V p(double a, double b, double c) => o + x * a + y * b + z * c;
  V d(double a, double b, double c) => x * a + y * b + z * c;
  F at(V q) => F(q, x, y, z);
  F rot(V axis, double deg) => F(o, x.rot(axis, deg), y.rot(axis, deg), z.rot(axis, deg));
}

/// Material: color sRGB, brillo especular y exponente.
class Mat {
  const Mat(this.rgb, {this.spec = .12, this.gloss = 24});
  final int rgb;
  final double spec, gloss;
}

class Mats {
  static const skin = 0, shorts = 1, shoe = 2, sole = 3, hair = 4, steel = 5, iron = 6, pad = 7, frame = 8, soft = 9, wall = 10, mat = 11, wood = 12, water = 13, grip = 14, face = 15;
  static const all = [
    Mat(0xD5DAE0, spec: .16, gloss: 22), // piel de maniquí
    Mat(0x39434F, spec: .06, gloss: 12), // pantalón corto
    Mat(0x4A5665, spec: .12, gloss: 20), // zapatilla
    Mat(0xE8ECF0, spec: .10, gloss: 20), // suela
    Mat(0x2C343D, spec: .16, gloss: 18), // pelo
    Mat(0xB4BEC9, spec: .55, gloss: 60), // acero
    Mat(0x586677, spec: .30, gloss: 34), // discos y mancuernas
    Mat(0x46525F, spec: .16, gloss: 18), // acolchado
    Mat(0x75828F, spec: .30, gloss: 36), // estructura de máquinas
    Mat(0x4FA3F7, spec: .16, gloss: 20), // bandas, balones, cuerdas
    Mat(0x343E49, spec: .02, gloss: 8), // pared
    Mat(0x2F4055, spec: .03, gloss: 8), // colchoneta
    Mat(0x8A6F52, spec: .06, gloss: 12), // madera
    Mat(0x3B7FC4, spec: .30, gloss: 50), // agua
    Mat(0x2A323B, spec: .10, gloss: 16), // empuñaduras
    Mat(0xBFC6CE, spec: .10, gloss: 20), // rasgos
  ];
}

const _cone = 0, _ell = 1, _box = 2, _cyl = 3, _tor = 4;
const _n = 18; // doubles por primitiva

class Scene {
  final _type = <int>[], mat = <int>[];
  final _p = <double>[], hi = <double>[], line = <double>[];
  final _gs = <int>[], _ge = <int>[], _gbody = <bool>[];
  final _gb = <double>[], _gj = <double>[], _cap = <double>[];
  final _pts = <(V, double)>[]; // extremos para encuadre
  int _open = -1;
  var _body = false;
  int? paintGroup;
  // pintado de prendas: marcos de referencia por grupo
  final paint = <int, int Function(V p, int mat)>{};

  /// Abre un grupo. Los del cuerpo se funden con lo anterior solo cerca de [joint].
  void begin({bool body = false, V joint = const V(0, 0, 0), double k = 0, double r0 = 0, double r1 = 1, int Function(V p, int mat)? paint}) {
    _open = _type.length;
    _body = body;
    _gj.addAll([joint.x, joint.y, joint.z, k, r0, r1]);
    if (paint != null) this.paint[_gs.length] = paint;
  }

  void end() {
    if (_type.length == _open) {
      _gj.length -= 6;
      paint.remove(_gs.length);
      return;
    }
    final pts = _pts.sublist(_ptStart[_open]);
    var lo = pts.first.$1, hi = pts.first.$1;
    for (final (p, r) in pts) {
      lo = V(math.min(lo.x, p.x - r), math.min(lo.y, p.y - r), math.min(lo.z, p.z - r));
      hi = V(math.max(hi.x, p.x + r), math.max(hi.y, p.y + r), math.max(hi.z, p.z + r));
    }
    final c = V.lerp(lo, hi, .5);
    var rad = 0.0;
    for (final (p, r) in pts) {
      rad = math.max(rad, (p - c).len + r);
    }
    _gs.add(_open);
    _ge.add(_type.length);
    _gbody.add(_body);
    _gb.addAll([c.x, c.y, c.z, rad + .012]);
  }

  final _ptStart = <int>[];
  bool _noFit = false;

  /// Lo que se agregue dentro no cuenta para el encuadre.
  void offFrame(void Function() f) {
    _noFit = true;
    f();
    _noFit = false;
  }

  final fitPts = <(V, double)>[];

  /// [a]-[b] con radio [r]: cápsula que envuelve la primitiva (para descartarla rápido).
  void _add(int type, List<double> v, double k, int m, double h, double ln, List<(V, double)> pts, V a, V b, double r) {
    final ab = b - a;
    _cap.addAll([a.x, a.y, a.z, ab.x, ab.y, ab.z, r]);
    _ptStart.add(_pts.length);
    _pts.addAll(pts);
    if (!_noFit) fitPts.addAll(pts);
    _type.add(type);
    mat.add(m);
    hi.add(h);
    line.add(ln);
    _p.addAll(v);
    for (var i = v.length; i < _n - 1; i++) {
      _p.add(0);
    }
    _p.add(k);
  }

  /// Cápsula con radios distintos en cada extremo.
  void cone(V a, V b, double ra, double rb, {double k = .02, int m = Mats.skin, double h = 0, double ln = 0}) {
    final d = b - a;
    _add(_cone, [a.x, a.y, a.z, d.x, d.y, d.z, 1 / math.max(1e-9, d.dot(d)), ra, rb - ra], k, m, h, ln, [(a, ra), (b, rb)], a, b, math.max(ra, rb));
  }

  /// Elipsoide de ejes [f] y radios r.
  void ell(F f, double rx, double ry, double rz, {double k = .02, int m = Mats.skin, double h = 0, double ln = 0}) {
    final big = math.max(rx, math.max(ry, rz));
    final ax = big == rx ? f.x : (big == ry ? f.y : f.z);
    final w = big == rx ? math.max(ry, rz) : (big == ry ? math.max(rx, rz) : math.max(rx, ry));
    _add(_ell, [
      f.o.x, f.o.y, f.o.z, //
      f.x.x / rx, f.x.y / rx, f.x.z / rx, f.y.x / ry, f.y.y / ry, f.y.z / ry, f.z.x / rz, f.z.y / rz, f.z.z / rz, //
      1 / rx, 1 / ry, 1 / rz,
    ], k, m, h, ln, [
      for (final (e, r) in [(f.x, rx), (f.y, ry), (f.z, rz)]) ...[(f.o + e * r, 0.0), (f.o - e * r, 0.0)],
      for (final sx in const [-.58, .58])
        for (final sy in const [-.58, .58])
          for (final sz in const [-.58, .58]) (f.o + f.x * (rx * sx) + f.y * (ry * sy) + f.z * (rz * sz), 0.0),
    ], f.o - ax * (big - w), f.o + ax * (big - w), w);
  }

  /// Músculo: elipsoide alargado de [a] a [b], ancho [w] (hacia [side]) y grosor [t].
  void muscle(V a, V b, V side, double w, double t, {double over = 1.08, double k = .012, int m = Mats.skin, double h = 0, double ln = 1}) {
    final y = (b - a).unit;
    final z = side.perp(y);
    ell(F(V.lerp(a, b, .5), y.cross(z), y, z), t, (b - a).len / 2 * over, w, k: k, m: m, h: h, ln: ln);
  }

  void box(F f, double hx, double hy, double hz, double r, {double k = 0, int m = Mats.pad, double h = 0}) {
    r = math.min(r, math.min(hx, math.min(hy, hz)) * .98);
    final big = math.max(hx, math.max(hy, hz));
    final ax = big == hx ? f.x : (big == hy ? f.y : f.z);
    final w = math.sqrt(hx * hx + hy * hy + hz * hz - big * big);
    _add(_box, [f.o.x, f.o.y, f.o.z, f.x.x, f.x.y, f.x.z, f.y.x, f.y.y, f.y.z, f.z.x, f.z.y, f.z.z, hx - r, hy - r, hz - r, r], k, m, h, 0, [
      for (final sx in const [-1.0, 1.0])
        for (final sy in const [-1.0, 1.0])
          for (final sz in const [-1.0, 1.0]) (f.p(sx * hx, sy * hy, sz * hz), 0.0),
    ], f.o - ax * big, f.o + ax * big, w);
  }

  /// Cilindro de [a] a [b] con borde redondeado [rd].
  void cyl(V a, V b, double r, {double rd = .004, double k = 0, int m = Mats.steel, double h = 0}) {
    final c = V.lerp(a, b, .5), d = (b - a).unit, hl = (b - a).len / 2;
    rd = math.min(rd, math.min(hl, r) * .98);
    final u = const V(0, 1, 0).perp(d, const V(1, 0, 0)), w = d.cross(u);
    _add(_cyl, [c.x, c.y, c.z, d.x, d.y, d.z, hl - rd, r - rd, rd], k, m, h, 0, [
      for (final e in [a, b])
        for (var i = 0; i < 8; i++) (e + u * (r * math.cos(i * math.pi / 4)) + w * (r * math.sin(i * math.pi / 4)), 0.0),
    ], a, b, r);
  }

  void torus(V c, V axis, double r, double t, {double k = 0, int m = Mats.soft, double h = 0}) {
    final d = axis.unit, u = const V(0, 1, 0).perp(d, const V(1, 0, 0)), w = d.cross(u);
    _add(_tor, [c.x, c.y, c.z, d.x, d.y, d.z, r, t], k, m, h, 0, [
      for (var i = 0; i < 12; i++) (c + u * (r * math.cos(i * math.pi / 6)) + w * (r * math.sin(i * math.pi / 6)), t),
    ], c, c, r + t);
  }

  void ball(V c, double r, {double k = 0, int m = Mats.soft, double h = 0}) => cone(c, c + const V(0, 1e-4, 0), r, r, k: k, m: m, h: h);

  /// Bloque de agua translúcida: esquina mínima y máxima.
  (V, V)? water;

  /// Grupo suelto (equipo).
  void prop(void Function() f) {
    begin();
    f();
    end();
  }
}

/// Encuadre: dirección de cámara y ventana en el plano de imagen.
class Camera {
  Camera(double azDeg, double elDeg, List<(V, double)> pts, {double margin = .07, this.floor = true}) {
    final az = azDeg * math.pi / 180, el = elDeg * math.pi / 180;
    toCam = V(math.sin(az) * math.cos(el), math.sin(el), math.cos(az) * math.cos(el));
    right = up.cross(toCam).unit;
    vup = toCam.cross(right);
    var c = const V(0, 0, 0);
    for (final (p, _) in pts) {
      c = c + p * (1 / pts.length);
    }
    eye = c + toCam * 9;
    var u0 = 1e9, u1 = -1e9, v0 = 1e9, v1 = -1e9;
    for (final (p, r) in pts) {
      final q = p - eye, z = -q.dot(toCam);
      final u = q.dot(right) / z, v = q.dot(vup) / z, e = r / z;
      u0 = math.min(u0, u - e);
      u1 = math.max(u1, u + e);
      v0 = math.min(v0, v - e);
      v1 = math.max(v1, v + e);
    }
    cu = (u0 + u1) / 2;
    cv = (v0 + v1) / 2;
    half = math.max(u1 - u0, v1 - v0) / 2 / (1 - 2 * margin);
    var x0 = 1e9, x1 = -1e9, z0 = 1e9, z1 = -1e9;
    for (final (p, _) in pts) {
      x0 = math.min(x0, p.x);
      x1 = math.max(x1, p.x);
      z0 = math.min(z0, p.z);
      z1 = math.max(z1, p.z);
    }
    pivot = V((x0 + x1) / 2, 0, (z0 + z1) / 2);
    floorR = math.max(.85, math.max(x1 - x0, z1 - z0) * .5 + .45);
  }
  late final V toCam, right, vup, eye, pivot;
  late final double cu, cv, half, floorR;
  final bool floor;
}

double _lin(int c) {
  final s = c / 255;
  return s <= .04045 ? s / 12.92 : math.pow((s + .055) / 1.055, 2.4).toDouble();
}

double _srgb(double l) => l <= .0031308 ? 12.92 * l : 1.055 * math.pow(l, 1 / 2.4) - .055;

const lime = 0xC6F432, limeDim = 0x87A33A;
const bgEdge = 0x1E252D, bgCenter = 0x2C3641;

class Renderer {
  Renderer(Scene s, this.cam)
      : type = Int32List.fromList(s._type),
        p = Float64List.fromList(s._p),
        gs = Int32List.fromList(s._gs),
        ge = Int32List.fromList(s._ge),
        gb = Float64List.fromList(s._gb),
        gj = Float64List.fromList(s._gj),
        gbody = Int32List.fromList([for (final b in s._gbody) b ? 1 : 0]),
        grp = Int32List(s._type.length),
        cap = Float64List.fromList(s._cap),
        act = Int32List(s._type.length + 1),
        scene = s,
        nG = s._gs.length {
    for (var g = 0; g < nG; g++) {
      for (var j = gs[g]; j < ge[g]; j++) {
        grp[j] = g;
      }
    }
  }
  final Camera cam;
  final Scene scene;
  final Int32List type, gs, ge, gbody, grp, act;
  final Float64List p, gb, gj, cap;
  final int nG;
  int nAct = 0;
  double _t0 = 0, _t1 = 0;

  /// Deja activas solo las primitivas a menos de [pad] del rayo; [_t0].._t1 es el tramo útil.
  @pragma('vm:unsafe:no-bounds-checks')
  void _cullRay(double ox, double oy, double oz, double dx, double dy, double dz, double pad, double tMin) {
    final gb = this.gb, cap = this.cap, act = this.act;
    var n = 0, t0 = 1e9, t1 = -1e9;
    for (var g = 0; g < nG; g++) {
      final o = g * 4;
      final cx = gb[o] - ox, cy = gb[o + 1] - oy, cz = gb[o + 2] - oz, r = gb[o + 3] + pad;
      final b = cx * dx + cy * dy + cz * dz;
      if (b + r < tMin || cx * cx + cy * cy + cz * cz - b * b >= r * r) continue;
      final e = ge[g];
      for (var j = gs[g]; j < e; j++) {
        final q = j * 7;
        final ax = cap[q] - ox, ay = cap[q + 1] - oy, az = cap[q + 2] - oz;
        final bx = cap[q + 3], by = cap[q + 4], bz = cap[q + 5], rr = cap[q + 6] + pad;
        final ad = ax * dx + ay * dy + az * dz, bd = bx * dx + by * dy + bz * dz;
        final ux = ax - dx * ad, uy = ay - dy * ad, uz = az - dz * ad;
        final vx = bx - dx * bd, vy = by - dy * bd, vz = bz - dz * bd;
        final vv = vx * vx + vy * vy + vz * vz;
        var s = vv < 1e-12 ? 0.0 : -(ux * vx + uy * vy + uz * vz) / vv;
        s = s < 0 ? 0 : (s > 1 ? 1 : s);
        final wx = ux + vx * s, wy = uy + vy * s, wz = uz + vz * s;
        if (wx * wx + wy * wy + wz * wz >= rr * rr) continue;
        final e0 = ad < ad + bd ? ad : ad + bd, e1 = ad > ad + bd ? ad : ad + bd;
        if (e1 + rr < tMin) continue;
        act[n++] = j;
        if (e0 - rr < t0) t0 = e0 - rr;
        if (e1 + rr > t1) t1 = e1 + rr;
      }
    }
    nAct = n;
    _t0 = t0 < tMin ? tMin : t0;
    _t1 = t1;
  }

  /// Deja activas las primitivas a menos de [rad] del punto.
  @pragma('vm:unsafe:no-bounds-checks')
  void _cullPoint(double x, double y, double z, double rad) {
    final gb = this.gb, cap = this.cap, act = this.act;
    var n = 0;
    for (var g = 0; g < nG; g++) {
      final o = g * 4;
      final cx = gb[o] - x, cy = gb[o + 1] - y, cz = gb[o + 2] - z, r = gb[o + 3] + rad;
      if (cx * cx + cy * cy + cz * cz >= r * r) continue;
      final e = ge[g];
      for (var j = gs[g]; j < e; j++) {
        final q = j * 7;
        final ax = x - cap[q], ay = y - cap[q + 1], az = z - cap[q + 2];
        final bx = cap[q + 3], by = cap[q + 4], bz = cap[q + 5], rr = cap[q + 6] + rad;
        final bb = bx * bx + by * by + bz * bz;
        var s = bb < 1e-12 ? 0.0 : (ax * bx + ay * by + az * bz) / bb;
        s = s < 0 ? 0 : (s > 1 ? 1 : s);
        final wx = ax - bx * s, wy = ay - by * s, wz = az - bz * s;
        if (wx * wx + wy * wy + wz * wz < rr * rr) act[n++] = j;
      }
    }
    nAct = n;
  }

  @pragma('vm:unsafe:no-bounds-checks')
  @pragma('vm:prefer-inline')
  double _prim(int j, double x, double y, double z) {
    final p = this.p;
    final o = j * _n;
    final px = x - p[o], py = y - p[o + 1], pz = z - p[o + 2];
    switch (type[j]) {
      case _cone:
        final bx = p[o + 3], by = p[o + 4], bz = p[o + 5];
        var t = (px * bx + py * by + pz * bz) * p[o + 6];
        if (t < 0) t = 0;
        if (t > 1) t = 1;
        final qx = px - bx * t, qy = py - by * t, qz = pz - bz * t;
        return math.sqrt(qx * qx + qy * qy + qz * qz) - p[o + 7] - p[o + 8] * t;
      case _ell:
        final a = px * p[o + 3] + py * p[o + 4] + pz * p[o + 5];
        final b = px * p[o + 6] + py * p[o + 7] + pz * p[o + 8];
        final c = px * p[o + 9] + py * p[o + 10] + pz * p[o + 11];
        final k0 = math.sqrt(a * a + b * b + c * c);
        final a2 = a * p[o + 12], b2 = b * p[o + 13], c2 = c * p[o + 14];
        final k1 = math.sqrt(a2 * a2 + b2 * b2 + c2 * c2);
        return k1 < 1e-6 ? -.02 : k0 * (k0 - 1) / k1;
      case _box:
        final a = (px * p[o + 3] + py * p[o + 4] + pz * p[o + 5]).abs() - p[o + 12];
        final b = (px * p[o + 6] + py * p[o + 7] + pz * p[o + 8]).abs() - p[o + 13];
        final c = (px * p[o + 9] + py * p[o + 10] + pz * p[o + 11]).abs() - p[o + 14];
        final m = a > b ? (a > c ? a : c) : (b > c ? b : c);
        final ax = a > 0 ? a : 0.0, bx = b > 0 ? b : 0.0, cx = c > 0 ? c : 0.0;
        return math.sqrt(ax * ax + bx * bx + cx * cx) + (m < 0 ? m : 0.0) - p[o + 15];
      case _cyl:
        final h = px * p[o + 3] + py * p[o + 4] + pz * p[o + 5];
        final q = px * px + py * py + pz * pz - h * h;
        final a = (q > 0 ? math.sqrt(q) : 0.0) - p[o + 7], b = h.abs() - p[o + 6];
        final m = a > b ? a : b;
        final ax = a > 0 ? a : 0.0, bx = b > 0 ? b : 0.0;
        return math.sqrt(ax * ax + bx * bx) + (m < 0 ? m : 0.0) - p[o + 8];
      default:
        final h = px * p[o + 3] + py * p[o + 4] + pz * p[o + 5];
        final q = px * px + py * py + pz * pz - h * h;
        final a = (q > 0 ? math.sqrt(q) : 0.0) - p[o + 6];
        return math.sqrt(a * a + h * h) - p[o + 7];
    }
  }

  @pragma('vm:unsafe:no-bounds-checks')
  double dist(double x, double y, double z) {
    final gj = this.gj, act = this.act, p = this.p, grp = this.grp, n = nAct;
    var body = 1e9, prop = 1e9, d = 1e9;
    var g = -1;
    for (var i = 0; i <= n; i++) {
      final j = act[i];
      final gi = i < n ? grp[j] : -2;
      if (gi != g) {
        if (g >= 0) {
          if (gbody[g] == 1) {
            final u = g * 6;
            var k = gj[u + 3];
            if (k > 0) {
              final jx = x - gj[u], jy = y - gj[u + 1], jz = z - gj[u + 2];
              final f = 1 - (math.sqrt(jx * jx + jy * jy + jz * jz) - gj[u + 4]) / gj[u + 5];
              k *= f < 0 ? 0.0 : (f > 1 ? 1.0 : f);
            }
            final h = k - (body - d).abs();
            body = body < d ? body : d;
            if (h > 0 && k > 0) body -= h * h / (4 * k);
          } else if (d < prop) {
            prop = d;
          }
        }
        if (i == n) break;
        g = gi;
        d = 1e9;
      }
      final q = _prim(j, x, y, z);
      final k = p[j * _n + _n - 1];
      final h = k - (d - q).abs();
      d = d < q ? d : q;
      if (h > 0) d -= h * h / (4 * k);
    }
    return body < prop ? body : prop;
  }

  double _shadow(double x, double y, double z, V l) {
    _cullRay(x, y, z, l.x, l.y, l.z, .05, 0);
    if (nAct == 0) return 1;
    var res = 1.0, t = math.max(_t0, .015);
    for (var i = 0; i < 36 && t < _t1; i++) {
      final h = dist(x + l.x * t, y + l.y * t, z + l.z * t);
      if (h < .0008) return 0;
      final q = 11 * h / t;
      if (q < res) res = q;
      t += h < .018 ? .018 : h;
    }
    return res < 0 ? 0 : res * res * (3 - 2 * res);
  }

  final _bgE = [for (final s in const [16, 8, 0]) _lin(bgEdge >> s & 255)];
  final _bgC = [for (final s in const [16, 8, 0]) _lin(bgCenter >> s & 255)];
  static final _matLin = [
    for (final m in Mats.all) [for (final s in const [16, 8, 0]) _lin(m.rgb >> s & 255)],
  ];
  static final _limeLin = [for (final s in const [16, 8, 0]) _lin(lime >> s & 255)];
  static final _dimLin = [for (final s in const [16, 8, 0]) _lin(limeDim >> s & 255)];

  late final V _key = (cam.right * -.60 + up * .95 + cam.toCam * .55).unit;
  late final V _fill = (cam.right * .85 + up * .10 + cam.toCam * .55).unit;
  late final V _rim1 = (cam.right * .75 + up * .55 - cam.toCam * .80).unit;
  late final V _rim2 = (cam.right * -.85 + up * .35 - cam.toCam * .75).unit;

  final Float64List _out = Float64List(3);
  double _depth = 0;
  int _hitId = 0;

  // lista de primitivas del bloque de píxeles actual
  late final Int32List _tile = Int32List(type.length + 1);
  int _nTile = 0;
  double _tt0 = 0, _tt1 = 0;

  void _dir(double u, double v) {
    final r = cam.right, w = cam.vup, c = cam.toCam;
    final dx = r.x * u + w.x * v - c.x, dy = r.y * u + w.y * v - c.y, dz = r.z * u + w.z * v - c.z;
    final il = 1 / math.sqrt(dx * dx + dy * dy + dz * dz);
    _dx = dx * il;
    _dy = dy * il;
    _dz = dz * il;
  }

  double _dx = 0, _dy = 0, _dz = 0;

  /// Color lineal del rayo (u,v) del plano de imagen; deja id y profundidad para el suavizado.
  void _trace(double u, double v, double su, double sv) {
    _solid(u, v, su, sv);
    final w = scene.water;
    if (w != null) _water(w.$1, w.$2);
  }

  /// Tiñe lo que el rayo recorre dentro del bloque de agua.
  void _water(V lo, V hi) {
    var t0 = 0.0, t1 = 1e9, face = 0;
    final o = [cam.eye.x, cam.eye.y, cam.eye.z], d = [_dx, _dy, _dz], a = [lo.x, lo.y, lo.z], b = [hi.x, hi.y, hi.z];
    for (var i = 0; i < 3; i++) {
      var n = (a[i] - o[i]) / d[i], f = (b[i] - o[i]) / d[i];
      if (n > f) (n, f) = (f, n);
      if (n > t0) {
        t0 = n;
        face = i;
      }
      if (f < t1) t1 = f;
    }
    if (_depth < 90 && _depth < t1) t1 = _depth;
    if (t1 <= t0) return;
    final x = o[0] + d[0] * t0, z = o[2] + d[2] * t0;
    // ondas: solo cambian el brillo de la superficie
    final wave = face == 1 ? math.sin(x * 21 + 1.8 * math.sin(z * 9)) * math.sin(z * 17 + 1.4 * math.sin(x * 7)) : 0.0;
    final shine = face == 1 ? .035 + .05 * math.max(0, wave) : .012;
    final k = 1 - math.exp(-.30 - (t1 - t0) * 1.15);
    final c = _matLin[Mats.water];
    for (var i = 0; i < 3; i++) {
      _out[i] = _out[i] * (1 - k) + c[i] * k * (face == 1 ? .82 : .58) + shine * (i == 0 ? .7 : 1);
    }
  }

  void _solid(double u, double v, double su, double sv) {
    _dir(u, v);
    final dx = _dx, dy = _dy, dz = _dz;
    final ox = cam.eye.x, oy = cam.eye.y, oz = cam.eye.z;
    final tf = cam.floor && dy < -1e-6 ? -oy / dy : 1e9;
    var t = _tt0, hit = false;
    if (_nTile > 0) {
      nAct = _nTile;
      act.setRange(0, _nTile, _tile);
      final end = math.min(_tt1, tf);
      for (var i = 0; i < 140 && t < end; i++) {
        final d = dist(ox + dx * t, oy + dy * t, oz + dz * t);
        if (d < .0004) {
          hit = true;
          break;
        }
        t += d * .85;
      }
    }
    if (!hit) {
      // fondo con halo central; suelo con mancha de luz y sombra de contacto
      final rr = math.sqrt(su * su + sv * sv);
      var g = 1 - rr / 1.0;
      g = g < 0 ? 0 : g * g * (3 - 2 * g);
      var br = _bgE[0] + (_bgC[0] - _bgE[0]) * g, bg = _bgE[1] + (_bgC[1] - _bgE[1]) * g, bb = _bgE[2] + (_bgC[2] - _bgE[2]) * g;
      _depth = 99;
      _hitId = -1;
      if (tf < 1e8) {
        final x = ox + dx * tf - cam.pivot.x, z = oz + dz * tf - cam.pivot.z;
        var f = 1 - math.sqrt(x * x + z * z) / cam.floorR;
        if (f > .004) {
          f = f > .5 ? 1 : f * f * (3 - 2 * f) * 2;
          if (f > 1) f = 1;
          final wx = x + cam.pivot.x, wz = z + cam.pivot.z;
          final sh = _shadow(wx, .001, wz, _key);
          _cullPoint(wx, .1, wz, .40);
          var ao = 1.0;
          if (nAct > 0) {
            for (var i = 1; i <= 4; i++) {
              final h = .022 * i * i;
              final d = dist(wx, h, wz);
              ao -= (h - (d < h ? d : h)) / h * .22;
            }
          }
          final s = (.30 + .70 * sh) * (ao < .12 ? .12 : ao);
          final l = .046 * f;
          br = (br + l * .90) * (1 - f + f * s);
          bg = (bg + l) * (1 - f + f * s);
          bb = (bb + l * 1.15) * (1 - f + f * s);
          _depth = 98;
        }
      }
      _out[0] = br;
      _out[1] = bg;
      _out[2] = bb;
      return;
    }
    final x = ox + dx * t, y = oy + dy * t, z = oz + dz * t;
    _cullPoint(x, y, z, .17);
    // normal por tetraedro
    const e = .0009;
    final d1 = dist(x + e, y - e, z - e), d2 = dist(x - e, y - e, z + e), d3 = dist(x - e, y + e, z - e), d4 = dist(x + e, y + e, z + e);
    var nx = d1 - d2 - d3 + d4, ny = -d1 - d2 + d3 + d4, nz = -d1 + d2 - d3 + d4;
    final nl = 1 / math.sqrt(nx * nx + ny * ny + nz * nz + 1e-18);
    nx *= nl;
    ny *= nl;
    nz *= nl;
    var ao = 1.0, sc = 1.0;
    for (var i = 1; i <= 5; i++) {
      final h = .008 + .026 * (i - .6);
      final d = dist(x + nx * h, y + ny * h, z + nz * h);
      ao -= (h - (d < h ? d : h)) * 2.7 * sc;
      sc *= .74;
    }
    _cullPoint(x, y, z, .03);
    _material(x, y, z);
    final ar = _mr, ag = _mg, ab = _mb, spec = _ms, gloss = _mgl, glow = _mh;
    _depth = t;
    _hitId = _mid;
    if (cam.floor && y < .30) ao -= (1 - y / .30) * .30 * (ny < 0 ? -ny : 0);
    if (ao < .10) ao = .10;
    final k = _key, f2 = _fill, r1 = _rim1, r2 = _rim2;
    final nk = nx * k.x + ny * k.y + nz * k.z;
    var kd = (nk + .06) / 1.06;
    kd = kd < 0 ? 0 : kd;
    final sh = kd > .001 ? _shadow(x + nx * .006, y + ny * .006, z + nz * .006, k) : 0.0;
    var fd = nx * f2.x + ny * f2.y + nz * f2.z;
    fd = fd < 0 ? 0 : fd;
    final nv = -(nx * dx + ny * dy + nz * dz);
    final fr = math.pow(1 - (nv < 0 ? 0 : (nv > 1 ? 1 : nv)), 2.6).toDouble();
    var a1 = nx * r1.x + ny * r1.y + nz * r1.z;
    a1 = a1 < 0 ? 0 : a1;
    var a2 = nx * r2.x + ny * r2.y + nz * r2.z;
    a2 = a2 < 0 ? 0 : a2;
    final rim = (a1 * 1.25 + a2 * .9) * (.15 + .85 * fr) * (.35 + .65 * ao);
    final amb = (.205 + .13 * ny) * ao;
    final dif = amb + kd * sh * .98 * (.55 + .45 * ao) + fd * .17 * ao;
    var hx = k.x - dx, hy = k.y - dy, hz = k.z - dz;
    final hl = 1 / math.sqrt(hx * hx + hy * hy + hz * hz);
    hx *= hl;
    hy *= hl;
    hz *= hl;
    var nh = nx * hx + ny * hy + nz * hz;
    nh = nh < 0 ? 0 : nh;
    final sp = spec * math.pow(nh, gloss) * (.2 + .8 * sh) + spec * .5 * rim * fr;
    _out[0] = 1 - math.exp(-(ar * (dif + rim * .75 + glow) + sp) * 1.30);
    _out[1] = 1 - math.exp(-(ag * (dif + rim * .75 + glow) + sp) * 1.30);
    _out[2] = 1 - math.exp(-(ab * (dif + rim * .75 + glow) + sp) * 1.30);
  }

  double _mr = 0, _mg = 0, _mb = 0, _ms = 0, _mgl = 0, _mh = 0;
  int _mid = 0;

  /// Color en la superficie: mezcla por cercanía de las primitivas activas.
  void _material(double x, double y, double z) {
    var best = 1e9, second = 1e9;
    var bj = 0;
    for (var i = 0; i < nAct; i++) {
      final d = _prim(act[i], x, y, z) - (scene.line[act[i]] > 0 ? .003 : 0);
      if (d < best) {
        second = best;
        best = d;
        bj = act[i];
      } else if (d < second) {
        second = d;
      }
    }
    final bg = grp[bj];
    var r = 0.0, g = 0.0, b = 0.0, w = 0.0, s = 0.0, gl = 0.0, hh = 0.0;
    final q = V(x, y, z);
    for (var i = 0; i < nAct; i++) {
      final j = act[i], gi = grp[j];
      if (gbody[gi] != gbody[bg] || (gbody[gi] == 0 && gi != bg)) continue;
      final d = _prim(j, x, y, z) - (scene.line[j] > 0 ? .003 : 0) - best;
      if (d > .016) continue;
      final wt = math.exp(-d / .0022);
      final paint = scene.paint[gi];
      final m = paint == null ? scene.mat[j] : paint(q, scene.mat[j]);
      final h = scene.hi[j], c = _matLin[m], mt = Mats.all[m];
      final hl = h > .8 ? _limeLin : _dimLin, hw = h > 0 ? 1.0 : 0.0; // principal o secundario
      r += wt * (c[0] + (hl[0] - c[0]) * hw);
      g += wt * (c[1] + (hl[1] - c[1]) * hw);
      b += wt * (c[2] + (hl[2] - c[2]) * hw);
      s += wt * mt.spec;
      gl += wt * mt.gloss;
      hh += wt * (h > .8 ? 1 : 0);
      w += wt;
    }
    final iw = 1 / w;
    // línea fina de separación entre músculos
    var cr = 1.0;
    if (scene.line[bj] > 0) {
      var e = (second - best) / .0042;
      e = e > 1 ? 1 : e;
      cr = 1 - .22 * scene.line[bj] * (1 - e);
    }
    _mr = r * iw * cr;
    _mg = g * iw * cr;
    _mb = b * iw * cr;
    _ms = s * iw;
    _mgl = gl * iw;
    _mh = hh * iw * .26;
    _mid = bg;
  }

  /// Imagen RGB de [size]x[size]. [aa] = muestras por lado en los bordes (1 = sin suavizado).
  Uint8List render(int size, {int aa = 3}) {
    final col = Float32List(size * size * 3), dep = Float32List(size * size);
    final ids = Int32List(size * size);
    const tile = 8;
    void ray(double px, double py) {
      final su = (px / size - .5) * 2, sv = (.5 - py / size) * 2;
      _trace(cam.cu + su * cam.half, cam.cv + sv * cam.half, su, sv);
    }

    void tileAt(int tx, int ty) {
      final su = ((tx + tile / 2) / size - .5) * 2, sv = (.5 - (ty + tile / 2) / size) * 2;
      _dir(cam.cu + su * cam.half, cam.cv + sv * cam.half);
      final foot = cam.half * 11 * 2 / size * tile * .71;
      _cullRay(cam.eye.x, cam.eye.y, cam.eye.z, _dx, _dy, _dz, .03 + foot, 0);
      _nTile = nAct;
      _tt0 = _t0;
      _tt1 = _t1;
      _tile.setRange(0, nAct, act);
    }

    for (var ty = 0; ty < size; ty += tile) {
      for (var tx = 0; tx < size; tx += tile) {
        tileAt(tx, ty);
        for (var y = ty; y < ty + tile && y < size; y++) {
          for (var x = tx; x < tx + tile && x < size; x++) {
            ray(x + .5, y + .5);
            final i = y * size + x;
            col[3 * i] = _out[0];
            col[3 * i + 1] = _out[1];
            col[3 * i + 2] = _out[2];
            dep[i] = _depth;
            ids[i] = _hitId;
          }
        }
      }
    }
    final img = Uint8List(size * size * 3);
    int enc(double l) => (_srgb(l < 0 ? 0 : (l > 1 ? 1 : l)) * 255 + .5).floor();
    bool isEdge(int x, int y) {
      final i = y * size + x;
      final r = col[3 * i], g = col[3 * i + 1], b = col[3 * i + 2];
      for (var dy = -1; dy <= 1; dy++) {
        for (var dx = -1; dx <= 1; dx++) {
          final xx = x + dx, yy = y + dy;
          if (xx < 0 || yy < 0 || xx >= size || yy >= size) continue;
          final j = yy * size + xx;
          if ((ids[j] < 0) != (ids[i] < 0) || (ids[i] >= 0 && (dep[j] - dep[i]).abs() > .03)) return true;
          if ((col[3 * j + 1] - g).abs() + (col[3 * j] - r).abs() + (col[3 * j + 2] - b).abs() > .13) return true;
        }
      }
      return false;
    }

    for (var ty = 0; ty < size; ty += tile) {
      for (var tx = 0; tx < size; tx += tile) {
        var ready = false;
        for (var y = ty; y < ty + tile && y < size; y++) {
          for (var x = tx; x < tx + tile && x < size; x++) {
            final i = y * size + x;
            double r = col[3 * i], g = col[3 * i + 1], b = col[3 * i + 2];
            if (aa > 1 && isEdge(x, y)) {
              if (!ready) {
                tileAt(tx, ty);
                ready = true;
              }
              r = g = b = 0;
              for (var sy = 0; sy < aa; sy++) {
                for (var sx = 0; sx < aa; sx++) {
                  ray(x + (sx + .5) / aa, y + (sy + .5) / aa);
                  r += _out[0];
                  g += _out[1];
                  b += _out[2];
                }
              }
              final k = 1 / (aa * aa);
              r *= k;
              g *= k;
              b *= k;
            }
            img[3 * i] = enc(r);
            img[3 * i + 1] = enc(g);
            img[3 * i + 2] = enc(b);
          }
        }
      }
    }
    return img;
  }
}

/// PNG RGB de 8 bits.
Uint8List png(Uint8List rgb, int w, int h) {
  final raw = BytesBuilder();
  for (var y = 0; y < h; y++) {
    raw.addByte(0);
    raw.add(Uint8List.sublistView(rgb, y * w * 3, (y + 1) * w * 3));
  }
  final out = BytesBuilder()..add(const [137, 80, 78, 71, 13, 10, 26, 10]);
  void chunk(String name, List<int> data) {
    final body = [...name.codeUnits, ...data];
    out
      ..add(_u32(data.length))
      ..add(body)
      ..add(_u32(_crc(body)));
  }

  chunk('IHDR', [..._u32(w), ..._u32(h), 8, 2, 0, 0, 0]);
  chunk('IDAT', ZLibCodec(level: 4).encode(raw.takeBytes()));
  chunk('IEND', const []);
  return out.takeBytes();
}

List<int> _u32(int v) => [v >> 24 & 255, v >> 16 & 255, v >> 8 & 255, v & 255];
final _crcT = [
  for (var i = 0; i < 256; i++)
    () {
      var c = i;
      for (var k = 0; k < 8; k++) {
        c = c & 1 == 1 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
      }
      return c;
    }(),
];
int _crc(List<int> d) {
  var c = 0xFFFFFFFF;
  for (final b in d) {
    c = _crcT[(c ^ b) & 255] ^ (c >> 8);
  }
  return c ^ 0xFFFFFFFF;
}
