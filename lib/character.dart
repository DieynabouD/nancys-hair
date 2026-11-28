import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'accessory_art.dart';
import 'models.dart';
import 'painter.dart';
import 'session.dart';

/// A still picture of a client (used on the picker cards).
class CharacterArt extends StatelessWidget {
  final ClientLook look;
  const CharacterArt({super.key, required this.look});

  @override
  Widget build(BuildContext context) => RepaintBoundary(child: CustomPaint(painter: _StillPainter(look), size: Size.infinite));
}

class _StillPainter extends CustomPainter {
  final ClientLook look;
  _StillPainter(this.look) : super(repaint: look);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final fit = StageFit(size);
    canvas.save();
    fit.apply(canvas);
    Painter.draw(canvas, look);
    Painter.drawAccessories(canvas, look.accessories);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _StillPainter o) => o.look != look;
}

/// A live, animated client drawn in layers: the detailed hair only redraws when the hair changes,
/// while the face (blinking, looking around, expressions) and effects animate every frame.
class LayeredCharacter extends StatelessWidget {
  final ClientLook look;
  final ValueListenable<double> time;
  final SalonSession? session;
  final bool cape, mirror, showAccessories;

  /// Draw accessories as artwork (where available) instead of emoji.
  final bool drawnAccessories;
  const LayeredCharacter({
    super.key,
    required this.look,
    required this.time,
    this.session,
    this.cape = false,
    this.mirror = false,
    this.showAccessories = false,
    this.drawnAccessories = false,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final fit = StageFit(box.biggest);
      return Stack(fit: StackFit.expand, children: [
        RepaintBoundary(child: CustomPaint(painter: _BackPainter(look, fit, cape, mirror))),
        RepaintBoundary(child: CustomPaint(painter: _FacePainter(look, fit, session, time))),
        RepaintBoundary(child: CustomPaint(painter: _FrontPainter(look, fit))),
        RepaintBoundary(child: CustomPaint(painter: _TopPainter(fit, session, time))),
        if (showAccessories && drawnAccessories) RepaintBoundary(child: CustomPaint(painter: DrawnAccessoriesPainter(look))),
        if (showAccessories)
          ListenableBuilder(
            listenable: look,
            builder: (context, _) => Stack(children: [
              for (final a in look.accessories)
                if (!(drawnAccessories && AccessoryArt.hasArt(a.emoji))) AccessoryGlyph(acc: a, fit: fit),
            ]),
          ),
      ]);
    });
  }
}

/// An accessory emoji placed on the stage.
class AccessoryGlyph extends StatelessWidget {
  final PlacedAccessory acc;
  final StageFit fit;
  final Widget Function(Widget)? wrap;
  const AccessoryGlyph({super.key, required this.acc, required this.fit, this.wrap});

  @override
  Widget build(BuildContext context) {
    final v = fit.toView(acc.pos);
    Widget glyph = Padding(
      padding: const EdgeInsets.all(10),
      child: Transform.rotate(
        angle: acc.angle,
        child: Text(acc.emoji,
            style: TextStyle(fontSize: acc.size * acc.scale * fit.scale, shadows: const [Shadow(color: Color(0x38000000), blurRadius: 3, offset: Offset(0, 3))])),
      ),
    );
    if (wrap != null) glyph = wrap!(glyph);
    return Positioned(left: v.dx, top: v.dy, child: FractionalTranslation(translation: const Offset(-0.5, -0.5), child: glyph));
  }
}

class _BackPainter extends CustomPainter {
  final ClientLook look;
  final StageFit fit;
  final bool cape, mirror;
  _BackPainter(this.look, this.fit, this.cape, this.mirror) : super(repaint: look);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    canvas.save();
    fit.apply(canvas);
    Painter.drawBackLayer(canvas, look.client, look.strands, look.shirt, cape: cape, mirror: mirror);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BackPainter o) =>
      o.look != look || o.cape != cape || o.mirror != mirror || o.fit.scale != fit.scale || o.fit.offset != fit.offset;
}

class _FrontPainter extends CustomPainter {
  final ClientLook look;
  final StageFit fit;
  _FrontPainter(this.look, this.fit) : super(repaint: look);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    canvas.save();
    fit.apply(canvas);
    Painter.drawFrontLayer(canvas, look.strands);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FrontPainter o) => o.look != look || o.fit.scale != fit.scale || o.fit.offset != fit.offset;
}

class _FacePainter extends CustomPainter {
  final ClientLook look;
  final StageFit fit;
  final SalonSession? session;
  final ValueListenable<double> time;
  _FacePainter(this.look, this.fit, this.session, this.time) : super(repaint: time);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final t = time.value;
    canvas.save();
    fit.apply(canvas);
    Painter.drawFaceLayer(canvas, look.client, session?.fx(t), t);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FacePainter o) => true;
}

class _TopPainter extends CustomPainter {
  final StageFit fit;
  final SalonSession? session;
  final ValueListenable<double> time;
  _TopPainter(this.fit, this.session, this.time) : super(repaint: time);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final s = session;
    if (s == null) return;
    final t = time.value;
    canvas.save();
    fit.apply(canvas);
    Painter.drawTopLayer(canvas, s.fx(t), t);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TopPainter o) => true;
}
