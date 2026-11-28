import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'hair_engine.dart';
import 'models.dart';
import 'sound.dart';
import 'theme.dart';

/// Live state while a client is in the chair: the selected tool, the finger, effects and reactions.
class SalonSession extends ChangeNotifier {
  final ClientLook look;
  Tool _tool = Tool.scissors;
  Dye _dye = Dye.palette.first;
  Offset? touch;
  final List<Particle> particles = [];
  final List<Clump> clumps = [];
  final List<Sud> suds = [];
  Mood reaction = Mood.smile;
  double reactionUntil = 0;
  Mood restingMood = Mood.smile;

  Offset? _lastTouch;
  double _lastHaptic = 0;
  int _tickCount = 0;
  final int _fullHair;
  final _rand = math.Random();

  SalonSession(this.look) : _fullHair = HairEngine.makeStrands(look.client).fold(0, (n, s) => n + s.colors.length);

  Tool get tool => _tool;
  set tool(Tool t) {
    _tool = t;
    notifyListeners();
  }

  Dye get dye => _dye;
  set dye(Dye d) {
    _dye = d;
    notifyListeners();
  }

  FX fx(double now) => FX(
        lookTarget: touch,
        mood: now < reactionUntil ? reaction : restingMood,
        particles: particles,
        clumps: clumps,
        suds: suds,
        now: now,
      );

  void cheer([double seconds = 0.9]) => react(Mood.happy, seconds);

  /// Show an expression for a moment.
  void react(Mood mood, double seconds) {
    reaction = mood;
    reactionUntil = nowSeconds() + seconds;
  }

  void clearSuds() => suds.clear();

  void _updateRestingMood() {
    final total = look.strands.fold<int>(0, (n, s) => n + s.colors.length);
    final wet = look.strands.fold<double>(0, (n, s) => n + s.wet) / math.max(1, look.strands.length);
    if (_fullHair > 150 && total < _fullHair * 0.3) {
      restingMood = Mood.worried;
    } else if (wet > 0.35) {
      restingMood = Mood.grumpy;
    } else {
      restingMood = Mood.smile;
    }
  }

  bool _isOnFace(Offset p) {
    const c = Stage.headCenter;
    final dx = (p.dx - c.dx) / 62, dy = (p.dy - (c.dy + 35)) / 48;
    return dx * dx + dy * dy < 1;
  }

  bool _nearHead(Offset p, double extra) => dist(p, Stage.headCenter) < Stage.headRadius + extra;

  void _buzz(double now, void Function() feel) {
    if (now - _lastHaptic <= 0.08) return;
    _lastHaptic = now;
    feel();
  }

  // MARK: Touch

  void touchMoved(Offset p) {
    final now = nowSeconds();
    final sfx = SoundFX.shared;
    // Tickle! Touching their face makes them giggle.
    if (_lastTouch == null && tool != Tool.spray && tool != Tool.dryer && _isOnFace(p)) {
      react(Mood.happy, 0.8);
      Haptics.pop();
    }
    if (_lastTouch == null && tool == Tool.dryer) sfx.startDryer();

    if (tool == Tool.scissors) {
      final pieces = HairEngine.cut(look.strands, _lastTouch ?? p, p, now);
      // Snip-snip in rhythm while the scissors move; a little faster when actually cutting.
      sfx.play(SoundName.snip, volume: pieces.isEmpty ? 0.6 : 1, minGap: pieces.isEmpty ? 0.22 : 0.12);
      if (pieces.isNotEmpty) {
        look.hairChanged();
        clumps.addAll(pieces);
        if (clumps.length > 160) clumps.removeRange(0, clumps.length - 160);
        react(Mood.surprised, 0.5);
        _buzz(now, Haptics.snip);
      }
    } else if ((tool == Tool.comb || tool == Tool.brush) && _lastTouch != null) {
      // The comb smooths as it moves hair; the brush just moves it.
      if (HairEngine.comb(look.strands, p, p - _lastTouch!, radius: tool == Tool.brush ? 56 : 48, smooth: tool == Tool.comb)) {
        look.hairChanged();
        react(Mood.blissful, 0.6);
        sfx.play(tool == Tool.brush ? SoundName.brush : SoundName.comb, volume: 0.8, minGap: tool == Tool.brush ? 0.2 : 0.16);
        _buzz(now, Haptics.tap);
      }
    }
    _lastTouch = p;
    touch = p;
    notifyListeners();
  }

  void touchEnded() {
    SoundFX.shared.stopDryer();
    touch = null;
    _lastTouch = null;
    notifyListeners();
  }

  // MARK: Every tick (~30 times a second)

  void tick() {
    final now = nowSeconds();
    _tickCount++;
    particles.removeWhere((p) => now - p.born > p.life);
    clumps.removeWhere((c) => now - c.born > 1.3);
    suds.removeWhere((s) => now - s.born > s.life);
    _airDry(now);
    if (_tickCount % 15 == 0) _updateRestingMood();

    final p = touch;
    if (p == null) return;
    final strands = look.strands;
    final sfx = SoundFX.shared;
    var changed = false;
    switch (tool) {
      case Tool.scissors:
      case Tool.comb:
      case Tool.brush:
        return; // these follow your finger's movement (see touchMoved)
      case Tool.grow:
        if (_tickCount.isOdd) return;
        changed = HairEngine.grow(strands, p);
        if (changed) {
          _spawn(2, p, ParticleKind.dot, const [RGB.hex(0xFFE066), RGB.hex(0x9CF29C), RGB.hex(0xFFFFFF)], 40, 100, -60, 2, 4.5, 0.7);
          react(Mood.amazed, 0.8);
          sfx.play(SoundName.sparkle, volume: 0.7, minGap: 0.35);
          _buzz(now, Haptics.tap);
        }
      case Tool.spray:
        changed = HairEngine.adjust(strands, p, 48, (s) => s.wet = math.min(1, s.wet + 0.12));
        _spawn(4, p, ParticleKind.mist, const [RGB.hex(0xCFEFFF), RGB.hex(0xFFFFFF)], 30, 120, 60, 2, 5, 0.5);
        sfx.play(SoundName.spray, volume: 0.8, minGap: 0.24);
        _rinseSuds(p, 52, now);
        if (changed || _nearHead(p, 30)) react(Mood.scrunched, 0.5);
        if (changed) _buzz(now, Haptics.tap);
      case Tool.shampoo:
        // Shampoo washes dye out and gets hair wet and foamy.
        final washed = HairEngine.paint(strands, p, 34, (s, _) => s.natural);
        final wetted = HairEngine.adjust(strands, p, 34, (s) => s.wet = math.min(1, s.wet + 0.06));
        changed = washed || wetted;
        if (changed) _lather(p, now);
        if (_tickCount % 3 == 0) {
          _spawn(1, p, ParticleKind.bubble, const [RGB.hex(0xFFFFFF)], 20, 60, -40, 4, 9, 1.2);
        }
        if (changed) {
          react(Mood.blissful, 0.7);
          sfx.play(SoundName.squish, volume: 0.8, minGap: 0.12);
          _buzz(now, Haptics.tap);
        }
      case Tool.dryer:
        // Dries wet hair first, then blows dry hair up into a fluffy shape.
        changed = HairEngine.adjust(strands, p, 56, (s) {
          if (s.wet > 0.02) {
            s.wet = math.max(0, s.wet - 0.06);
          } else {
            s.volume = math.min(1, s.volume + 0.035);
          }
        });
        _spawn(2, p, ParticleKind.mist, const [RGB.hex(0xFFF1DE), RGB.hex(0xFFFFFF)], 100, 200, -30, 3, 6, 0.35);
        _rinseSuds(p, 58, now);
        if (changed || _nearHead(p, 70)) react(Mood.windswept, 0.4);
      case Tool.curler:
        changed = HairEngine.adjust(strands, p, 40, (s) {
          s.curl = math.min(1, s.curl + 0.05);
          s.wet = math.max(0, s.wet - 0.03);
        });
        if (changed) {
          _spawn(1, p, ParticleKind.steam, const [RGB.hex(0xFFFFFF)], 10, 40, -80, 4, 7, 0.8);
          react(Mood.happy, 0.6);
          sfx.play(SoundName.sizzle, volume: 0.8, minGap: 0.34);
        }
      case Tool.straightener:
        // The flat iron presses curls and frizz flat (and dries as it goes).
        changed = HairEngine.adjust(strands, p, 42, (s) {
          s.curl = math.max(0, s.curl - 0.08);
          s.volume = math.max(0, s.volume - 0.05);
          s.wet = math.max(0, s.wet - 0.04);
        });
        if (changed) {
          if (_tickCount.isEven) _spawn(1, p, ParticleKind.steam, const [RGB.hex(0xFFFFFF)], 10, 40, -80, 4, 7, 0.8);
          react(Mood.blissful, 0.6);
          sfx.play(SoundName.clamp, volume: 0.8, minGap: 0.4);
          sfx.play(SoundName.sizzle, volume: 0.6, minGap: 0.34);
          _buzz(now, Haptics.tap);
        }
      case Tool.color:
        final d = dye;
        changed = HairEngine.paint(strands, p, 26, (_, pt) => d.colorAt(pt));
        _spawn(3, p, ParticleKind.dot, [d.colorAt(p), d.colorAt(p + const Offset(0, 30))], 20, 80, 140, 2, 4.5, 0.6);
        if (changed) {
          react(Mood.happy, 0.6);
          sfx.play(SoundName.splat, volume: 0.8, minGap: 0.13);
          _buzz(now, Haptics.tap);
        }
    }
    if (changed) look.hairChanged();
  }

  /// Wet hair drips and slowly dries by itself.
  void _airDry(double now) {
    if (_tickCount % 15 == 0 && look.strands.any((s) => s.wet > 0)) {
      for (final s in look.strands) {
        if (s.wet > 0) {
          s.wet = math.max(0, s.wet - 0.012);
          HairEngine.rebuild(s);
        }
      }
      look.hairChanged();
    }
    if (_tickCount % 3 == 0) {
      final drippy = look.strands.where((s) => s.wet > 0.3 && s.points.length > 3).toList();
      if (drippy.isNotEmpty) {
        final tip = drippy[_rand.nextInt(drippy.length)].points.last;
        particles.add(Particle(tip, Offset(_rand.nextDouble() * 12 - 6, 20), 650, const RGB.hex(0x9EDCFF), now, 0.9,
            2.5 + _rand.nextDouble() * 1.5, ParticleKind.drop));
      }
    }
  }

  void _lather(Offset p, double now) {
    final spot = HairEngine.pointOnHair(p, 30, look.strands);
    if (spot == null) return;
    if (suds.where((s) => dist(s.pos, spot) < 18).length >= 4) return;
    suds.add(Sud(spot + Offset(_rand.nextDouble() * 10 - 5, _rand.nextDouble() * 10 - 5), 7 + _rand.nextDouble() * 6, now,
        26 + _rand.nextDouble() * 8, _rand.nextDouble() * 2 * math.pi));
    if (suds.length > 170) suds.removeRange(0, suds.length - 170);
  }

  /// Water or air washes the foam away with a little pop of bubbles.
  void _rinseSuds(Offset p, double radius, double now) {
    final gone = suds.where((s) => dist(s.pos, p) < radius).toList();
    if (gone.isEmpty) return;
    suds.removeWhere((s) => dist(s.pos, p) < radius);
    SoundFX.shared.play(SoundName.pop, volume: 0.7, minGap: 0.06);
    for (final s in gone.take(6)) {
      _spawn(1, s.pos, ParticleKind.bubble, const [RGB.hex(0xFFFFFF)], 20, 60, -50, 3, 7, 0.8);
    }
  }

  void _spawn(int n, Offset p, ParticleKind kind, List<RGB> colors, double vMin, double vMax, double gravity, double sMin,
      double sMax, double life) {
    final now = nowSeconds();
    for (var i = 0; i < n; i++) {
      final a = _rand.nextDouble() * 2 * math.pi;
      final v = vMin + _rand.nextDouble() * (vMax - vMin);
      particles.add(Particle(p, Offset(math.cos(a) * v, math.sin(a) * v), gravity, colors[_rand.nextInt(colors.length)], now,
          life, sMin + _rand.nextDouble() * (sMax - sMin), kind));
    }
    if (particles.length > 260) particles.removeRange(0, particles.length - 260);
  }
}
