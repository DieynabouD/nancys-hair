import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'painter.dart';
import 'theme.dart';

/// Hand-drawn versions of accessories, in the same soft, shaded style as the tools.
class AccessoryArt {
  /// Accessories that have a drawn version.
  static bool hasArt(String emoji) => emoji == '👑';

  /// Draws `acc` centered on its position (stage coordinates).
  static void draw(Canvas c, PlacedAccessory acc) {
    c.save();
    c.translate(acc.pos.dx, acc.pos.dy);
    c.rotate(acc.angle);
    final s = acc.size * acc.scale / 100; // art is drawn in a 100-wide box
    c.scale(s);
    switch (acc.emoji) {
      case '👑':
        _crown(c);
    }
    c.restore();
  }

  /// A shiny gold crown with five jewel-tipped points and a jewelled band.
  static void _crown(Canvas c) {
    const gold = RGB.hex(0xFFC93C);
    const deep = RGB.hex(0xC98A12);

    // Soft shadow on the hair underneath
    c.drawOval(const Rect.fromLTWH(-46, 22, 92, 16), Paint()
      ..color = black(0.18)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));

    // Crown body: band plus five points
    final body = Path()
      ..moveTo(-44, 30)
      ..lineTo(-48, -14)
      ..lineTo(-27, 4)
      ..lineTo(-20, -26)
      ..lineTo(-6, 0)
      ..lineTo(0, -36)
      ..lineTo(6, 0)
      ..lineTo(20, -26)
      ..lineTo(27, 4)
      ..lineTo(48, -14)
      ..lineTo(44, 30)
      ..quadraticBezierTo(0, 37, -44, 30)
      ..close();
    c.drawPath(body, shaderP(lin([gold.tint(0.45).color, gold.color, deep.color], const Offset(0, -36), const Offset(0, 34))));
    // Side shading for a rounded, 3D look
    c.save();
    c.clipPath(body);
    c.drawRect(const Rect.fromLTWH(-50, -40, 100, 80),
        shaderP(lin([black(0.18), black(0), black(0), black(0.2)], const Offset(-50, 0), const Offset(50, 0), [0, 0.3, 0.7, 1])));
    c.restore();
    c.drawPath(body, strokeP(deep.shade(0.75).color, 2.2));

    // Band
    final band = Path()
      ..moveTo(-45, 14)
      ..quadraticBezierTo(0, 20, 45, 14)
      ..lineTo(44, 30)
      ..quadraticBezierTo(0, 37, -44, 30)
      ..close();
    c.drawPath(band, shaderP(lin([gold.tint(0.2).color, deep.color], const Offset(0, 14), const Offset(0, 34))));
    c.drawPath(band, strokeP(deep.shade(0.75).color, 1.6));
    // Little dotted trim along the band
    for (var i = -4; i <= 4; i++) {
      final x = i * 9.5;
      final y = 15.5 + 0.0027 * x * x;
      c.drawCircle(Offset(x, y), 1.4, fillP(gold.tint(0.7).color));
    }

    // Jewels on the band
    _jewel(c, const Offset(0, 25), 6.5, const RGB.hex(0x2EC4B6));
    _jewel(c, const Offset(-24, 24), 4.6, const RGB.hex(0xFF5FA8));
    _jewel(c, const Offset(24, 24), 4.6, const RGB.hex(0xFF5FA8));
    _jewel(c, const Offset(-38, 23), 3.2, const RGB.hex(0x9670FF));
    _jewel(c, const Offset(38, 23), 3.2, const RGB.hex(0x9670FF));

    // Pearls on the five points
    for (final p in const [Offset(-48, -16), Offset(-20, -28), Offset(0, -38), Offset(20, -28), Offset(48, -16)]) {
      c.drawCircle(p, 4.6, shaderP(rad(p - const Offset(1.5, 1.5), 5.5, [Colors.white, const RGB.hex(0xFFF3D6).color, const RGB.hex(0xE6C98F).color])));
      c.drawCircle(p, 4.6, strokeP(deep.shade(0.8).withA(0.6), 0.9));
    }

    // Shine streak
    final shine = Path()
      ..moveTo(-36, -2)
      ..quadraticBezierTo(-32, 6, -30, 12);
    c.drawPath(shine, strokeP(white(0.75), 2.6));
    final shine2 = Path()
      ..moveTo(-4, -18)
      ..lineTo(-2, -6);
    c.drawPath(shine2, strokeP(white(0.6), 2));
  }

  /// A faceted, sparkly gemstone.
  static void _jewel(Canvas c, Offset at, double r, RGB color) {
    final gem = Path();
    for (var i = 0; i < 6; i++) {
      final a = math.pi / 6 + i * math.pi / 3;
      final p = at + Offset(math.cos(a) * r, math.sin(a) * r * 1.1);
      i == 0 ? gem.moveTo(p.dx, p.dy) : gem.lineTo(p.dx, p.dy);
    }
    gem.close();
    c.drawPath(gem, shaderP(rad(at - Offset(r * 0.35, r * 0.4), r * 1.3, [color.tint(0.6).color, color.color, color.shade(0.6).color])));
    c.drawPath(gem, strokeP(color.shade(0.45).color, 0.9));
    c.drawCircle(at - Offset(r * 0.35, r * 0.4), r * 0.28, fillP(white(0.9)));
  }
}

/// Paints the drawn accessories of a look on the stage.
class DrawnAccessoriesPainter extends CustomPainter {
  final ClientLook look;
  DrawnAccessoriesPainter(this.look) : super(repaint: look);

  @override
  void paint(Canvas canvas, Size size) {
    final fit = StageFit(size);
    canvas.save();
    fit.apply(canvas);
    for (final a in look.accessories) {
      if (AccessoryArt.hasArt(a.emoji)) AccessoryArt.draw(canvas, a);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant DrawnAccessoriesPainter o) => o.look != look;
}
