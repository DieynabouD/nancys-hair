import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'hair_engine.dart';
import 'models.dart';
import 'theme.dart';

// Small drawing helpers.
Paint fillP(Color c) => Paint()..color = c;
Paint strokeP(Color c, double w, {StrokeCap cap = StrokeCap.round, StrokeJoin join = StrokeJoin.round}) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = cap
  ..strokeJoin = join;
Paint shaderP(Shader s) => Paint()..shader = s;
Paint shaderStrokeP(Shader s, double w, {StrokeCap cap = StrokeCap.round}) => Paint()
  ..shader = s
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = cap
  ..strokeJoin = StrokeJoin.round;
List<double>? _stops(int n) => n > 2 ? List.generate(n, (i) => i / (n - 1)) : null;
Shader lin(List<Color> cs, Offset a, Offset b, [List<double>? stops]) => ui.Gradient.linear(a, b, cs, stops ?? _stops(cs.length));
Shader rad(Offset c, double r, List<Color> cs, [List<double>? stops]) =>
    ui.Gradient.radial(c, math.max(0.01, r), cs, stops ?? _stops(cs.length));
Path ovalP(Rect r) => Path()..addOval(r);
Path rrectP(Rect r, double radius) => Path()..addRRect(RRect.fromRectAndRadius(r, Radius.circular(radius)));
Rect circleRect(Offset c, double r) => Rect.fromCircle(center: c, radius: r);
Color white(double a) => Colors.white.withValues(alpha: a.clamp(0.0, 1.0));
Color black(double a) => Colors.black.withValues(alpha: a.clamp(0.0, 1.0));
const _stageBounds = Rect.fromLTWH(-200, -200, 800, 1100);

/// How a mood shows up on the face.
enum EyeStyle { open, happyArc, relaxed, squeeze, halfLid }

class Expression {
  final EyeStyle eyes;
  final double eyeScale, browLift, browTilt, cheekBoost, cheekLift;
  final bool sparkle, sweat;
  const Expression({
    this.eyes = EyeStyle.open,
    this.eyeScale = 1,
    this.browLift = 0,
    this.browTilt = 0,
    this.cheekBoost = 1,
    this.cheekLift = 0,
    this.sparkle = false,
    this.sweat = false,
  });
}

/// Draws a client in stage coordinates: cartoon proportions and big friendly eyes,
/// with gentle lighting and shaded hair. Split into layers so the hair only redraws when it changes.
class Painter {
  static const ink = RGB.hex(0x3B2A4A);

  static void draw(Canvas c, ClientLook look, {bool cape = false, bool mirror = false, FX? fx, double time = 1}) {
    drawBackLayer(c, look.client, look.strands, look.shirt, cape: cape, mirror: mirror);
    drawFaceLayer(c, look.client, fx, time);
    drawFrontLayer(c, look.strands);
    drawTopLayer(c, fx, time);
  }

  static void drawBackLayer(Canvas c, Client client, List<Strand> strands, RGB shirt, {required bool cape, required bool mirror}) {
    if (mirror) drawMirror(c);
    drawChair(c);
    drawBody(c, client, shirt, cape);
    drawStrands(c, strands.where((s) => !s.front).toList(), 7.5);
  }

  static void drawFaceLayer(Canvas c, Client client, FX? fx, double time) {
    final head = headPath();
    for (final (dy, a) in [(4.0, 0.07), (8.0, 0.05), (12.0, 0.035)]) {
      c.drawPath(head.shift(Offset(0, dy)), fillP(black(a)));
    }
    drawEars(c, client);
    drawHead(c, client);
    drawFace(c, client, fx, time);
  }

  static void drawFrontLayer(Canvas c, List<Strand> strands) {
    final front = strands.where((s) => s.front).toList();
    c.save();
    c.clipPath(headPath());
    c.saveLayer(_stageBounds, Paint()..color = black(0.14));
    c.translate(0, 5);
    final wide = strokeP(Colors.black, 15);
    for (final s in front) {
      for (final r in s.runs) {
        c.drawPath(r.path, wide);
      }
    }
    c.restore();
    c.restore();
    drawStrands(c, front, 7);
  }

  static void drawTopLayer(Canvas c, FX? fx, double time) {
    if (fx == null) return;
    drawMoodExtras(c, fx.mood, time);
    drawFX(c, fx);
  }

  // MARK: Hair

  static double rootShade(int i) => 0.76 + 0.24 * math.min(1, i / 10);

  static void drawStrands(Canvas c, List<Strand> strands, double width) {
    double w(Strand s) => width * (1 + 0.55 * s.curl);
    // 1. Soft darker mass underneath for depth and a gentle edge.
    for (final s in strands) {
      final k = 0.5 * (1 - 0.25 * s.wet);
      final p = strokeP(Colors.black, w(s) + 4.5);
      for (final r in s.runs) {
        c.drawPath(r.path, p..color = r.color.shade(k).color);
      }
    }
    // 2. The strands: darker at the roots, brighter toward the ends.
    for (final s in strands) {
      final k = s.tone * (1 - 0.4 * s.wet);
      final sw = w(s);
      for (final r in s.runs) {
        final a = rootShade(r.start) * k, b = rootShade(r.end) * k;
        if ((a - b).abs() < 0.01 || (r.to - r.from).distance < 0.5) {
          c.drawPath(r.path, strokeP(r.color.shade(a).color, sw));
        } else {
          c.drawPath(r.path, shaderStrokeP(lin([r.color.shade(a).color, r.color.shade(b).color], r.from, r.to), sw));
        }
      }
    }
    // 3. Fine strand texture (straight-ish hair only).
    c.save();
    c.translate(-1.6, -0.6);
    for (final s in strands) {
      if (s.curl >= 0.3) continue;
      final a = 0.3 * (1 - s.curl / 0.3);
      for (final r in s.runs) {
        c.drawPath(r.path, strokeP(r.color.tint(0.35).withA(a), math.max(1, width * 0.17)));
      }
    }
    c.restore();
    // 4. Shine band near the crown (glossier when wet). Curly hair gets no streaks.
    for (final s in strands) {
      if (s.points.length <= 4 || s.curl >= 0.35) continue;
      final gloss = (0.3 + 0.4 * s.wet) * (1 - 2 * s.curl);
      if (gloss <= 0.05) continue;
      final hi = math.min(s.points.length - 1, 8);
      final col = s.colors[math.min(3, s.colors.length - 1)];
      c.drawPath(HairEngine.smooth(s.points.sublist(2, hi + 1)), strokeP(col.tint(0.6).withA(gloss), width * 0.42));
    }
  }

  // MARK: Scenery

  static void drawMirror(Canvas c) {
    const outer = Rect.fromLTWH(28, 6, 344, 420);
    final inner = outer.deflate(14);
    final outerShape = Path()
      ..addRRect(RRect.fromRectAndCorners(outer,
          topLeft: const Radius.circular(172), topRight: const Radius.circular(172),
          bottomLeft: const Radius.circular(30), bottomRight: const Radius.circular(30)));
    final innerShape = Path()
      ..addRRect(RRect.fromRectAndCorners(inner,
          topLeft: const Radius.circular(158), topRight: const Radius.circular(158),
          bottomLeft: const Radius.circular(18), bottomRight: const Radius.circular(18)));
    c.drawPath(outerShape.shift(const Offset(0, 6)), fillP(black(0.08)));
    c.drawPath(
        outerShape,
        shaderP(lin([const RGB.hex(0xFFE9A6).color, const RGB.hex(0xE3AE34).color, const RGB.hex(0xFFF1C2).color, const RGB.hex(0xC9921C).color],
            outer.topLeft, outer.bottomRight)));
    c.drawPath(outerShape, strokeP(const RGB.hex(0xB8860B).withA(0.6), 2));
    c.drawPath(
        innerShape,
        shaderP(lin([const RGB.hex(0xEEF8FF).color, const RGB.hex(0xC6E6FA).color, const RGB.hex(0xAFD8F2).color],
            inner.topLeft, inner.bottomRight)));
    c.drawPath(innerShape, strokeP(const RGB.hex(0x9C7414).withA(0.5), 2));
    c.save();
    c.clipPath(innerShape);
    for (final (x, w, a) in [(60.0, 30.0, 0.45), (104.0, 10.0, 0.35), (230.0, 6.0, 0.2)]) {
      final p = Path()
        ..moveTo(x, inner.bottom)
        ..lineTo(x + w, inner.bottom)
        ..lineTo(x + w + 220, inner.top)
        ..lineTo(x + 220, inner.top)
        ..close();
      c.drawPath(p, fillP(white(a)));
    }
    c.restore();
    const arcCenter = Offset(200, 6 + 172);
    for (var deg = 190.0; deg <= 350; deg += 20) {
      final a = degToRad(deg);
      final p = arcCenter + Offset(math.cos(a), math.sin(a)) * 165;
      c.drawCircle(p, 16, shaderP(rad(p, 16, [const RGB.hex(0xFFF6CC).withA(0.8), const RGB.hex(0xFFF6CC).withA(0)], [0.12, 1])));
      c.drawCircle(p, 6.5, shaderP(rad(p - const Offset(2, 2), 7, [Colors.white, const RGB.hex(0xFFE9A0).color])));
    }
  }

  static void drawChair(Canvas c) {
    const rect = Rect.fromLTWH(88, 292, 224, 500);
    final back = rrectP(rect, 48);
    const teal = RGB.hex(0x2EC4B6);
    c.drawPath(
        back,
        shaderP(lin([teal.shade(0.72).color, teal.tint(0.15).color, teal.color, teal.shade(0.74).color], Offset(rect.left, 0),
            Offset(rect.right, 0))));
    // Dashed stitching
    final stitch = rrectP(rect.deflate(7), 42);
    for (final metric in stitch.computeMetrics()) {
      for (double d = 0; d < metric.length; d += 9) {
        c.drawPath(metric.extractPath(d, d + 5), strokeP(teal.shade(0.62).withA(0.6), 2, cap: StrokeCap.butt));
      }
    }
    c.drawPath(back, strokeP(teal.shade(0.6).color, 3));
    c.drawLine(Offset(rect.left + 40, rect.top + 6), Offset(rect.right - 40, rect.top + 6), strokeP(white(0.3), 4));
    for (final x in [140.0, 260.0]) {
      c.drawCircle(Offset(x, 320), 6, shaderP(rad(Offset(x - 2, 318), 7, [teal.tint(0.3).color, teal.shade(0.55).color])));
    }
  }

  static void drawBody(Canvas c, Client client, RGB shirt, bool cape) {
    const C = Stage.headCenter;
    final neckRect = Rect.fromLTWH(C.dx - 26, C.dy + 50, 52, 120);
    c.drawPath(rrectP(neckRect, 14),
        shaderP(lin([client.skin.shade(0.66).color, client.skin.shade(0.9).color], Offset(C.dx, C.dy + 100), Offset(C.dx, C.dy + 135))));

    if (cape) {
      final p = Path()
        ..moveTo(-10, 900)
        ..lineTo(18, 450)
        ..quadraticBezierTo(36, 345, C.dx - 36, 330)
        ..lineTo(C.dx + 36, 330)
        ..quadraticBezierTo(364, 345, 382, 450)
        ..lineTo(410, 900)
        ..close();
      const lilac = RGB.hex(0xB79CFF);
      c.drawPath(p, shaderP(lin([lilac.shade(0.8).color, lilac.tint(0.1).color, lilac.color, lilac.shade(0.8).color], Offset.zero, const Offset(400, 0))));
      c.save();
      c.clipPath(p);
      var row = 0;
      for (double y = 345; y < 900; y += 30) {
        for (double x = row.isEven ? 0 : 22; x < 420; x += 44) {
          c.drawCircle(Offset(x, y), 6, fillP(white(0.38)));
        }
        row++;
      }
      for (final (x0, x1) in [(120.0, 90.0), (280.0, 310.0), (200.0, 200.0)]) {
        final f = Path()
          ..moveTo(x0, 380)
          ..quadraticBezierTo((x0 + x1) / 2 + 12, 470, x1, 560);
        c.drawPath(f, strokeP(lilac.shade(0.7).withA(0.35), 6));
      }
      c.restore();
      c.drawPath(p, strokeP(lilac.shade(0.68).color, 3));
      c.drawPath(rrectP(Rect.fromLTWH(C.dx - 42, 320, 84, 20), 10),
          shaderP(lin([const RGB.hex(0xFF8CC4).color, const RGB.hex(0xE0559A).color], Offset(C.dx, 320), Offset(C.dx, 340))));
    } else {
      final p = Path()
        ..moveTo(52, 900)
        ..lineTo(62, 410)
        ..quadraticBezierTo(66, 342, C.dx - 40, 338)
        ..lineTo(C.dx + 40, 338)
        ..quadraticBezierTo(334, 342, 338, 410)
        ..lineTo(348, 900)
        ..close();
      c.drawPath(p, shaderP(lin([shirt.shade(0.78).color, shirt.tint(0.1).color, shirt.color, shirt.shade(0.8).color], const Offset(52, 0), const Offset(348, 0))));
      c.save();
      c.clipPath(p);
      for (final (x0, x1) in [(105.0, 135.0), (295.0, 265.0)]) {
        final f = Path()
          ..moveTo(x0, 400)
          ..quadraticBezierTo((x0 + x1) / 2 + (x0 < 200 ? 18 : -18), 460, x1, 540);
        c.drawPath(f, strokeP(shirt.shade(0.7).withA(0.35), 5));
      }
      c.restore();
      c.drawPath(p, strokeP(shirt.shade(0.7).color, 3));
      final neckline = Path()
        ..moveTo(C.dx - 32, 338)
        ..quadraticBezierTo(C.dx, 384, C.dx + 32, 338);
      c.drawPath(neckline, fillP(client.skin.shade(0.88).color));
      c.drawPath(neckline, strokeP(shirt.shade(0.78).color, 6));
    }
  }

  // MARK: Head & face

  static Path headPath() {
    const C = Stage.headCenter, R = Stage.headRadius;
    return ovalP(Rect.fromLTWH(C.dx - R, C.dy - R, R * 2, R * 2 + 8));
  }

  static void drawEars(Canvas c, Client client) {
    const C = Stage.headCenter, R = Stage.headRadius;
    for (final s in [-1.0, 1.0]) {
      final ear = Rect.fromLTWH(C.dx + s * (R - 2) - 19, C.dy - 6, 38, 48);
      final mid = ear.center;
      c.drawOval(ear, shaderP(rad(mid, 26, [client.skin.tint(0.08).color, client.skin.shade(0.82).color])));
      c.drawOval(ear, strokeP(client.skin.shade(0.72).withA(0.6), 1.5));
      final helix = Path()
        ..moveTo(mid.dx + s * 2, mid.dy - 12)
        ..quadraticBezierTo(mid.dx + s * 12, mid.dy, mid.dx + s * 1, mid.dy + 12);
      c.drawPath(helix, strokeP(client.skin.shade(0.7).withA(0.7), 3));
    }
  }

  static void drawHead(Canvas c, Client client) {
    const C = Stage.headCenter, R = Stage.headRadius;
    final head = headPath();
    c.drawPath(head,
        shaderP(rad(C - const Offset(16, 12), R * 1.12, [client.skin.tint(0.1).color, client.skin.color, client.skin.shade(0.84).color], [0, 0.55, 1])));
    c.drawPath(head, strokeP(client.skin.shade(0.68).withA(0.55), 1.6));
  }

  static Expression expression(Mood m) {
    switch (m) {
      case Mood.smile:
        return const Expression();
      case Mood.happy:
        return const Expression(eyes: EyeStyle.happyArc, browLift: -3, cheekBoost: 1.4, cheekLift: -5);
      case Mood.surprised:
        return const Expression(eyeScale: 1.2, browLift: -9);
      case Mood.amazed:
        return const Expression(eyeScale: 1.22, browLift: -9, cheekBoost: 1.3, sparkle: true);
      case Mood.blissful:
        return const Expression(eyes: EyeStyle.relaxed, browLift: -2, cheekBoost: 1.5, cheekLift: -2);
      case Mood.scrunched:
        return const Expression(eyes: EyeStyle.squeeze, browLift: 3, browTilt: -3, cheekBoost: 1.2, cheekLift: -3);
      case Mood.windswept:
        return const Expression(eyes: EyeStyle.squeeze, browLift: -5, browTilt: 3, cheekBoost: 1.5);
      case Mood.worried:
        return const Expression(eyeScale: 0.95, browLift: -2, browTilt: 6, sweat: true);
      case Mood.grumpy:
        return const Expression(eyes: EyeStyle.halfLid, browLift: 4, browTilt: -4, cheekBoost: 0.8);
    }
  }

  static void drawFace(Canvas c, Client client, FX? fx, double time) {
    const C = Stage.headCenter;
    final mood = fx?.mood ?? Mood.smile;
    final ex = expression(mood);
    final target = fx?.lookTarget ?? Offset(C.dx + math.sin(time * 0.6) * 60, C.dy + 80);
    final blink = time % 3.9 < 0.13;

    c.drawOval(Rect.fromLTWH(C.dx - 50, C.dy - 72, 76, 44), shaderP(rad(Offset(C.dx - 12, C.dy - 50), 38, [white(0.18), white(0)])));

    // Rosy cheeks
    final cheekY = C.dy + 47 + ex.cheekLift;
    const blush = RGB.hex(0xF06A85);
    final puff = mood == Mood.windswept ? 1.25 : 1.0;
    for (final s in [-1.0, 1.0]) {
      final cc = Offset(C.dx + s * 53, cheekY);
      c.drawOval(Rect.fromCenter(center: cc, width: 50 * puff, height: 34 * puff),
          shaderP(rad(cc, 25 * puff, [blush.withA(math.min(0.65, 0.38 * ex.cheekBoost)), blush.withA(0)])));
    }
    if (client.features.contains(Feature.freckles)) {
      const spots = [(-10.0, -2.0, 1.8), (-2.0, -7.0, 1.5), (7.0, 3.0, 1.9), (-4.0, 6.0, 1.4), (3.0, -2.0, 1.3), (11.0, -6.0, 1.5), (-12.0, 7.0, 1.2)];
      for (final s in [-1.0, 1.0]) {
        for (final (dx, dy, r) in spots) {
          c.drawCircle(Offset(C.dx + s * 50 + s * dx, C.dy + 40 + dy), r, fillP(client.skin.shade(0.62).withA(0.6)));
        }
      }
    }

    // Eyes & brows
    final eyeY = C.dy + 12;
    for (final (p, outerLeft) in [(Offset(C.dx - 34, eyeY), true), (Offset(C.dx + 34, eyeY), false)]) {
      drawEye(c, p, 1, client, target, blink, ex, outerLeft);
      drawBrow(c, p, 1, outerLeft, ex.browLift, ex.browTilt, client.hair.shade(0.72));
    }
    drawNose(c, client);
    drawMouth(c, client, mood, time);
  }

  static Offset _bezier(Offset a, Offset ctrl, Offset b, double t) {
    final u = 1 - t;
    return a * (u * u) + ctrl * (2 * u * t) + b * (t * t);
  }

  /// Big, round, sparkly storybook eyes with colored irises.
  static void drawEye(Canvas c, Offset p, double s, Client client, Offset target, bool closed, Expression ex, bool outerLeft) {
    final lid = const RGB.hex(0x2B1F2B).color;
    final w = 16 * s;
    final top = 17 * s * ex.eyeScale, bot = 15 * s * ex.eyeScale;
    final L = Offset(p.dx - w, p.dy + 2 * s), Rt = Offset(p.dx + w, p.dy + 2 * s);
    final topC = Offset(p.dx + (outerLeft ? 1.5 : -1.5) * s, p.dy - top * 2 + 2 * s);
    final botC = Offset(p.dx, p.dy + bot * 2 - 2 * s);

    void lashes(Offset a, Offset ctrl, Offset b, bool down) {
      if (!client.lashes) return;
      for (final t in [0.06, 0.18, 0.3]) {
        final tt = outerLeft ? t : 1 - t;
        final pt = _bezier(a, ctrl, b, tt);
        var d = pt - p;
        final l = math.max(0.01, d.distance);
        d = Offset(d.dx / l, d.dy / l + (down ? 0.5 : -0.5));
        c.drawLine(pt, pt + d * (6 * s), strokeP(lid, 2 * s));
      }
    }

    Path curve(Offset a, Offset ctrl, Offset b) => Path()
      ..moveTo(a.dx, a.dy)
      ..quadraticBezierTo(ctrl.dx, ctrl.dy, b.dx, b.dy);

    switch (ex.eyes) {
      case EyeStyle.happyArc:
        final a = Offset(p.dx - 13 * s, p.dy + 5 * s), b = Offset(p.dx + 13 * s, p.dy + 5 * s), k = Offset(p.dx, p.dy - 13 * s);
        c.drawPath(curve(a, k, b), strokeP(lid, 3.4 * s));
        lashes(a, k, b, false);
        return;
      case EyeStyle.relaxed:
        final k = Offset(p.dx, p.dy + 11 * s);
        c.drawPath(curve(L, k, Rt), strokeP(lid, 3.2 * s));
        lashes(L, k, Rt, true);
        return;
      case EyeStyle.squeeze:
        final dir = outerLeft ? 1.0 : -1.0;
        final v = Path()
          ..moveTo(p.dx - dir * 12 * s, p.dy - 8 * s)
          ..lineTo(p.dx + dir * 9 * s, p.dy + 1 * s)
          ..lineTo(p.dx - dir * 12 * s, p.dy + 10 * s);
        c.drawPath(v, strokeP(lid, 3.4 * s));
        return;
      case EyeStyle.open:
      case EyeStyle.halfLid:
        break;
    }

    if (closed && ex.eyes == EyeStyle.open) {
      final k = Offset(p.dx, p.dy + 10 * s);
      c.drawPath(curve(L, k, Rt), strokeP(lid, 3 * s));
      lashes(L, k, Rt, true);
      return;
    }

    final almond = Path()
      ..moveTo(L.dx, L.dy)
      ..quadraticBezierTo(topC.dx, topC.dy, Rt.dx, Rt.dy)
      ..quadraticBezierTo(botC.dx, botC.dy, L.dx, L.dy)
      ..close();
    c.drawPath(almond, shaderP(rad(Offset(p.dx, p.dy + 2 * s), w * 1.1, [Colors.white, const RGB.hex(0xE9E1E6).color])));

    c.save();
    c.clipPath(almond);
    final toT = target - p;
    final len = math.max(1.0, toT.distance);
    final m = math.min(5 * s, len / 14);
    final ic = Offset(p.dx + toT.dx / len * m, p.dy + 1 * s + toT.dy / len * m * 0.8);
    final ir = 11 * s;
    c.drawCircle(ic, ir,
        shaderP(rad(Offset(ic.dx, ic.dy + 3 * s), ir, [client.eye.tint(0.45).color, client.eye.color, client.eye.shade(0.5).color], [0.2, 0.6, 1])));
    c.drawCircle(ic, ir, strokeP(client.eye.shade(0.35).color, 1.4 * s));
    c.drawCircle(ic, 5.2 * s, fillP(const RGB.hex(0x1A1220).color));
    final topCurve = curve(L, topC, Rt);
    c.drawPath(topCurve, strokeP(black(0.16), 7 * s));
    c.drawCircle(Offset(ic.dx - 3.5 * s, ic.dy - 4 * s), 3 * s, fillP(Colors.white));
    c.drawCircle(Offset(ic.dx + 4 * s, ic.dy + 4 * s), 1.4 * s, fillP(white(0.85)));
    if (ex.eyes == EyeStyle.halfLid) {
      // Sleepy, unimpressed lids drooping over the top half.
      final lidY = p.dy - 1 * s;
      c.drawRect(Rect.fromLTRB(p.dx - w - 2, p.dy - top * 2, p.dx + w + 2, lidY), fillP(client.skin.shade(0.93).color));
    }
    c.restore();

    if (ex.eyes == EyeStyle.halfLid) {
      final lidY = p.dy - 1 * s;
      c.drawPath(curve(Offset(L.dx, lidY + s), Offset(p.dx, lidY - 2 * s), Offset(Rt.dx, lidY + s)), strokeP(lid, 3 * s));
      c.drawPath(curve(L, botC, Rt), strokeP(lid.withValues(alpha: 0.25), 1.2 * s));
      return;
    }
    c.drawPath(topCurve, strokeP(lid, 2.8 * s));
    c.drawPath(curve(L, botC, Rt), strokeP(lid.withValues(alpha: 0.22), 1.2 * s));
    lashes(L, topC, Rt, false);
  }

  static void drawBrow(Canvas c, Offset p, double s, bool outerLeft, double lift, double tilt, RGB color) {
    final dir = outerLeft ? -1.0 : 1.0;
    final y = p.dy - 30 * s + lift;
    final inner = Offset(p.dx - dir * 12 * s, y + 1 * s - tilt * s);
    final outer = Offset(p.dx + dir * 14 * s, y + 3 * s + tilt * 0.4 * s);
    final peakX = p.dx + dir * 3 * s;
    final b = Path()
      ..moveTo(inner.dx, inner.dy + 2.2 * s)
      ..quadraticBezierTo(peakX, y - 3 * s, outer.dx, outer.dy)
      ..quadraticBezierTo(peakX, y - 8 * s, inner.dx, inner.dy - 2.2 * s)
      ..close();
    c.drawPath(b, fillP(color.withA(0.85)));
  }

  static void drawNose(Canvas c, Client client) {
    const C = Stage.headCenter;
    c.drawOval(Rect.fromLTWH(C.dx - 11, C.dy + 30, 22, 16),
        shaderP(rad(Offset(C.dx - 2, C.dy + 35), 12, [client.skin.shade(0.8).withA(0), client.skin.shade(0.78).withA(0.55)], [0.25, 1])));
    c.drawOval(Rect.fromLTWH(C.dx - 5, C.dy + 32, 7, 5), fillP(white(0.28)));
    for (final s in [-1.0, 1.0]) {
      c.drawOval(Rect.fromLTWH(C.dx + s * 4.5 - 2.5, C.dy + 41, 5, 3), fillP(client.skin.shade(0.55).withA(0.5)));
    }
  }

  static void drawMouth(Canvas c, Client client, Mood mood, double time) {
    const C = Stage.headCenter;
    final m = Offset(C.dx, C.dy + 64);
    final lip = client.skin.mix(const RGB.hex(0xE0607A), 0.45);
    final dark = const RGB.hex(0x5A1A2A).color;
    switch (mood) {
      case Mood.smile:
        final smile = Path()
          ..moveTo(m.dx - 17, m.dy - 2)
          ..quadraticBezierTo(m.dx, m.dy + 14, m.dx + 17, m.dy - 2);
        final lower = Path()
          ..moveTo(m.dx - 9, m.dy + 7)
          ..quadraticBezierTo(m.dx, m.dy + 14, m.dx + 9, m.dy + 7);
        c.drawPath(lower, strokeP(lip.withA(0.7), 4));
        c.drawPath(smile, strokeP(dark, 3.6));
      case Mood.happy:
      case Mood.amazed:
        final big = mood == Mood.amazed ? 1.2 : 1.0;
        final l = Offset(m.dx - 21 * big, m.dy - 4), r = Offset(m.dx + 21 * big, m.dy - 4);
        final open = Path()
          ..moveTo(l.dx, l.dy)
          ..quadraticBezierTo(m.dx, m.dy - 1, r.dx, r.dy)
          ..quadraticBezierTo(m.dx, m.dy + 32 * big, l.dx, l.dy)
          ..close();
        c.drawPath(open, fillP(dark));
        c.save();
        c.clipPath(open);
        c.drawPath(rrectP(Rect.fromLTWH(m.dx - 16 * big, m.dy - 6, 32 * big, 8), 3), fillP(const RGB.hex(0xFFFBF5).color));
        c.drawOval(Rect.fromLTWH(m.dx - 11, m.dy + 6 * big, 22, 14 * big), fillP(const RGB.hex(0xF07A8C).color));
        c.restore();
        c.drawPath(open, strokeP(lip.shade(0.85).color, 2.5));
      case Mood.surprised:
        final o = Rect.fromLTWH(m.dx - 8, m.dy - 5, 16, 20);
        c.drawOval(o, fillP(dark));
        c.drawOval(o, strokeP(lip.color, 3.5));
      case Mood.windswept:
        final wobble = math.sin(time * 30) * 1.2;
        final o = Rect.fromLTWH(m.dx - 13 - wobble, m.dy - 6, 26 + wobble * 2, 19);
        c.drawOval(o, fillP(dark));
        c.save();
        c.clipPath(ovalP(o));
        c.drawOval(Rect.fromLTWH(m.dx - 8, m.dy + 4, 16, 10), fillP(const RGB.hex(0xF07A8C).color));
        c.restore();
        c.drawOval(o, strokeP(lip.color, 3.5));
      case Mood.blissful:
        final smile = Path()
          ..moveTo(m.dx - 12, m.dy)
          ..quadraticBezierTo(m.dx, m.dy + 11, m.dx + 12, m.dy);
        c.drawPath(smile, strokeP(lip.withA(0.6), 6));
        c.drawPath(smile, strokeP(dark, 3.2));
      case Mood.scrunched:
        final sq = Path()..moveTo(m.dx - 16, m.dy + 3);
        var x = m.dx - 16;
        var up = true;
        while (x < m.dx + 16) {
          sq.quadraticBezierTo(x + 4, m.dy + (up ? -3 : 9), x + 8, m.dy + 3);
          x += 8;
          up = !up;
        }
        c.drawPath(sq, strokeP(dark, 3.2));
      case Mood.worried:
        final frown = Path()
          ..moveTo(m.dx - 12, m.dy + 7)
          ..quadraticBezierTo(m.dx, m.dy - 3, m.dx + 12, m.dy + 7);
        c.drawPath(frown, strokeP(dark, 3.2));
      case Mood.grumpy:
        final flat = Path()
          ..moveTo(m.dx - 12, m.dy + 4)
          ..quadraticBezierTo(m.dx, m.dy + 3, m.dx + 12, m.dy + 2);
        c.drawPath(flat, strokeP(dark, 3.4));
    }
  }

  static void drawTwinkle(Canvas c, Offset ctr, double r) {
    final p = Path()
      ..moveTo(ctr.dx, ctr.dy - r)
      ..quadraticBezierTo(ctr.dx, ctr.dy, ctr.dx + r, ctr.dy)
      ..quadraticBezierTo(ctr.dx, ctr.dy, ctr.dx, ctr.dy + r)
      ..quadraticBezierTo(ctr.dx, ctr.dy, ctr.dx - r, ctr.dy)
      ..quadraticBezierTo(ctr.dx, ctr.dy, ctr.dx, ctr.dy - r)
      ..close();
    c.drawPath(p, shaderP(rad(ctr, r, [Colors.white, const RGB.hex(0xFFD84D).color])));
  }

  /// Sparkles and sweat drops sit above the hair so they're never hidden.
  static void drawMoodExtras(Canvas c, Mood mood, double time) {
    const C = Stage.headCenter;
    final ex = expression(mood);
    if (ex.sparkle) {
      for (var i = 0; i < 2; i++) {
        final s = i == 0 ? -1.0 : 1.0;
        final k = 0.8 + 0.25 * math.sin(time * 6 + i * 2);
        drawTwinkle(c, Offset(C.dx + s * 66, C.dy - 14 + i * 6), 9 * k);
      }
      drawTwinkle(c, Offset(C.dx + 58, C.dy + 22), 5 * (0.8 + 0.25 * math.sin(time * 5)));
    }
    if (ex.sweat) {
      final d = Offset(C.dx + 70, C.dy - 24 + math.sin(time * 2.5) * 1.5);
      final drop = Path()
        ..moveTo(d.dx, d.dy - 9)
        ..quadraticBezierTo(d.dx + 5, d.dy - 3, d.dx + 5.5, d.dy + 3)
        ..quadraticBezierTo(d.dx, d.dy + 10, d.dx - 5.5, d.dy + 3)
        ..quadraticBezierTo(d.dx - 5, d.dy - 3, d.dx, d.dy - 9)
        ..close();
      c.drawPath(drop, shaderP(lin([const RGB.hex(0xE6F7FF).color, const RGB.hex(0x8ED3FF).color], Offset(d.dx, d.dy - 9), Offset(d.dx, d.dy + 6))));
      c.drawPath(drop, strokeP(const RGB.hex(0x5AAEE0).withA(0.8), 1));
      c.drawOval(Rect.fromLTWH(d.dx - 2.5, d.dy - 2, 2, 3), fillP(Colors.white));
    }
  }

  // MARK: Effects

  static void drawSuds(Canvas c, List<Sud> suds, double now) {
    (double, double)? size(Sud sd) {
      final age = now - sd.born;
      if (age < 0 || age >= sd.life) return null;
      final grow = math.min(1.0, age / 0.3);
      final fade = math.min(1.0, (sd.life - age) / 1.2);
      final wobble = 1 + 0.07 * math.sin(now * 3 + sd.phase);
      return (sd.r * grow * (0.6 + 0.4 * fade) * wobble, fade);
    }

    for (final sd in suds) {
      final s = size(sd);
      if (s == null) continue;
      final (r, fade) = s;
      c.drawOval(Rect.fromLTWH(sd.pos.dx - r, sd.pos.dy - r * 0.6, r * 2, r * 2), fillP(const RGB.hex(0x5A6B85).withA(0.1 * fade)));
    }
    for (final sd in suds) {
      final s = size(sd);
      if (s == null) continue;
      final (r, fade) = s;
      c.drawCircle(sd.pos, r,
          shaderP(rad(sd.pos - Offset(r * 0.3, r * 0.35), r * 1.15,
              [white(fade), const RGB.hex(0xF2F7FD).withA(fade), const RGB.hex(0xD5E3F2).withA(fade)])));
    }
    for (final sd in suds) {
      final s = size(sd);
      if (s == null) continue;
      final (r, fade) = s;
      if (r <= 3) continue;
      c.drawOval(Rect.fromLTWH(sd.pos.dx - r * 0.55, sd.pos.dy - r * 0.6, r * 0.42, r * 0.3), fillP(white(0.95 * fade)));
      final b = sd.pos + Offset(r * 0.45 * math.cos(sd.phase), r * 0.35 * math.sin(sd.phase));
      c.drawCircle(b, r * 0.24, strokeP(const RGB.hex(0xA9CBEB).withA(0.8 * fade), 0.9));
    }
  }

  static void drawFX(Canvas c, FX fx) {
    drawSuds(c, fx.suds, fx.now);
    for (final cl in fx.clumps) {
      final age = fx.now - cl.born;
      if (age < 0 || age >= 1.3 || cl.strand.points.isEmpty) continue;
      final p0 = cl.strand.points.first;
      c.saveLayer(_stageBounds, Paint()..color = black(math.max(0, 1 - age / 1.3)));
      c.translate(cl.drift * age, 0.5 * 900 * age * age);
      c.translate(p0.dx, p0.dy);
      c.rotate(cl.spin * age);
      c.translate(-p0.dx, -p0.dy);
      drawStrands(c, [cl.strand], 7);
      c.restore();
    }
    for (final p in fx.particles) {
      final age = fx.now - p.born;
      if (age < 0 || age >= p.life) continue;
      final t = age / p.life;
      final pos = Offset(p.pos.dx + p.vel.dx * age, p.pos.dy + p.vel.dy * age + 0.5 * p.gravity * age * age);
      switch (p.kind) {
        case ParticleKind.dot:
          c.drawCircle(pos, p.size * (1 - 0.5 * t), fillP(p.color.withA(1 - t)));
        case ParticleKind.bubble:
          final r = p.size * (0.6 + 0.6 * t);
          c.drawCircle(pos, r, shaderP(rad(pos, r, [white(0.1), const RGB.hex(0xD6F4FF).withA(0.45 * (1 - t))])));
          c.drawCircle(pos, r, strokeP(const RGB.hex(0xA8E4FF).withA(0.9 * (1 - t)), 1.4));
          c.drawOval(Rect.fromLTWH(pos.dx - r * 0.55, pos.dy - r * 0.6, r * 0.42, r * 0.32), fillP(white(1 - t)));
        case ParticleKind.drop:
          final r = p.size;
          final d = Path()
            ..moveTo(pos.dx, pos.dy - r * 1.8)
            ..quadraticBezierTo(pos.dx + r * 0.9, pos.dy - r * 0.7, pos.dx + r, pos.dy + r * 0.2)
            ..arcToPoint(Offset(pos.dx - r, pos.dy + r * 0.2), radius: Radius.circular(r))
            ..quadraticBezierTo(pos.dx - r * 0.9, pos.dy - r * 0.7, pos.dx, pos.dy - r * 1.8)
            ..close();
          c.drawPath(d, shaderP(lin([const RGB.hex(0xE8F7FF).withA(0.9), const RGB.hex(0x7CC8FF).withA(0.85)], Offset(pos.dx, pos.dy - r * 1.8), Offset(pos.dx, pos.dy + r))));
          c.drawOval(Rect.fromLTWH(pos.dx - r * 0.45, pos.dy - r * 0.5, r * 0.4, r * 0.5), fillP(white(0.9)));
        case ParticleKind.mist:
          c.drawCircle(pos, p.size * (1 + 1.2 * t), fillP(p.color.withA(0.55 * (1 - t))));
        case ParticleKind.steam:
          final r = p.size * (1 + 2.5 * t);
          c.drawCircle(pos, r, shaderP(rad(pos, r, [white(0.4 * (1 - t)), white(0)])));
      }
    }
  }

  // MARK: Accessories (as emoji glyphs) for still pictures

  static void drawAccessories(Canvas c, List<PlacedAccessory> list) {
    for (final a in list) {
      final tp = TextPainter(
        text: TextSpan(text: a.emoji, style: TextStyle(fontSize: a.size * a.scale)),
        textDirection: TextDirection.ltr,
      )..layout();
      c.save();
      c.translate(a.pos.dx, a.pos.dy);
      c.rotate(a.angle);
      tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
      c.restore();
    }
  }
}
