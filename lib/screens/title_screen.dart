import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../candy.dart';
import '../character.dart';
import '../models.dart';
import '../painter.dart';
import '../theme.dart';
import '../tool_art.dart';

class TitleScreen extends StatefulWidget {
  final GameStore store;
  final VoidCallback onPlay;
  const TitleScreen({super.key, required this.store, required this.onPlay});

  @override
  State<TitleScreen> createState() => _TitleScreenState();
}

class _TitleScreenState extends State<TitleScreen> with SingleTickerProviderStateMixin {
  final time = ValueNotifier<double>(nowSeconds());
  late final Ticker _ticker = createTicker((_) => time.value = nowSeconds())..start();

  @override
  void dispose() {
    _ticker.dispose();
    time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: [
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [const RGB.hex(0xFF8CC6).color, const RGB.hex(0xB79CFF).color]),
        ),
      ),
      FloatingDoodles(time: time),
      SafeArea(
        child: LayoutBuilder(builder: (context, box) {
          final wide = box.maxWidth > box.maxHeight;
          final character = ValueListenableBuilder<double>(
            valueListenable: time,
            builder: (context, t, child) => Transform.translate(offset: Offset(0, math.sin(t * 2) * 5), child: child),
            child: ShaderMask(
              shaderCallback: (r) => const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [Colors.black, Colors.black, Colors.transparent], stops: [0, 0.75, 1]).createShader(r),
              blendMode: BlendMode.dstIn,
              child: LayeredCharacter(look: widget.store.titleLook, time: time, showAccessories: true, drawnAccessories: true),
            ),
          );
          final controls = Column(mainAxisSize: MainAxisSize.min, children: [
            BouncyTitle(time: time),
            const SizedBox(height: 26),
            CandyButton(
              color: Candy.mint,
              corner: 34,
              depth: 10,
              onTap: () {
                Haptics.pop();
                widget.onPlay();
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 44, vertical: 12),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.play_arrow_rounded, color: Colors.white, size: 44, shadows: [Shadow(color: Candy.mint.shade(0.45).withA(0.7), offset: const Offset(0, 1.5))]),
                  const SizedBox(width: 6),
                  Text('Play', style: candyLabel(Candy.mint, 34)),
                ]),
              ),
            ),
            const SizedBox(height: 22),
            const PulseHint(),
          ]);
          if (wide) {
            return Row(children: [
              SizedBox(width: box.maxHeight * 0.75, height: box.maxHeight * 0.95, child: character),
              Expanded(child: Center(child: controls)),
            ]);
          }
          return Column(children: [
            const Spacer(),
            SizedBox(width: math.min(box.maxWidth * 0.8, 340), height: math.min(box.maxHeight * 0.5, 420), child: character),
            controls,
            const Spacer(),
          ]);
        }),
      ),
    ]);
  }
}

class PulseHint extends StatefulWidget {
  const PulseHint({super.key});

  @override
  State<PulseHint> createState() => _PulseHintState();
}

class _PulseHintState extends State<PulseHint> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
        scale: Tween(begin: 0.95, end: 1.05).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
        child: Text('Snip • Curl • Color • Sparkle', style: bubbly(16, color: white(0.9))),
      );
}

class BouncyTitle extends StatelessWidget {
  final ValueListenable<double> time;
  const BouncyTitle({super.key, required this.time});

  static final _colors = [Colors.white, const RGB.hex(0xFFF3A0).color, Colors.white, const RGB.hex(0xC9F7E8).color];

  Widget _word(String word, double size, double t, int offset) {
    final chars = word.characters.toList();
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 0; i < chars.length; i++)
        Transform.translate(
          offset: Offset(0, math.sin(t * 3 + (i + offset) * 0.55) * size * 0.07),
          child: Transform.rotate(
            angle: degToRad(math.sin(t * 2 + i) * 4),
            child: Text(chars[i],
                style: bubbly(size, color: _colors[(i + offset) % _colors.length])
                    .copyWith(shadows: [Shadow(color: const RGB.hex(0xD9488F).color, offset: Offset(0, size * 0.07))])),
          ),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<double>(
        valueListenable: time,
        builder: (context, t, _) => Column(mainAxisSize: MainAxisSize.min, children: [
          _word("Nancy's", 44, t, 0),
          Transform.translate(offset: const Offset(0, -6), child: _word('Hair', 78, t, 8)),
        ]),
      );
}

// MARK: - Floating drawn doodles behind the title

enum DoodleKind { tool, bubble, heart, sparkle, bow }

class Doodle {
  final DoodleKind kind;
  final Tool? tool;
  final double size;
  const Doodle(this.kind, this.size, [this.tool]);
}

class FloatingDoodles extends StatelessWidget {
  final ValueListenable<double> time;
  const FloatingDoodles({super.key, required this.time});

  static const items = [
    Doodle(DoodleKind.tool, 56, Tool.scissors), Doodle(DoodleKind.bubble, 30), Doodle(DoodleKind.heart, 30),
    Doodle(DoodleKind.tool, 58, Tool.comb), Doodle(DoodleKind.sparkle, 26), Doodle(DoodleKind.tool, 62, Tool.dryer),
    Doodle(DoodleKind.bow, 44), Doodle(DoodleKind.bubble, 20), Doodle(DoodleKind.tool, 60, Tool.curler),
    Doodle(DoodleKind.heart, 22), Doodle(DoodleKind.tool, 50, Tool.shampoo), Doodle(DoodleKind.sparkle, 20),
    Doodle(DoodleKind.tool, 52, Tool.spray), Doodle(DoodleKind.bubble, 26),
  ];

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(builder: (context, box) {
        final glyphs = [for (final d in items) Opacity(opacity: 0.7, child: SizedBox(width: d.size, height: d.size, child: _doodle(d)))];
        return ValueListenableBuilder<double>(
          valueListenable: time,
          builder: (context, t, _) {
            return Stack(children: [
              for (var i = 0; i < items.length; i++)
                () {
                  final speed = 16.0 + (i * 7 % 13);
                  final h = box.maxHeight + 140;
                  final y = h - ((t * speed + i * 151) % h) - 70;
                  final x = (i / items.length) * box.maxWidth + math.sin(t * 0.7 + i) * 22 + 18;
                  final angle = degToRad(math.sin(t * 0.6 + i * 1.3) * 16 + (i * 37 % 50) - 25);
                  return Positioned(
                    left: x - items[i].size / 2,
                    top: y - items[i].size / 2,
                    child: Transform.rotate(angle: angle, child: glyphs[i]),
                  );
                }(),
            ]);
          },
        );
      }),
    );
  }

  Widget _doodle(Doodle d) {
    if (d.kind == DoodleKind.tool) return ToolIcon(tool: d.tool!);
    return CustomPaint(painter: _DoodlePainter(d.kind));
  }
}

class _DoodlePainter extends CustomPainter {
  final DoodleKind kind;
  _DoodlePainter(this.kind);

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final center = Offset(w / 2, h / 2);
    switch (kind) {
      case DoodleKind.bubble:
        c.drawCircle(center, w / 2, shaderP(rad(center, w / 2, [white(0.15), const RGB.hex(0xD8F2FF).withA(0.45)])));
        c.drawCircle(center, w / 2, strokeP(white(0.9), 1.6));
        c.drawOval(Rect.fromCenter(center: center - Offset(w * 0.18, h * 0.2), width: w * 0.26, height: h * 0.16), fillP(white(0.9)));
      case DoodleKind.heart:
        final p = Path()
          ..moveTo(w / 2, h * 0.92)
          ..cubicTo(w * 0.3, h * 0.75, 0, h * 0.55, w * 0.02, h * 0.32)
          ..cubicTo(w * 0.05, 0, w * 0.42, 0, w / 2, h * 0.2)
          ..cubicTo(w * 0.58, 0, w * 0.95, 0, w * 0.98, h * 0.32)
          ..cubicTo(w, h * 0.55, w * 0.7, h * 0.75, w / 2, h * 0.92)
          ..close();
        c.drawPath(p, shaderP(lin([const RGB.hex(0xFF9CCB).color, const RGB.hex(0xFF4F9A).color], Offset(w / 2, 0), Offset(w / 2, h))));
        c.drawPath(p, strokeP(white(0.9), 1.8));
        c.drawOval(Rect.fromCenter(center: Offset(w * 0.3, h * 0.3), width: w * 0.24, height: h * 0.14), fillP(white(0.7)));
      case DoodleKind.sparkle:
        Painter.drawTwinkle(c, center, w / 2);
      case DoodleKind.bow:
        c.save();
        c.scale(w / 100, h / 100);
        const pink = RGB.hex(0xFF6FB5);
        for (final side in [-1.0, 1.0]) {
          final loop = Path()
            ..moveTo(50, 50)
            ..cubicTo(50 + side * 18, 20, 50 + side * 40, 8, 50 + side * 44, 26)
            ..cubicTo(50 + side * 48, 50, 50 + side * 22, 66, 50, 50)
            ..close();
          c.drawPath(loop, shaderP(lin([pink.tint(0.35).color, pink.color, pink.shade(0.8).color], const Offset(50, 14), const Offset(50, 64))));
          c.drawPath(loop, strokeP(pink.shade(0.65).color, 1.5));
          final tail = Path()
            ..moveTo(50 + side * 4, 54)
            ..lineTo(50 + side * 26, 88)
            ..lineTo(50 + side * 14, 86)
            ..lineTo(50 + side * 2, 60)
            ..close();
          c.drawPath(tail, fillP(pink.shade(0.88).color));
        }
        c.drawPath(rrectP(const Rect.fromLTWH(42, 40, 16, 20), 6), shaderP(lin([pink.tint(0.3).color, pink.shade(0.8).color], const Offset(50, 40), const Offset(50, 60))));
        c.drawOval(const Rect.fromLTWH(24, 24, 10, 5), fillP(white(0.6)));
        c.restore();
      case DoodleKind.tool:
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _DoodlePainter o) => o.kind != kind;
}
