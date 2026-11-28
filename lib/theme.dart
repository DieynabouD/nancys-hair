import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Simple RGB color that can be compared, darkened and lightened.
class RGB {
  final double r, g, b;
  const RGB(this.r, this.g, this.b);
  const RGB.hex(int hex)
      : r = ((hex >> 16) & 0xFF) / 255,
        g = ((hex >> 8) & 0xFF) / 255,
        b = (hex & 0xFF) / 255;

  static int _c(double v) => (v.clamp(0.0, 1.0) * 255).round();

  Color get color => Color.fromARGB(255, _c(r), _c(g), _c(b));
  Color withA(double a) => Color.fromARGB(_c(a), _c(r), _c(g), _c(b));

  RGB shade(double f) => RGB(r * f, g * f, b * f);
  RGB tint(double f) => RGB(r + (1 - r) * f, g + (1 - g) * f, b + (1 - b) * f);
  RGB mix(RGB o, double t) => RGB(r + (o.r - r) * t, g + (o.g - g) * t, b + (o.b - b) * t);

  static RGB hue(double h, {double s = 0.7, double v = 1}) {
    final h6 = (h - h.floorToDouble()) * 6;
    final i = h6.floor();
    final f = h6 - i;
    final p = v * (1 - s), q = v * (1 - f * s), t = v * (1 - (1 - f) * s);
    switch (i % 6) {
      case 0:
        return RGB(v, t, p);
      case 1:
        return RGB(q, v, p);
      case 2:
        return RGB(p, v, t);
      case 3:
        return RGB(p, q, v);
      case 4:
        return RGB(t, p, v);
      default:
        return RGB(v, p, q);
    }
  }

  @override
  bool operator ==(Object other) => other is RGB && other.r == r && other.g == g && other.b == b;

  @override
  int get hashCode => Object.hash(r, g, b);
}

class Palette {
  static const bubblegum = RGB.hex(0xFF6FB5);
  static const lilac = RGB.hex(0xB79CFF);
  static const cream = RGB.hex(0xFFF4E8);
  static const ink = RGB.hex(0x3B2A4A);
}

/// Juicy button colors.
class Candy {
  static const sky = RGB.hex(0x4FB3F6);
  static const sun = RGB.hex(0xFFBE2E);
  static const pink = RGB.hex(0xFF5FA8);
  static const mint = RGB.hex(0x2EC4B6);
  static const cream = RGB.hex(0xFFF3F8);
  static const track = RGB.hex(0xF6D6E6);
}

/// The bubbly rounded lettering used everywhere.
TextStyle bubbly(double size, {Color? color}) => TextStyle(
      fontFamily: 'Fredoka',
      fontSize: size,
      fontWeight: FontWeight.w700,
      fontVariations: const [ui.FontVariation('wght', 650)],
      color: color ?? Palette.ink.color,
      height: 1.1,
    );

class Haptics {
  static void tap() => HapticFeedback.lightImpact();
  static void pop() => HapticFeedback.mediumImpact();
  static void snip() => HapticFeedback.selectionClick();
  static void success() => HapticFeedback.heavyImpact();
}

double degToRad(double d) => d * math.pi / 180;

/// Pastel striped salon wallpaper with a shiny tiled floor.
class SalonBackground extends StatelessWidget {
  const SalonBackground({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.expand(child: CustomPaint(painter: _SalonBackgroundPainter()));
}

class _SalonBackgroundPainter extends CustomPainter {
  const _SalonBackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    canvas.drawRect(all, Paint()..color = const RGB.hex(0xFFE1EE).color);
    final stripe = Paint()..color = Colors.white.withValues(alpha: 0.5);
    for (double x = 0; x < size.width; x += 44) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 22, size.height), stripe);
    }
    final trimY = size.height * 0.08;
    final trim = Paint()..color = const RGB.hex(0xFFB3D4).color;
    for (double sx = 0; sx < size.width + 30; sx += 34) {
      canvas.drawOval(Rect.fromLTWH(sx - 18, trimY - 14, 36, 28), trim);
    }
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, trimY), trim);

    final floorY = size.height * 0.8;
    canvas.drawRect(Rect.fromLTWH(0, floorY, size.width, size.height - floorY), Paint()..color = const RGB.hex(0xFFF4E8).color);
    const tile = 40.0;
    final tilePaint = Paint()..color = const RGB.hex(0xFFD1E3).color;
    var row = 0;
    for (double ty = floorY; ty < size.height; ty += tile) {
      for (double tx = row.isEven ? 0 : tile; tx < size.width; tx += tile * 2) {
        canvas.drawRect(Rect.fromLTWH(tx, ty, tile, tile), tilePaint);
      }
      row++;
    }
    canvas.drawRect(
        Rect.fromLTWH(0, floorY, size.width, size.height - floorY),
        Paint()
          ..shader = ui.Gradient.linear(Offset(0, floorY), Offset(0, floorY + 70),
              [Colors.white.withValues(alpha: 0.45), Colors.white.withValues(alpha: 0)]));
    canvas.drawRect(Rect.fromLTWH(0, floorY - 8, size.width, 10), Paint()..color = const RGB.hex(0xF7BCD5).color);
    canvas.drawRect(
        all,
        Paint()
          ..shader = ui.Gradient.radial(Offset(size.width / 2, size.height * 0.25), size.height * 0.55,
              [Colors.white.withValues(alpha: 0.35), Colors.white.withValues(alpha: 0)]));
    canvas.drawRect(
        all,
        Paint()
          ..shader = ui.Gradient.radial(Offset(size.width / 2, size.height * 0.45), size.height * 0.85,
              [Colors.transparent, Colors.transparent, const RGB.hex(0x8A3A5E).withA(0.12)], [0, 0.41, 1]));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
