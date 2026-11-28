import 'dart:math' as math;
import 'dart:ui';

import 'models.dart';
import 'theme.dart';

/// Repeatable random numbers, so "reset" always brings back the same hairdo.
class SeededRandom {
  int _state;
  SeededRandom(this._state);

  int _next() {
    _state = _state * 6364136223846793005 + 1442695040888963407;
    return _state ^ (_state >>> 29);
  }

  double nextDouble() => (_next() >>> 11) / 9007199254740992.0;
  double range(double a, double b) => a + (b - a) * nextDouble();
  int intRange(int a, int b) => a + ((nextDouble() * (b - a + 1)).floor()).clamp(0, b - a);
}

Offset _norm(Offset v) {
  final l = v.distance;
  return l < 0.0001 ? const Offset(0, 1) : v / l;
}

double dist(Offset a, Offset b) => (a - b).distance;

/// The part of `v` that runs along the scalp (with `out` pointing away from the head).
/// The comb never drags hair *up* over the head, so any upward part is dropped.
Offset _alongScalp(Offset v, Offset out) {
  final a = v - out * (v.dx * out.dx + v.dy * out.dy);
  return Offset(a.dx, math.max(0, a.dy));
}

/// Builds hair strands, lays them out with a little gravity, and applies the salon tools.
class HairEngine {
  // MARK: Building

  static List<Strand> makeStrands(Client c) {
    final rng = SeededRandom(c.id.codeUnits.fold<int>(7, (h, u) => h * 31 + u));
    final result = <Strand>[];
    const C = Stage.headCenter, R = Stage.headRadius;
    var id = 0;

    // Back hair: rooted around the rim of the head, drawn behind the face.
    const rimCount = 84;
    for (var k = 0; k < rimCount; k++) {
      final t = k / (rimCount - 1);
      final a = degToRad(155 + t * 230 + rng.range(-1.2, 1.2));
      final o = Offset(math.cos(a), math.sin(a));
      final side = o.dx < -0.01 ? -1.0 : (o.dx > 0.01 ? 1.0 : (k.isEven ? -1.0 : 1.0));
      final topness = math.max(0.0, -o.dy);
      final wobble = rng.range(-0.035, 0.035);
      final dir = _norm(Offset(o.dx + side * (0.3 + 0.25 * topness) + wobble, o.dy + wobble));
      final root = C + o * (R * 0.9);
      final jitter = c.backLength > 3 ? rng.intRange(-2, 0) : rng.intRange(0, 1);
      result.add(_make(id++, root, dir, false, c, math.max(0, c.backLength + jitter), rng));
    }

    // Fringe / top cap: rooted on top of the head, drawn over the face.
    const rows = [(0.94, 34), (0.81, 28), (0.68, 22), (0.56, 14)];
    for (final (r, n) in rows) {
      for (var k = 0; k < n; k++) {
        final t = k / (n - 1);
        final a = degToRad(200 + t * 140 + rng.range(-1.5, 1.5));
        final o = Offset(math.cos(a), math.sin(a));
        final dir = _norm(Offset(o.dx * 0.8 + rng.range(-0.06, 0.06), o.dy * 0.8 + 1.3));
        final root = C + o * (R * r);
        final len = math.max(0, c.capLength + rng.intRange(-1, 0));
        result.add(_make(id++, root, dir, true, c, len, rng));
      }
    }
    return result;
  }

  static Strand _make(int id, Offset root, Offset dir, bool front, Client c, int length, SeededRandom rng) {
    final s = Strand(
      id: id,
      root: root,
      dir: dir,
      front: front,
      natural: c.hair,
      tone: rng.range(0.9, 1.07),
      colors: List.filled(length, c.hair, growable: true),
      curl: c.curl,
      volume: c.volume,
      // Neighbours curl in step, so curls form tidy ringlets instead of a tangle.
      phase: ((id ~/ 4) % 2) * 0.35 + rng.range(-0.08, 0.08),
    );
    rebuild(s);
    return s;
  }

  // MARK: Geometry

  static void rebuild(Strand s) {
    s.points = computePoints(s);
    s.runs = makeRuns(s.points, s.colors);
  }

  static List<Offset> computePoints(Strand s) {
    final n = s.colors.length;
    if (n == 0) return [s.root];
    const C = Stage.headCenter;
    const minR = Stage.headRadius + 4;
    // Wet hair is heavy: it lies flatter and its curls relax.
    final volume = s.volume * (1 - 0.9 * s.wet);
    final curl = s.curl * (1 - 0.55 * s.wet);
    final g = 0.17 * (1 - 0.88 * volume);
    final seg = Stage.segment * (1 - 0.28 * curl);

    final raw = <Offset>[s.root];
    var p = s.root;
    // How firmly this strand has been combed (0 = never).
    final combed = s.front ? 0.0 : math.min(1.0, s.sweep.distance);
    var dir = s.dir;
    if (s.front) {
      // Bangs simply swing the way they were combed.
      dir = _norm(s.dir + s.sweep * 0.5);
    }
    var turned = 0.0;
    for (var i = 0; i < n; i++) {
      final base = Offset(0, g); // gravity
      var comb = Offset.zero; // the comb: pulling along the scalp and patting hair down
      var smoothDown = Offset.zero; // fallback: stroke the hair down along its own side
      if (s.front) {
        comb = s.sweep * 0.3;
      } else if (combed > 0.02) {
        final fromC = p - C;
        final d = math.max(0.001, fromC.distance);
        if (d < Stage.headRadius + 30) {
          // Near the head, the comb pulls hair along the scalp and pats it down flat.
          final out = fromC / d;
          comb = _alongScalp(s.sweep, out) * 0.3;
          final lift = dir.dx * out.dx + dir.dy * out.dy;
          if (lift > 0) comb -= out * (lift * 0.6 * math.min(1.0, combed * 2));
          // The way "down" runs along the scalp on this side of the head.
          final side = dir.dx * -out.dy + dir.dy * out.dx >= 0 ? 1.0 : -1.0;
          final tangent = Offset(-out.dy, out.dx) * side;
          final downSide = tangent.dy >= 0 ? tangent : -tangent;
          smoothDown = downSide * (0.3 * combed);
          if (lift > 0) smoothDown -= out * (lift * 0.6 * math.min(1.0, combed * 2));
        } else {
          comb = Offset(s.sweep.dx, math.max(0, s.sweep.dy)) * 0.3;
        }
      }
      final natural = _norm(dir + base);
      var next = _norm(dir + base + comb);
      double turn(Offset a, Offset b) => math.atan2(a.dx * b.dy - a.dy * b.dx, a.dx * b.dx + a.dy * b.dy);
      // The comb never lifts a strand (that's what flips hair up into loops),
      // and never turns one back on itself. If it would, gravity wins this step.
      bool lifts(Offset v) => v.dy < natural.dy || (turned + turn(dir, v)).abs() > math.pi * 0.9;
      if (!s.front && lifts(next)) {
        // Can't pull it this way without lifting it, so smooth it down on its own side instead.
        final smoothed = _norm(dir + base + smoothDown);
        next = lifts(smoothed) ? natural : smoothed;
      }
      turned += turn(dir, next);
      dir = next;
      var np = p + dir * seg;
      if (!s.front) {
        // Slide around the head instead of going through it.
        final d = (np - C).distance;
        if (d < minR && d > 0.001) {
          np = C + (np - C) / d * minR;
          dir = _norm(np - p);
        }
      }
      raw.add(np);
      p = np;
    }

    if (curl <= 0.01) return raw;
    final out = List<Offset>.of(raw);
    for (var i = 1; i <= n; i++) {
      final a = raw[i - 1], b = raw[math.min(i + 1, n)];
      final t = _norm(b - a);
      final amp = curl * 9 * math.min(1.0, i / 3);
      final w = math.sin(i * 1.05 + s.phase) * amp;
      out[i] = Offset(raw[i].dx - t.dy * w, raw[i].dy + t.dx * w);
    }
    return out;
  }

  static List<HairRun> makeRuns(List<Offset> points, List<RGB> colors, [int offset = 0]) {
    final n = math.min(colors.length, points.length - 1);
    if (n <= 0) return const [];
    final result = <HairRun>[];
    var i = 0;
    while (i < n) {
      var j = i;
      while (j + 1 < n && colors[j + 1] == colors[i]) {
        j++;
      }
      result.add(HairRun(colors[i], smooth(points.sublist(i, j + 2)), i + offset, j + 1 + offset, points[i], points[j + 1]));
      i = j + 1;
    }
    return result;
  }

  static Path smooth(List<Offset> pts) {
    final path = Path();
    if (pts.isEmpty) return path;
    path.moveTo(pts.first.dx, pts.first.dy);
    if (pts.length < 3) {
      for (final p in pts.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      return path;
    }
    for (var k = 1; k < pts.length - 1; k++) {
      final mid = (pts[k] + pts[k + 1]) / 2;
      path.quadraticBezierTo(pts[k].dx, pts[k].dy, mid.dx, mid.dy);
    }
    path.lineTo(pts.last.dx, pts.last.dy);
    return path;
  }

  // MARK: Tools

  /// Scissors: cut every strand the finger's path crosses. Returns the snipped-off pieces.
  static List<Clump> cut(List<Strand> strands, Offset a, Offset b, double now) {
    final clumps = <Clump>[];
    final rnd = math.Random();
    for (final s in strands) {
      final pts = s.points;
      if (pts.length <= 1) continue;
      int? hit;
      for (var i = 1; i < pts.length; i++) {
        if (distToSegment(pts[i], a, b) < 10) {
          hit = i;
          break;
        }
      }
      if (hit == null) continue;
      final keep = hit - 1;
      final piece = s.clone()
        ..points = pts.sublist(keep)
        ..colors = s.colors.sublist(keep);
      piece.runs = makeRuns(piece.points, piece.colors, keep);
      s.colors.removeRange(keep, s.colors.length);
      rebuild(s);
      clumps.add(Clump(piece, now, rnd.nextDouble() * 80 - 40, rnd.nextDouble() * 3 - 1.5));
    }
    return clumps;
  }

  /// Hair potion: strands you touch (or whose tips are near your finger) get longer.
  static bool grow(List<Strand> strands, Offset p) {
    var any = false;
    for (final s in strands) {
      if (s.colors.length >= Stage.maxSegments || s.points.isEmpty) continue;
      final nearTip = dist(s.points.last, p) < 48;
      final nearRoot = dist(s.root, p) < 34;
      final nearBody = s.points.any((q) => dist(q, p) < 28);
      if (nearTip || nearRoot || nearBody) {
        s.colors.add(s.colors.isEmpty ? s.natural : s.colors.last);
        rebuild(s);
        any = true;
      }
    }
    return any;
  }

  /// Comb: strands the comb passes through follow the direction you drag.
  /// With `smooth: false` (the brush) it only moves the hair: curls and volume stay as they are.
  static bool comb(List<Strand> strands, Offset p, Offset delta, {double radius = 48, bool smooth = true}) {
    final len = delta.distance;
    if (len <= 0.5) return false;
    // Combing sideways or down moves the hair; combing upward just smooths it.
    final target = Offset(delta.dx / len, math.max(0.0, delta.dy / len));
    var any = false;
    for (final s in strands) {
      if (s.points.length <= 1) continue;
      var nearest = double.infinity;
      for (final q in s.points.skip(1)) {
        nearest = math.min(nearest, dist(q, p));
      }
      if (nearest >= radius) continue;
      final closeness = nearest / radius;
      final w = (1 - closeness * closeness) * (1 + 0.5 * s.wet);
      final rate = math.min(0.75, 0.5 * w);
      s.sweep += (target - s.sweep) * rate;
      if (smooth) {
        s.curl = math.max(0, s.curl - (s.wet > 0.3 ? 0.04 : 0.02) * w);
        s.volume = math.max(0, s.volume - 0.03 * w);
      }
      rebuild(s);
      any = true;
    }
    return any;
  }

  /// Change style settings (curl, volume, wetness) on strands near the finger.
  static bool adjust(List<Strand> strands, Offset p, double radius, void Function(Strand) change) {
    var any = false;
    for (final s in strands) {
      if (s.points.any((q) => dist(q, p) < radius)) {
        change(s);
        rebuild(s);
        any = true;
      }
    }
    return any;
  }

  /// Paint the segments under the finger.
  static bool paint(List<Strand> strands, Offset p, double radius, RGB Function(Strand, Offset) color) {
    var any = false;
    for (final s in strands) {
      final pts = s.points;
      if (pts.length <= 1) continue;
      var changed = false;
      for (var i = 1; i < pts.length; i++) {
        if (dist(pts[i], p) < radius) {
          final c = color(s, pts[i]);
          if (s.colors[i - 1] != c) {
            s.colors[i - 1] = c;
            changed = true;
          }
        }
      }
      if (changed) {
        s.runs = makeRuns(pts, s.colors);
        any = true;
      }
    }
    return any;
  }

  /// A random spot on the hair near `p` (used to place shampoo suds right on the hair).
  static Offset? pointOnHair(Offset p, double radius, List<Strand> strands) {
    final found = <Offset>[];
    for (final s in strands) {
      for (final q in s.points.skip(1)) {
        if (dist(q, p) < radius) found.add(q);
      }
    }
    if (found.isEmpty) return null;
    return found[math.Random().nextInt(found.length)];
  }

  static double distToSegment(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final len2 = ab.dx * ab.dx + ab.dy * ab.dy;
    var t = len2 > 0 ? ((p.dx - a.dx) * ab.dx + (p.dy - a.dy) * ab.dy) / len2 : 0.0;
    t = t.clamp(0.0, 1.0);
    return (p - (a + ab * t)).distance;
  }
}
