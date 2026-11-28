import 'dart:typed_data';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../candy.dart';
import '../character.dart';
import '../models.dart';
import '../painter.dart';
import '../photo.dart';
import '../session.dart';
import '../sound.dart';
import '../theme.dart';
import '../tool_art.dart';

enum SalonMode { hair, style }

class SalonScreen extends StatefulWidget {
  final ClientLook look;
  final VoidCallback onBack;
  const SalonScreen({super.key, required this.look, required this.onBack});

  @override
  State<SalonScreen> createState() => _SalonScreenState();
}

class _SalonScreenState extends State<SalonScreen>
    with TickerProviderStateMixin {
  late final SalonSession session = SalonSession(widget.look);
  final time = ValueNotifier<double>(nowSeconds());
  late final Ticker _ticker;
  double _lastTick = 0;
  SalonMode mode = SalonMode.hair;
  Uint8List? photo;
  late final AnimationController _flash = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );
  final _saveKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    SoundFX.shared.warmUp();
    _ticker = createTicker((_) {
      final now = nowSeconds();
      time.value = now;
      if (now - _lastTick >= 0.033) {
        _lastTick = now;
        session.tick();
      }
    })..start();
  }

  @override
  void dispose() {
    SoundFX.shared.stopDryer();
    _ticker.dispose();
    _flash.dispose();
    time.dispose();
    session.dispose();
    super.dispose();
  }

  void _setMode(SalonMode m) {
    Haptics.tap();
    session.touchEnded();
    setState(() => mode = m);
  }

  Future<void> _takePhoto() async {
    session.touchEnded();
    SoundFX.shared.play(SoundName.clamp);
    _flash.value = 1;
    _flash.animateTo(0, curve: Curves.easeOut);
    session.cheer(1.2);
    final png = await makePhoto(widget.look);
    Haptics.success();
    if (mounted) setState(() => photo = png);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const SalonBackground(),
        SafeArea(
          bottom: false,
          child: LayoutBuilder(
            builder: (context, box) {
              final wide = box.maxWidth > box.maxHeight;
              final stageColumn = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _topBar(),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: StageView(
                        look: widget.look,
                        session: session,
                        mode: mode,
                        time: time,
                      ),
                    ),
                  ),
                ],
              );
              final tray = ListenableBuilder(
                listenable: session,
                builder: (context, _) => _tray(wide),
              );
              if (wide) {
                return Row(
                  children: [
                    Expanded(child: stageColumn),
                    SizedBox(width: 230, child: tray),
                  ],
                );
              }
              return Column(
                children: [
                  Expanded(child: stageColumn),
                  tray,
                ],
              );
            },
          ),
        ),
        IgnorePointer(
          child: AnimatedBuilder(
            animation: _flash,
            builder: (context, _) => Container(color: white(_flash.value)),
          ),
        ),
        if (photo != null) _photoOverlay(photo!),
      ],
    );
  }

  // MARK: Top bar

  Widget _topBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
      child: Row(
        children: [
          RoundButton(
            icon: Icons.home_rounded,
            tint: Candy.sky,
            onTap: widget.onBack,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Center(
              child: FittedBox(fit: BoxFit.scaleDown, child: _modeSwitch()),
            ),
          ),
          const SizedBox(width: 8),
          RoundButton(
            icon: Icons.refresh_rounded,
            tint: Candy.sun,
            onTap: () {
              if (mode == SalonMode.hair) {
                widget.look.resetHair();
                session.clearSuds();
              } else {
                widget.look.resetStyle();
              }
              Haptics.pop();
            },
          ),
          const SizedBox(width: 8),
          RoundButton(
            icon: Icons.photo_camera_rounded,
            tint: Candy.pink,
            onTap: _takePhoto,
          ),
        ],
      ),
    );
  }

  /// A recessed groove with a candy piece that slides to the chosen mode.
  Widget _modeSwitch() {
    const segW = 96.0, segH = 44.0;
    Widget label(SalonMode m, String emoji, String title) {
      final on = mode == m;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _setMode(m),
        child: SizedBox(
          width: segW,
          height: segH,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 0, 6, 5),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(emoji, style: const TextStyle(fontSize: 17)),
                    const SizedBox(width: 4),
                    Text(
                      title,
                      style: on
                          ? candyLabel(Candy.pink, 16)
                          : bubbly(16, color: Candy.pink.shade(0.62).color),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(40),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Candy.track.shade(0.9).color, Candy.track.color],
        ),
        border: Border.all(color: Candy.track.shade(0.78).color, width: 2),
      ),
      child: SizedBox(
        width: segW * 2,
        height: segH,
        child: Stack(
          children: [
            AnimatedPositioned(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutBack,
              left: mode == SalonMode.hair ? 0 : segW,
              top: 0,
              width: segW,
              height: segH,
              child: CustomPaint(
                painter: CandyFacePainter(
                  color: Candy.pink,
                  corner: 17,
                  depth: 5,
                ),
              ),
            ),
            Row(
              children: [
                label(SalonMode.hair, '✂️', 'Hair'),
                label(SalonMode.style, '🎀', 'Style'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // MARK: Tray

  Widget _tray(bool wide) {
    final content = mode == SalonMode.hair ? _hairTray(wide) : _styleTray(wide);
    return Container(
      margin: EdgeInsets.only(top: wide ? 0 : 4, left: wide ? 4 : 0),
      // Don't crop: a picked-up tool rises over the counter's edge.
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const Positioned.fill(child: CounterTop()),
          SafeArea(
            top: false,
            left: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: content,
            ),
          ),
        ],
      ),
    );
  }

  Widget _hairTray(bool wide) {
    final tools = [
      for (final t in Tool.values)
        ToolSlot(
          tool: t,
          selected: session.tool == t,
          dye: session.dye,
          onTap: () => session.tool = t,
        ),
    ];
    final dyes = session.tool == Tool.color ? _dyeRow(wide) : null;
    if (wide) {
      return SingleChildScrollView(
        clipBehavior: Clip.none,
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            if (dyes != null) dyes,
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 4,
              runSpacing: 8,
              children: tools,
            ),
          ],
        ),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (dyes != null) dyes,
        SizedBox(
          height: 112,
          child: ListView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: tools,
          ),
        ),
      ],
    );
  }

  Widget _dyeRow(bool wide) {
    final swatches = [
      for (final d in Dye.palette)
        Padding(
          padding: const EdgeInsets.all(4),
          child: CandyButton(
            color: d.base,
            corner: 19,
            depth: 4,
            isOn: session.dye == d,
            rainbow: d.isRainbow,
            onTap: () {
              Haptics.tap();
              SoundFX.shared.play(SoundName.pop, volume: 0.6);
              session.dye = d;
            },
            child: SizedBox(
              width: 38,
              height: 36,
              child: session.dye == d
                  ? Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 22,
                      shadows: [
                        Shadow(
                          color: d.base.shade(0.45).color,
                          offset: const Offset(0, 1.5),
                        ),
                      ],
                    )
                  : null,
            ),
          ),
        ),
    ];
    if (wide) return Wrap(alignment: WrapAlignment.center, children: swatches);
    return SizedBox(
      height: 54,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: swatches,
      ),
    );
  }

  Widget _styleTray(bool wide) {
    const shirts = [
      RGB.hex(0xFF6FB5),
      RGB.hex(0x7CC8FF),
      RGB.hex(0xFFD45E),
      RGB.hex(0x7FE3C4),
      RGB.hex(0xB79CFF),
      RGB.hex(0xFF9F43),
      RGB.hex(0xE63946),
      RGB.hex(0xFFFFFF),
      RGB.hex(0x2B2D42),
    ];
    final shirtButtons = [
      for (final c in shirts)
        Padding(
          padding: const EdgeInsets.all(4),
          child: CandyButton(
            color: c,
            corner: 14,
            depth: 4,
            isOn: widget.look.shirt == c,
            onTap: () {
              Haptics.tap();
              SoundFX.shared.play(SoundName.pop, volume: 0.6);
              widget.look.setShirt(c);
              session.cheer(0.5);
            },
            child: SizedBox(
              width: 42,
              height: 36,
              child: Center(
                child: TShirtIcon(
                  color: c.r + c.g + c.b > 2.6
                      ? c.shade(0.6).color
                      : Colors.white,
                ),
              ),
            ),
          ),
        ),
    ];
    final accessoryButtons = [
      for (final kind in AccessoryKind.catalog)
        Padding(
          padding: const EdgeInsets.all(4),
          child: CandyButton(
            color: Candy.cream,
            corner: 18,
            depth: 5,
            onTap: () {
              Haptics.pop();
              SoundFX.shared.play(SoundName.pop);
              widget.look.addAccessory(kind);
              session.cheer();
            },
            child: SizedBox(
              width: 56,
              height: 54,
              child: Center(
                child: Text(kind.emoji, style: const TextStyle(fontSize: 30)),
              ),
            ),
          ),
        ),
    ];
    if (wide) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            Wrap(alignment: WrapAlignment.center, children: shirtButtons),
            const SizedBox(height: 8),
            Wrap(alignment: WrapAlignment.center, children: accessoryButtons),
          ],
        ),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: shirtButtons,
          ),
        ),
        SizedBox(
          height: 140,
          child: GridView.count(
            crossAxisCount: 2,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            childAspectRatio: 1.04,
            children: accessoryButtons,
          ),
        ),
      ],
    );
  }

  // MARK: Photo

  Widget _photoOverlay(Uint8List png) {
    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          onTap: () => setState(() => photo = null),
          child: Container(color: black(0.45)),
        ),
        Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.4, end: 1),
            duration: const Duration(milliseconds: 450),
            curve: Curves.elasticOut,
            builder: (context, s, child) =>
                Transform.scale(scale: s, child: child),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Transform.rotate(
                  angle: degToRad(-3),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: black(0.3),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: 300,
                            maxHeight: 380,
                          ),
                          child: Image.memory(png, fit: BoxFit.contain),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          "${widget.look.client.name}'s new look!",
                          style: bubbly(22),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CandyButton(
                      key: _saveKey,
                      color: Candy.pink,
                      corner: 26,
                      depth: 7,
                      onTap: () {
                        Haptics.tap();
                        final box =
                            _saveKey.currentContext?.findRenderObject()
                                as RenderBox?;
                        final origin = box == null
                            ? Rect.zero
                            : box.localToGlobal(Offset.zero) & box.size;
                        sharePhoto(png, widget.look.client.name, origin);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.download_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                            const SizedBox(width: 6),
                            Text('Save', style: candyLabel(Candy.pink, 20)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    CandyButton(
                      color: Candy.sun,
                      corner: 26,
                      depth: 7,
                      onTap: () {
                        Haptics.tap();
                        setState(() => photo = null);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 26,
                          vertical: 12,
                        ),
                        child: Text('Done', style: candyLabel(Candy.sun, 20)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The salon chair: hair tools in Hair mode, draggable accessories in Style mode.
class StageView extends StatefulWidget {
  final ClientLook look;
  final SalonSession session;
  final SalonMode mode;
  final ValueNotifier<double> time;
  const StageView({
    super.key,
    required this.look,
    required this.session,
    required this.mode,
    required this.time,
  });

  @override
  State<StageView> createState() => _StageViewState();
}

class _StageViewState extends State<StageView> {
  final _stageKey = GlobalKey();
  Offset? _dragPoint;

  Offset _local(Offset global) {
    final box = _stageKey.currentContext?.findRenderObject() as RenderBox?;
    return box?.globalToLocal(global) ?? global;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final fit = StageFit(box.biggest);
        final trash = Offset(52, box.maxHeight - 52);
        final hair = widget.mode == SalonMode.hair;
        return SizedBox(
          width: box.maxWidth,
          height: box.maxHeight,
          child: Stack(
            key: _stageKey,
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: hair
                      ? (e) => widget.session.touchMoved(
                          fit.toStage(e.localPosition),
                        )
                      : null,
                  onPointerMove: hair
                      ? (e) => widget.session.touchMoved(
                          fit.toStage(e.localPosition),
                        )
                      : null,
                  onPointerUp: hair ? (_) => widget.session.touchEnded() : null,
                  onPointerCancel: hair
                      ? (_) => widget.session.touchEnded()
                      : null,
                  child: LayeredCharacter(
                    look: widget.look,
                    time: widget.time,
                    session: widget.session,
                    cape: hair,
                    mirror: true,
                  ),
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  ignoring: hair,
                  child: ListenableBuilder(
                    listenable: widget.look,
                    builder: (context, _) => Stack(
                      clipBehavior: Clip.none,
                      children: [
                        for (final a in widget.look.accessories)
                          AccessoryGlyph(
                            key: ValueKey(a.id),
                            acc: a,
                            fit: fit,
                            wrap: (glyph) => _AccessoryHandle(
                              acc: a,
                              look: widget.look,
                              fit: fit,
                              toLocal: _local,
                              trash: trash,
                              onDrag: (p) => setState(() => _dragPoint = p),
                              onCheer: () => widget.session.cheer(),
                              child: glyph,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              if (hair)
                ListenableBuilder(
                  listenable: widget.session,
                  builder: (context, _) {
                    final t = widget.session.touch;
                    if (t == null)
                      return const Positioned(
                        left: 0,
                        top: 0,
                        child: SizedBox.shrink(),
                      );
                    final v = fit.toView(t);
                    return Positioned(
                      left: v.dx - ToolCursor.size / 2,
                      top: v.dy - ToolCursor.size / 2,
                      child: ValueListenableBuilder<double>(
                        valueListenable: widget.time,
                        builder: (context, now, _) => ToolCursor(
                          tool: widget.session.tool,
                          dye: widget.session.dye,
                          time: now,
                        ),
                      ),
                    );
                  },
                ),
              if (!hair && _dragPoint != null)
                Positioned(
                  left: trash.dx - 36,
                  top: trash.dy - 36,
                  child: IgnorePointer(
                    child: _TrashBin(hot: (_dragPoint! - trash).distance < 64),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _AccessoryHandle extends StatefulWidget {
  final PlacedAccessory acc;
  final ClientLook look;
  final StageFit fit;
  final Offset Function(Offset global) toLocal;
  final Offset trash;
  final void Function(Offset?) onDrag;
  final VoidCallback onCheer;
  final Widget child;
  const _AccessoryHandle({
    required this.acc,
    required this.look,
    required this.fit,
    required this.toLocal,
    required this.trash,
    required this.onDrag,
    required this.onCheer,
    required this.child,
  });

  @override
  State<_AccessoryHandle> createState() => _AccessoryHandleState();
}

class _AccessoryHandleState extends State<_AccessoryHandle> {
  Offset _startPos = Offset.zero,
      _startFocal = Offset.zero,
      _lastLocal = Offset.zero;
  double _startScale = 1, _startAngle = 0;
  bool _dragging = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onScaleStart: (d) {
        _startPos = widget.acc.pos;
        _startScale = widget.acc.scale;
        _startAngle = widget.acc.angle;
        _startFocal = d.focalPoint;
        _lastLocal = widget.toLocal(d.focalPoint);
        setState(() => _dragging = true);
        Haptics.tap();
      },
      onScaleUpdate: (d) {
        final a = widget.acc;
        a.pos = _startPos + (d.focalPoint - _startFocal) / widget.fit.scale;
        a.scale = (_startScale * d.scale).clamp(0.3, 4.0);
        a.angle = _startAngle + d.rotation;
        _lastLocal = widget.toLocal(d.focalPoint);
        widget.onDrag(_lastLocal);
        widget.look.styleChanged();
      },
      onScaleEnd: (_) {
        setState(() => _dragging = false);
        widget.onDrag(null);
        if ((_lastLocal - widget.trash).distance < 64) {
          Haptics.pop();
          SoundFX.shared.play(SoundName.pop);
          widget.look.removeAccessory(widget.acc.id);
        } else {
          widget.look.bringToFront(widget.acc.id);
          widget.onCheer();
        }
      },
      child: AnimatedScale(
        scale: _dragging ? 1.1 : 1,
        duration: const Duration(milliseconds: 150),
        child: widget.child,
      ),
    );
  }
}

class _TrashBin extends StatelessWidget {
  final bool hot;
  const _TrashBin({required this.hot});

  @override
  Widget build(BuildContext context) => AnimatedScale(
    scale: hot ? 1.25 : 1,
    duration: const Duration(milliseconds: 200),
    curve: Curves.easeOutBack,
    child: Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: hot ? Colors.red : Palette.ink.withA(0.6),
        border: Border.all(color: Colors.white, width: 4),
      ),
      child: Icon(
        hot ? Icons.delete_rounded : Icons.delete_outline_rounded,
        color: Colors.white,
        size: 32,
      ),
    ),
  );
}
