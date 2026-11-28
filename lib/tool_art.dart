import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'painter.dart';
import 'sound.dart';
import 'theme.dart';

Color _c(int hex) => RGB.hex(hex).color;

/// A drawn salon tool (100×100 art box, scaled to fit).
class ToolIcon extends StatelessWidget {
  final Tool tool;
  final Dye dye;
  final bool inHand;
  final bool active;
  final double time;
  const ToolIcon({super.key, required this.tool, this.dye = const Dye.solid(RGB.hex(0xFF5FA2)), this.inHand = false, this.active = false, this.time = 0});

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _ToolPainter(tool, dye, inHand, active, time));
}

class _ToolPainter extends CustomPainter {
  final Tool tool;
  final Dye dye;
  final bool inHand, active;
  final double time;
  _ToolPainter(this.tool, this.dye, this.inHand, this.active, this.time);

  @override
  bool shouldRepaint(covariant _ToolPainter o) =>
      o.tool != tool || o.dye != dye || o.inHand != inHand || o.active != active || (active && o.time != time);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    ToolPainter.draw(canvas, tool, dye, inHand, active, time);
    canvas.restore();
  }
}

class ToolPainter {
  static void draw(Canvas c, Tool tool, Dye dye, bool inHand, bool active, double time) {
    switch (tool) {
      case Tool.scissors:
        scissors(c, active ? 3 + 15 * math.sin(time * 11).abs() : 11);
      case Tool.grow:
        potion(c, time);
      case Tool.comb:
        comb(c);
      case Tool.brush:
        brush(c);
      case Tool.spray:
        spray(c, active ? math.sin(time * 9).abs() : 0);
      case Tool.shampoo:
        shampoo(c, active ? math.sin(time * 7).abs() : 0);
      case Tool.dryer:
        c.save();
        if (active) c.translate(math.sin(time * 60) * 0.6, math.cos(time * 53) * 0.6);
        dryer(c);
        c.restore();
      case Tool.curler:
        curler(c, active ? 0.5 + 0.5 * math.sin(time * 4) : 0);
      case Tool.straightener:
        flatIron(c, active ? 0.5 + 5 * math.sin(time * 6).abs() : 6);
      case Tool.color:
        colorBrush(c, dye, !inHand);
    }
  }

  static void scissors(Canvas c, double open) {
    c.save();
    c.translate(50, 52);
    for (final side in [-1.0, 1.0]) {
      c.save();
      c.scale(side, 1);
      c.rotate(degToRad(open));
      _scissorHalf(c);
      c.restore();
    }
    c.drawCircle(Offset.zero, 3.6, shaderP(rad(const Offset(-1, -1), 4, [Colors.white, _c(0xB8C0CC), _c(0x7D8794)])));
    c.drawCircle(Offset.zero, 3.6, strokeP(_c(0x5E6672), 0.6));
    c.restore();
  }

  static void _scissorHalf(Canvas c) {
    const pink = RGB.hex(0xFF5C9A);
    final shank = Path()
      ..moveTo(-1, 4)
      ..quadraticBezierTo(-2, 15, -10, 22);
    c.drawPath(shank, strokeP(pink.shade(0.8).color, 7));
    c.drawPath(shank, strokeP(pink.color, 5));
    const loopRect = Rect.fromLTWH(-25, 20, 22, 26);
    c.drawOval(loopRect, strokeP(pink.shade(0.75).color, 7.5));
    c.drawOval(loopRect, strokeP(pink.color, 5.2));
    c.drawArc(loopRect, degToRad(200), degToRad(80), false, strokeP(white(0.55), 1.4));
    final blade = Path()
      ..moveTo(-4, 5)
      ..quadraticBezierTo(-6, -22, -1, -43)
      ..quadraticBezierTo(3.5, -20, 3.5, 5)
      ..close();
    c.drawPath(blade, shaderP(lin([_c(0xF7F9FC), _c(0xBCC5D1), _c(0xEEF2F6), _c(0x8F99A8)], const Offset(-5, 0), const Offset(4, 0))));
    c.drawPath(blade, strokeP(_c(0x6B7482), 0.8));
    final edge = Path()
      ..moveTo(-2.5, 0)
      ..quadraticBezierTo(-3.5, -18, -1, -36);
    c.drawPath(edge, strokeP(white(0.8), 1));
  }

  static void potion(Canvas c, double time) {
    const bodyRect = Rect.fromLTWH(22, 36, 56, 56);
    final body = ovalP(bodyRect);
    final neck = rrectP(const Rect.fromLTWH(41, 17, 18, 26), 4);
    c.drawPath(neck, shaderP(lin([_c(0xF2FBFF).withValues(alpha: 0.7), _c(0xCDE6F2).withValues(alpha: 0.7)], const Offset(41, 0), const Offset(59, 0))));
    c.drawPath(neck, strokeP(_c(0x8FB3C8), 2.2));
    c.save();
    c.clipPath(body);
    c.drawRect(bodyRect, fillP(_c(0xEAF7FF).withValues(alpha: 0.85)));
    c.drawRect(const Rect.fromLTWH(20, 56, 60, 40), shaderP(lin([_c(0x8BF5A6), _c(0x29B957)], const Offset(0, 56), const Offset(0, 92))));
    c.drawOval(const Rect.fromLTWH(23, 52, 54, 9), fillP(_c(0xB9FAC9)));
    for (var i = 0; i < 5; i++) {
      final phase = (time * 0.7 + i * 0.21) % 1;
      final y = 88 - phase * 30;
      final x = 33.0 + (i * 9) % 32;
      final r = 1.8 + i % 2;
      c.drawCircle(Offset(x, y), r, strokeP(white(0.8), 1.1));
    }
    c.restore();
    c.drawPath(body, strokeP(_c(0x8FB3C8), 2.5));
    final hl = Path()
      ..moveTo(29, 58)
      ..quadraticBezierTo(30, 46, 41, 43);
    c.drawPath(hl, strokeP(white(0.9), 3));
    final cork = rrectP(const Rect.fromLTWH(39, 8, 22, 13), 4);
    c.drawPath(cork, shaderP(lin([_c(0xE2AE74), _c(0xA8703A)], const Offset(0, 8), const Offset(0, 21))));
    c.drawPath(cork, strokeP(_c(0x8A5A2B), 1));
    for (final (x, y, s) in [(80.0, 30.0, 6.0), (17.0, 44.0, 4.5), (74.0, 16.0, 3.5)]) {
      Painter.drawTwinkle(c, Offset(x, y), s);
    }
  }

  static void comb(Canvas c) {
    const lilac = RGB.hex(0xB98CFF);
    final teeth = Path();
    for (var i = 0; i < 12; i++) {
      teeth.addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(13.5 + i * 6.5, 38, 3.8, 33), const Radius.circular(1.9)));
    }
    c.drawPath(teeth, shaderP(lin([lilac.tint(0.2).color, lilac.shade(0.85).color], const Offset(0, 38), const Offset(0, 72))));
    c.drawPath(teeth, strokeP(lilac.shade(0.6).withA(0.7), 0.8));
    final spine = rrectP(const Rect.fromLTWH(9, 27, 82, 17), 8);
    c.drawPath(spine, shaderP(lin([lilac.tint(0.4).color, lilac.color, lilac.shade(0.85).color], const Offset(0, 27), const Offset(0, 44))));
    c.drawPath(spine, strokeP(lilac.shade(0.6).color, 1));
    c.drawPath(rrectP(const Rect.fromLTWH(15, 29.5, 70, 4), 2), fillP(white(0.55)));
  }

  /// A cushioned paddle brush: pink handle, soft lilac pad dotted with bristles.
  static void brush(Canvas c) {
    const pink = RGB.hex(0xF26BA8);
    const pad = RGB.hex(0xD9CCFF);
    // Handle
    final handle = rrectP(const Rect.fromLTWH(42, 52, 16, 44), 8);
    c.drawPath(handle, shaderP(lin([pink.shade(0.8).color, pink.tint(0.25).color, pink.shade(0.78).color], const Offset(42, 0), const Offset(58, 0))));
    c.drawPath(handle, strokeP(pink.shade(0.6).color, 1));
    c.drawPath(rrectP(const Rect.fromLTWH(45.5, 58, 3, 30), 1.5), fillP(white(0.35)));
    c.drawCircle(const Offset(50, 89), 2.4, fillP(pink.shade(0.6).color));
    // Paddle back
    const head = Rect.fromLTWH(22, 4, 56, 56);
    c.drawOval(head, shaderP(lin([pink.tint(0.3).color, pink.color, pink.shade(0.78).color], head.topLeft, head.bottomRight)));
    c.drawOval(head, strokeP(pink.shade(0.6).color, 1.2));
    // Cushion pad
    final cushion = head.deflate(6);
    c.drawOval(cushion, shaderP(rad(cushion.center - const Offset(4, 5), 28, [pad.tint(0.5).color, pad.color, pad.shade(0.85).color])));
    // Bristles with little ball tips
    for (var row = -3; row <= 3; row++) {
      for (var col = -3; col <= 3; col++) {
        final p = cushion.center + Offset(col * 6.2 + (row.isOdd ? 3.1 : 0), row * 6.0);
        final e = (p - cushion.center);
        if ((e.dx * e.dx) / (19 * 19) + (e.dy * e.dy) / (20 * 20) > 1) continue;
        c.drawCircle(p, 1.9, fillP(const RGB.hex(0x5E5870).color));
        c.drawCircle(p - const Offset(0.5, 0.5), 0.7, fillP(white(0.8)));
      }
    }
    c.drawOval(Rect.fromLTWH(head.left + 9, head.top + 5, 16, 7), fillP(white(0.45)));
  }

  static void spray(Canvas c, double squeeze) {
    const teal = RGB.hex(0x22B8C9);
    final bottle = Path()
      ..moveTo(41, 40)
      ..lineTo(59, 40)
      ..quadraticBezierTo(68, 44, 68, 56)
      ..lineTo(68, 86)
      ..quadraticBezierTo(68, 95, 60, 95)
      ..lineTo(40, 95)
      ..quadraticBezierTo(32, 95, 32, 86)
      ..lineTo(32, 56)
      ..quadraticBezierTo(32, 44, 41, 40)
      ..close();
    c.drawPath(bottle, shaderP(lin([_c(0xF2FAFF).withValues(alpha: 0.9), _c(0xCFEAFB).withValues(alpha: 0.9)], const Offset(32, 0), const Offset(68, 0))));
    c.save();
    c.clipPath(bottle);
    c.drawRect(const Rect.fromLTWH(30, 62, 40, 36),
        shaderP(lin([_c(0x8ED3FF).withValues(alpha: 0.75), _c(0x4FAEF0).withValues(alpha: 0.85)], const Offset(0, 62), const Offset(0, 96))));
    c.drawOval(const Rect.fromLTWH(32, 59.5, 36, 5), fillP(_c(0xC6EBFF)));
    c.restore();
    c.drawPath(bottle, strokeP(_c(0x8DB6D2), 2));
    c.drawLine(const Offset(37, 58), const Offset(37, 86), strokeP(white(0.8), 2.5));
    final collar = rrectP(const Rect.fromLTWH(41, 33, 18, 9), 2);
    c.drawPath(collar, shaderP(lin([Colors.white, _c(0xD4DDE6)], const Offset(0, 33), const Offset(0, 42))));
    c.drawPath(collar, strokeP(_c(0x9AA7B4), 0.8));
    final s = squeeze * 4;
    final trig = Path()
      ..moveTo(42, 27)
      ..quadraticBezierTo(32 + s, 32, 33 + s, 49)
      ..quadraticBezierTo(36 + s, 51, 38 + s, 49)
      ..quadraticBezierTo(38 + s, 36, 45, 31)
      ..close();
    c.drawPath(trig, fillP(teal.shade(0.82).color));
    final head = Path()
      ..moveTo(40, 35)
      ..lineTo(40, 19)
      ..quadraticBezierTo(40, 12, 47, 12)
      ..lineTo(63, 12)
      ..quadraticBezierTo(69, 12, 69, 19)
      ..lineTo(69, 35)
      ..close();
    c.drawPath(head, shaderP(lin([teal.tint(0.35).color, teal.color, teal.shade(0.85).color], const Offset(0, 12), const Offset(0, 35))));
    c.drawPath(head, strokeP(teal.shade(0.65).color, 1));
    c.drawPath(rrectP(const Rect.fromLTWH(23, 17, 19, 9), 3), shaderP(lin([teal.tint(0.2).color, teal.shade(0.8).color], const Offset(0, 17), const Offset(0, 26))));
    c.drawPath(rrectP(const Rect.fromLTWH(19.5, 18.5, 5, 6), 1.5), fillP(_c(0x3A4550)));
    c.drawPath(rrectP(const Rect.fromLTWH(45, 15, 18, 3.5), 1.7), fillP(white(0.5)));
  }

  static void shampoo(Canvas c, double press) {
    const mint = RGB.hex(0x2CC9A8);
    final p = press * 4;
    c.drawRect(Rect.fromLTWH(47, 20 + p, 6, 14), shaderP(lin([_c(0xE8EEF2), _c(0xB9C4CE)], const Offset(47, 0), const Offset(53, 0))));
    final pumpHead = rrectP(Rect.fromLTWH(38, 13 + p, 26, 9), 4);
    c.drawPath(pumpHead, shaderP(lin([Colors.white, _c(0xCAD4DE)], Offset(0, 13 + p), Offset(0, 22 + p))));
    c.drawPath(pumpHead, strokeP(_c(0x9AA7B4), 0.8));
    final spout = rrectP(Rect.fromLTWH(60, 15 + p, 19, 5.5), 2.7);
    c.drawPath(spout, shaderP(lin([Colors.white, _c(0xCAD4DE)], Offset(0, 15 + p), Offset(0, 21 + p))));
    c.drawPath(spout, strokeP(_c(0x9AA7B4), 0.8));
    final collar = rrectP(const Rect.fromLTWH(40, 31, 20, 10), 3);
    c.drawPath(collar, shaderP(lin([Colors.white, _c(0xD2DBE4)], const Offset(0, 31), const Offset(0, 41))));
    c.drawPath(collar, strokeP(_c(0x9AA7B4), 0.8));
    final body = rrectP(const Rect.fromLTWH(27, 39, 46, 56), 14);
    c.drawPath(body, shaderP(lin([mint.tint(0.35).color, mint.color, mint.shade(0.82).color], const Offset(27, 0), const Offset(73, 0))));
    c.drawPath(body, strokeP(mint.shade(0.62).color, 1.3));
    c.drawPath(rrectP(const Rect.fromLTWH(31, 44, 7, 42), 3.5), fillP(white(0.35)));
    c.drawPath(rrectP(const Rect.fromLTWH(37, 55, 28, 27), 5), fillP(white(0.92)));
    for (final (x, y, r) in [(45.0, 66.0, 4.5), (55.0, 62.0, 3.2), (53.0, 73.0, 5.0), (44.0, 76.0, 2.4)]) {
      c.drawCircle(Offset(x, y), r, strokeP(_c(0x6CCDF2), 1.2));
    }
  }

  static void dryer(Canvas c) {
    const pink = RGB.hex(0xFF6FAE);
    final cord = Path()
      ..moveTo(67, 88)
      ..quadraticBezierTo(70, 98, 82, 96)
      ..quadraticBezierTo(95, 97, 95, 84);
    c.drawPath(cord, strokeP(_c(0x5D5868), 3));
    final handle = Path()
      ..moveTo(53, 48)
      ..lineTo(70, 48)
      ..lineTo(75, 84)
      ..quadraticBezierTo(74, 92, 61, 89)
      ..close();
    c.drawPath(handle, shaderP(lin([pink.shade(0.92).color, pink.shade(0.75).color], const Offset(53, 0), const Offset(75, 0))));
    c.drawPath(handle, strokeP(pink.shade(0.6).color, 1));
    c.drawPath(rrectP(const Rect.fromLTWH(62, 57, 6, 11), 3), fillP(white(0.85)));
    final nozzle = Path()
      ..moveTo(5, 33)
      ..lineTo(22, 30)
      ..lineTo(22, 52)
      ..lineTo(5, 49)
      ..close();
    c.drawPath(nozzle, shaderP(lin([_c(0x6F6A7C), _c(0x3E3A48)], const Offset(0, 30), const Offset(0, 52))));
    c.drawPath(rrectP(const Rect.fromLTWH(3.5, 32, 4, 18), 2), fillP(_c(0x2C2934)));
    final barrel = rrectP(const Rect.fromLTWH(18, 27, 52, 27), 13);
    c.drawPath(barrel, shaderP(lin([pink.tint(0.4).color, pink.color, pink.shade(0.78).color], const Offset(0, 27), const Offset(0, 54))));
    c.drawPath(barrel, strokeP(pink.shade(0.6).color, 1));
    c.drawPath(rrectP(const Rect.fromLTWH(24, 30.5, 36, 5), 2.5), fillP(white(0.5)));
    const housing = Rect.fromLTWH(50, 19, 44, 44);
    c.drawOval(housing, shaderP(rad(const Offset(64, 32), 30, [pink.tint(0.35).color, pink.color, pink.shade(0.72).color])));
    c.drawOval(housing, strokeP(pink.shade(0.6).color, 1));
    final vent = housing.deflate(9);
    c.drawOval(vent, fillP(pink.shade(0.7).color));
    c.save();
    c.clipPath(ovalP(vent.deflate(2)));
    for (var i = 0; i < 5; i++) {
      c.drawPath(rrectP(Rect.fromLTWH(vent.left, vent.top + 4 + i * 5.2, vent.width, 2.4), 1.2), fillP(_c(0x3E3A48).withValues(alpha: 0.7)));
    }
    c.restore();
    c.drawOval(const Rect.fromLTWH(56, 23, 10, 6), fillP(white(0.45)));
  }

  static void curler(Canvas c, double glow) {
    c.save();
    c.translate(50, 50);
    c.rotate(degToRad(35));
    c.translate(-50, -50);
    const purple = RGB.hex(0x9670FF);
    c.drawLine(const Offset(50, 95), const Offset(50, 102), strokeP(_c(0x5D5868), 4));
    c.drawPath(rrectP(const Rect.fromLTWH(42, 64, 16, 32), 7),
        shaderP(lin([purple.shade(0.78).color, purple.tint(0.3).color, purple.shade(0.75).color], const Offset(42, 0), const Offset(58, 0))));
    for (final y in [72.0, 78.0, 84.0]) {
      c.drawPath(rrectP(Rect.fromLTWH(44, y, 12, 2), 1), fillP(white(0.25)));
    }
    c.drawPath(rrectP(const Rect.fromLTWH(41, 58, 18, 8), 3), shaderP(lin([_c(0xC99A2E), _c(0xFFEAA8), _c(0xC99A2E)], const Offset(41, 0), const Offset(59, 0))));
    final barrel = rrectP(const Rect.fromLTWH(44, 10, 12, 50), 6);
    c.drawPath(barrel, shaderP(lin([_c(0xC98A76), _c(0xFFE2D6), _c(0xE3A693), _c(0xB06F5D)], const Offset(44, 0), const Offset(56, 0))));
    if (glow > 0) c.drawPath(barrel, fillP(_c(0xFF8A4C).withValues(alpha: 0.25 * glow)));
    c.drawPath(barrel, strokeP(_c(0x9A5F4F), 0.8));
    c.drawLine(const Offset(47.5, 15), const Offset(47.5, 55), strokeP(white(0.7), 1.8));
    c.drawPath(rrectP(const Rect.fromLTWH(55.5, 15, 4.5, 41), 2), shaderP(lin([_c(0xE9EDF2), _c(0xA7B1BD)], const Offset(55, 0), const Offset(60, 0))));
    c.drawPath(rrectP(const Rect.fromLTWH(56, 53, 10, 6), 2), fillP(_c(0xA7B1BD)));
    c.drawPath(rrectP(const Rect.fromLTWH(44.5, 3.5, 11, 10), 5), shaderP(lin([_c(0x4A4258), _c(0x2A2534)], const Offset(0, 3), const Offset(0, 13))));
    c.restore();
  }

  static void flatIron(Canvas c, double open) {
    c.save();
    c.translate(50, 50);
    c.rotate(degToRad(20));
    c.translate(-50, -50);
    const hinge = Offset(50, 86);
    c.drawLine(const Offset(50, 90), const Offset(50, 102), strokeP(_c(0x5D5868), 3.5));
    for (final side in [-1.0, 1.0]) {
      c.save();
      c.translate(hinge.dx, hinge.dy);
      c.rotate(degToRad(side * open));
      c.translate(-hinge.dx, -hinge.dy);
      final cx = 50 + side * 7.5;
      final body = rrectP(Rect.fromLTWH(cx - 6.5, 10, 13, 78), 6.5);
      c.drawPath(body, shaderP(lin([_c(0x2C2834), _c(0x5E5870), _c(0x2A2632)], Offset(cx - 6.5, 0), Offset(cx + 6.5, 0))));
      c.drawPath(body, strokeP(_c(0x1C1922), 0.8));
      final plateX = side < 0 ? cx + 6.5 - 4.5 : cx - 6.5;
      c.drawPath(rrectP(Rect.fromLTWH(plateX, 14, 4.5, 38), 1.5), shaderP(lin([_c(0xFFB3D4), _c(0xF06AA6)], Offset(plateX, 0), Offset(plateX + 4.5, 0))));
      c.drawPath(rrectP(Rect.fromLTWH(cx - 3.5, 56, 2, 26), 1), fillP(white(0.3)));
      c.drawPath(rrectP(Rect.fromLTWH(cx - 6.5, 53, 13, 3), 1), fillP(_c(0xFF6FAE)));
      if (side > 0) c.drawPath(rrectP(Rect.fromLTWH(cx - 3, 62, 6, 4), 1.5), fillP(_c(0x7FF0FF)));
      c.restore();
    }
    c.drawCircle(hinge, 5, shaderP(rad(hinge - const Offset(1.5, 1.5), 6, [Colors.white, _c(0xA7B1BD)])));
    c.restore();
  }

  static void colorBrush(Canvas c, Dye dye, bool withBowl) {
    Paint paint(Offset center) => dye.isRainbow ? shaderP(SweepGradient(colors: Dye.rainbowColors).createShader(Rect.fromCircle(center: center, radius: 30))) : fillP(dye.base.color);
    const bowl = RGB.hex(0xFF8FC0);
    if (withBowl) {
      final b = Path()
        ..moveTo(8, 66)
        ..quadraticBezierTo(10, 94, 38, 94)
        ..quadraticBezierTo(66, 94, 68, 66)
        ..close();
      c.drawPath(b, shaderP(lin([bowl.tint(0.2).color, bowl.shade(0.78).color], const Offset(8, 0), const Offset(68, 0))));
      c.drawPath(b, strokeP(bowl.shade(0.6).color, 1));
      const rim = Rect.fromLTWH(7, 58, 62, 15);
      c.drawOval(rim, fillP(bowl.shade(0.82).color));
      c.drawOval(rim, strokeP(bowl.shade(0.6).color, 1));
      c.drawOval(const Rect.fromLTWH(11, 60.5, 54, 10), paint(const Offset(38, 66)));
      c.drawOval(const Rect.fromLTWH(20, 62, 14, 3), fillP(white(0.45)));
    }
    c.drawLine(const Offset(36, 32), const Offset(88, 86), strokeP(_c(0x2B2530), 8));
    c.drawLine(const Offset(40, 34.5), const Offset(86, 82), strokeP(white(0.25), 1.6));
    c.drawLine(const Offset(28, 24), const Offset(37, 33),
        shaderStrokeP(lin([_c(0xF2F4F7), _c(0x9AA4B0)], const Offset(28, 33), const Offset(37, 24)), 10, cap: StrokeCap.butt));
    c.drawLine(const Offset(29, 25), const Offset(13, 9), strokeP(_c(0xF1E6D6), 11, cap: StrokeCap.butt));
    c.drawLine(const Offset(22, 18), const Offset(12, 8), (paint(const Offset(17, 13))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11.5
      ..strokeCap = StrokeCap.round));
  }
}

/// A tool lying on the salon counter. Tap to pick it up.
class ToolSlot extends StatelessWidget {
  final Tool tool;
  final bool selected;
  final Dye dye;
  final VoidCallback onTap;
  const ToolSlot({super.key, required this.tool, required this.selected, required this.dye, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        Haptics.tap();
        SoundFX.shared.play(SoundName.pick);
        onTap();
      },
      child: SizedBox(
        width: 84,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(
            width: 80,
            height: 76,
            // The lifted tool may rise past its slot, like a real object picked up off the counter.
            child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
              Positioned(
                bottom: 2,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: selected ? 34 : 52,
                  height: selected ? 6 : 9,
                  decoration: BoxDecoration(
                    color: black(selected ? 0.1 : 0.18),
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [BoxShadow(color: black(selected ? 0.1 : 0.15), blurRadius: selected ? 10 : 4)],
                  ),
                ),
              ),
              AnimatedSlide(
                offset: Offset(0, selected ? -0.26 : 0),
                duration: const Duration(milliseconds: 350),
                curve: Curves.elasticOut,
                child: AnimatedScale(
                  scale: selected ? 1.14 : 1,
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.elasticOut,
                  child: AnimatedRotation(
                    turns: (selected ? 0 : tool.restAngle) / 360,
                    duration: const Duration(milliseconds: 300),
                    child: SizedBox(width: 74, height: 74, child: ToolIcon(tool: tool, dye: dye)),
                  ),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 2),
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(color: selected ? tool.tint.color : Colors.transparent, borderRadius: BorderRadius.circular(20)),
            child: Text(tool.label, maxLines: 1, style: bubbly(12, color: selected ? Colors.white : Palette.ink.withA(0.6))),
          ),
        ]),
      ),
    );
  }
}

/// The real tool in your hand, with its working end where your finger touches the hair.
class ToolCursor extends StatelessWidget {
  final Tool tool;
  final Dye dye;
  final double time;
  const ToolCursor({super.key, required this.tool, required this.dye, required this.time});

  static const size = 108.0;

  @override
  Widget build(BuildContext context) {
    final tip = tool.tipOffset(size);
    return IgnorePointer(
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: white(0.8), width: 2.5)),
          ),
          Transform.translate(
            offset: -tip,
            child: Transform.rotate(
              angle: degToRad(tool.handAngle),
              child: SizedBox(width: size, height: size, child: ToolIcon(tool: tool, dye: dye, inHand: true, active: true, time: time)),
            ),
          ),
        ]),
      ),
    );
  }
}

/// A soft marble salon counter for the tray.
class CounterTop extends StatelessWidget {
  const CounterTop({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [const RGB.hex(0xFFFDFB).color, const RGB.hex(0xF4EAF0).color]),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [BoxShadow(color: black(0.12), blurRadius: 10, offset: const Offset(0, -2))],
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(30), child: const CustomPaint(painter: _MarblePainter(), size: Size.infinite)),
    );
  }
}

class _MarblePainter extends CustomPainter {
  const _MarblePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = strokeP(const RGB.hex(0xD8BFCC).withA(0.35), 1.1);
    for (var i = 0; i < 7; i++) {
      final y0 = i * size.height / 5 - 20;
      final path = Path()
        ..moveTo(-10, y0)
        ..cubicTo(size.width * 0.3, y0 - 30, size.width * 0.62, y0 + 70, size.width + 10, y0 + 46);
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
