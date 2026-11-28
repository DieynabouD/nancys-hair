import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'painter.dart';
import 'sound.dart';
import 'theme.dart';

/// A squishy 3D candy surface: glossy face on top of a darker "lip" that gives it depth.
class CandyFacePainter extends CustomPainter {
  final RGB color;
  final double corner, depth, press;
  final bool rainbow;
  CandyFacePainter({required this.color, this.corner = 18, this.depth = 6, this.press = 0, this.rainbow = false});

  @override
  void paint(Canvas c, Size size) {
    final w = size.width, h = size.height - depth;
    if (h <= 0) return;
    final r = Radius.circular(corner);
    final lip = RRect.fromRectAndRadius(Rect.fromLTWH(0, depth, w, h), r);
    c.drawRRect(lip.shift(Offset(0, press > 0.5 ? 1 : 4)),
        Paint()
          ..color = color.shade(0.35).withA(press > 0.5 ? 0.15 : 0.3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    c.drawRRect(lip, fillP(color.shade(0.66).color));
    final top = press * depth * 0.75;
    final faceRect = Rect.fromLTWH(0, top, w, h);
    final face = RRect.fromRectAndRadius(faceRect, r);
    c.drawRRect(
        face,
        rainbow
            ? shaderP(const SweepGradient(colors: Dye.rainbowColors).createShader(faceRect))
            : shaderP(lin([color.tint(0.3).color, color.color, color.shade(0.9).color], faceRect.topCenter, faceRect.bottomCenter)));
    final gloss = RRect.fromRectAndRadius(Rect.fromLTWH(6, top + 4, w - 12, h * 0.42), Radius.circular((corner - 5).clamp(4, 100)));
    c.drawRRect(gloss, shaderP(lin([white(0.7), white(0.06)], gloss.outerRect.topCenter, gloss.outerRect.bottomCenter)));
    c.drawRRect(face.deflate(1), strokeP(white(0.5), 2));
  }

  @override
  bool shouldRepaint(covariant CandyFacePainter o) =>
      o.color != color || o.press != press || o.corner != corner || o.depth != depth || o.rainbow != rainbow;
}

/// Button that looks like a piece of candy and squishes down when tapped.
/// `isOn` keeps it pressed in (used for the selected color / shirt).
class CandyButton extends StatefulWidget {
  final RGB color;
  final double corner, depth;
  final bool isOn, rainbow;
  final VoidCallback onTap;
  final Widget child;
  const CandyButton({super.key, required this.color, this.corner = 18, this.depth = 6, this.isOn = false, this.rainbow = false, required this.onTap, required this.child});

  @override
  State<CandyButton> createState() => _CandyButtonState();
}

class _CandyButtonState extends State<CandyButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final down = _pressed || widget.isOn;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.95 : 1,
        duration: const Duration(milliseconds: 120),
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: down ? 1 : 0),
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutBack,
          builder: (context, v, child) => CustomPaint(
            painter: CandyFacePainter(color: widget.color, corner: widget.corner, depth: widget.depth, press: v, rainbow: widget.rainbow),
            child: Padding(
              padding: EdgeInsets.only(bottom: widget.depth),
              child: Transform.translate(offset: Offset(0, widget.depth * 0.75 * v), child: child),
            ),
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

/// White label text with a little candy-colored drop, so it pops on any button.
TextStyle candyLabel(RGB color, double size) => bubbly(size, color: Colors.white).copyWith(
      shadows: [Shadow(color: color.shade(0.45).withA(0.7), offset: const Offset(0, 1.5))],
    );

/// Square candy icon button (home, reset, camera...).
class RoundButton extends StatelessWidget {
  final IconData icon;
  final RGB tint;
  final double size;
  final VoidCallback onTap;
  const RoundButton({super.key, required this.icon, required this.tint, this.size = 48, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return CandyButton(
      color: tint,
      corner: size * 0.34,
      onTap: () {
        Haptics.tap();
        SoundFX.shared.play(SoundName.pick, volume: 0.6);
        onTap();
      },
      child: SizedBox(
        width: size,
        height: size,
        child: Icon(icon, color: Colors.white, size: size * 0.55, shadows: [Shadow(color: tint.shade(0.45).withA(0.7), offset: const Offset(0, 1.5))]),
      ),
    );
  }
}

/// A little t-shirt shape for the shirt color swatches.
class TShirtIcon extends StatelessWidget {
  final Color color;
  final double size;
  const TShirtIcon({super.key, required this.color, this.size = 22});

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(size, size), painter: _TShirtPainter(color));
}

class _TShirtPainter extends CustomPainter {
  final Color color;
  _TShirtPainter(this.color);

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final p = Path()
      ..moveTo(w * 0.35, h * 0.08)
      ..quadraticBezierTo(w * 0.5, h * 0.22, w * 0.65, h * 0.08)
      ..lineTo(w * 0.98, h * 0.3)
      ..lineTo(w * 0.84, h * 0.48)
      ..lineTo(w * 0.76, h * 0.42)
      ..lineTo(w * 0.76, h * 0.94)
      ..lineTo(w * 0.24, h * 0.94)
      ..lineTo(w * 0.24, h * 0.42)
      ..lineTo(w * 0.16, h * 0.48)
      ..lineTo(w * 0.02, h * 0.3)
      ..close();
    c.drawPath(p, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _TShirtPainter o) => o.color != color;
}
