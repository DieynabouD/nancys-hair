import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'hair_engine.dart';
import 'theme.dart';

/// Everything about a character is drawn in this fixed "stage" space, then scaled to the screen.
class Stage {
  static const size = Size(400, 520);
  static const headCenter = Offset(200, 215);
  static const headRadius = 92.0;
  static const segment = 6.0;
  static const maxSegments = 50;
}

class StageFit {
  final double scale;
  final Offset offset;

  factory StageFit(Size size) {
    final s = math.max(0.01, math.min(size.width / Stage.size.width, size.height / Stage.size.height));
    return StageFit._(s, Offset((size.width - Stage.size.width * s) / 2, (size.height - Stage.size.height * s) / 2));
  }
  const StageFit._(this.scale, this.offset);

  Offset toStage(Offset p) => Offset((p.dx - offset.dx) / scale, (p.dy - offset.dy) / scale);
  Offset toView(Offset p) => Offset(p.dx * scale + offset.dx, p.dy * scale + offset.dy);

  void apply(Canvas canvas) {
    canvas.translate(offset.dx, offset.dy);
    canvas.scale(scale);
  }
}

// MARK: - Hair

/// A stretch of one strand that shares a single color, ready to draw.
class HairRun {
  final RGB color;
  final Path path;
  final int start, end;
  final Offset from, to;
  HairRun(this.color, this.path, this.start, this.end, this.from, this.to);
}

/// One strand of hair: a chain of segments, each with its own color.
class Strand {
  final int id;
  final Offset root;
  final Offset dir;
  final bool front;
  final RGB natural;
  final double tone;
  List<RGB> colors;
  double curl;
  double volume;
  double wet = 0;
  Offset sweep = Offset.zero;
  final double phase;
  List<Offset> points = [];
  List<HairRun> runs = [];

  Strand({
    required this.id,
    required this.root,
    required this.dir,
    required this.front,
    required this.natural,
    required this.tone,
    required this.colors,
    required this.curl,
    required this.volume,
    required this.phase,
  });

  Strand clone() => Strand(
        id: id,
        root: root,
        dir: dir,
        front: front,
        natural: natural,
        tone: tone,
        colors: List.of(colors),
        curl: curl,
        volume: volume,
        phase: phase,
      )
        ..wet = wet
        ..sweep = sweep
        ..points = List.of(points)
        ..runs = List.of(runs);
}

// MARK: - Clients

enum Feature { freckles }

class Client {
  final String id, name;
  final RGB skin, hair, eye, shirt, card;
  final Set<Feature> features;
  final bool lashes;
  final int backLength, capLength;
  final double curl, volume;

  const Client({
    required this.id,
    required this.name,
    required this.skin,
    required this.hair,
    required this.eye,
    required this.shirt,
    required this.card,
    this.features = const {},
    required this.lashes,
    required this.backLength,
    required this.capLength,
    required this.curl,
    required this.volume,
  });

  static const all = <Client>[
    Client(id: 'nancy', name: 'Nancy', skin: RGB.hex(0xA8693F), hair: RGB.hex(0x2E1D17), eye: RGB.hex(0x6B4226),
        shirt: RGB.hex(0xFF6FB5), card: RGB.hex(0xFFC2DE), lashes: true, backLength: 30, capLength: 6, curl: 0.75, volume: 0.35),
    Client(id: 'ollie', name: 'Ollie', skin: RGB.hex(0xFFD9B8), hair: RGB.hex(0xE8702F), eye: RGB.hex(0x4E9A57),
        shirt: RGB.hex(0x7CC8FF), card: RGB.hex(0xC4E6FF), features: {Feature.freckles}, lashes: false,
        backLength: 8, capLength: 5, curl: 0.2, volume: 0.55),
    Client(id: 'mei', name: 'Mei', skin: RGB.hex(0xF3CDA6), hair: RGB.hex(0x1C181D), eye: RGB.hex(0x4A2E1C),
        shirt: RGB.hex(0xFFD45E), card: RGB.hex(0xFFF1BF), lashes: true, backLength: 17, capLength: 7, curl: 0.0, volume: 0.05),
    Client(id: 'kiki', name: 'Kiki', skin: RGB.hex(0xFFE0C8), hair: RGB.hex(0xEDC36A), eye: RGB.hex(0x4A8FD9),
        shirt: RGB.hex(0x7FE3C4), card: RGB.hex(0xFFE3F1), lashes: true, backLength: 24, capLength: 6, curl: 0.05, volume: 0.05),
    Client(id: 'bo', name: 'Bo', skin: RGB.hex(0x5C3A28), hair: RGB.hex(0x1A1416), eye: RGB.hex(0x4A2C1A),
        shirt: RGB.hex(0xFF9F43), card: RGB.hex(0xFFDDB8), lashes: false, backLength: 2, capLength: 3, curl: 0.9, volume: 0.6),
    Client(id: 'leo', name: 'Leo', skin: RGB.hex(0xC98D60), hair: RGB.hex(0x5E3B22), eye: RGB.hex(0x7A6A2E),
        shirt: RGB.hex(0xB79CFF), card: RGB.hex(0xE3DBFF), lashes: false, backLength: 9, capLength: 5, curl: 0.4, volume: 0.45),
  ];
}

// MARK: - Accessories

class AccessoryKind {
  final String emoji;
  final double x, y, size;
  const AccessoryKind(this.emoji, this.x, this.y, this.size);
  Offset get spot => Offset(x, y);

  static const catalog = <AccessoryKind>[
    AccessoryKind('👑', 200, 108, 86),
    AccessoryKind('🎀', 140, 148, 58),
    AccessoryKind('🌸', 262, 150, 46),
    AccessoryKind('🦋', 136, 158, 50),
    AccessoryKind('⭐️', 258, 140, 40),
    AccessoryKind('🕶️', 200, 228, 104),
    AccessoryKind('👓', 200, 228, 104),
    AccessoryKind('🎩', 200, 92, 116),
    AccessoryKind('🧢', 200, 112, 130),
    AccessoryKind('👒', 200, 105, 140),
    AccessoryKind('🎧', 200, 188, 210),
    AccessoryKind('🌈', 200, 112, 90),
    AccessoryKind('🌻', 140, 150, 50),
    AccessoryKind('🍓', 260, 148, 40),
    AccessoryKind('🍭', 282, 152, 46),
    AccessoryKind('🐝', 262, 132, 34),
    AccessoryKind('💎', 110, 270, 30),
    AccessoryKind('❤️', 146, 268, 24),
    AccessoryKind('✨', 268, 250, 34),
    AccessoryKind('💋', 200, 300, 40),
    AccessoryKind('🦄', 200, 110, 70),
    AccessoryKind('🧸', 320, 440, 80),
  ];
}

class PlacedAccessory {
  static int _next = 0;
  final int id = _next++;
  final String emoji;
  Offset pos;
  double size;
  double scale = 1;
  double angle = 0; // radians
  PlacedAccessory(this.emoji, this.pos, this.size);
}

// MARK: - Tools

enum Tool { scissors, grow, comb, brush, spray, shampoo, dryer, curler, straightener, color }

extension ToolInfo on Tool {
  String get label => const {
        Tool.scissors: 'Snip',
        Tool.grow: 'Grow',
        Tool.comb: 'Comb',
        Tool.brush: 'Brush',
        Tool.spray: 'Spray',
        Tool.shampoo: 'Shampoo',
        Tool.dryer: 'Dryer',
        Tool.curler: 'Curl',
        Tool.straightener: 'Straighten',
        Tool.color: 'Color',
      }[this]!;

  RGB get tint => const {
        Tool.scissors: RGB.hex(0xFF5C9A),
        Tool.grow: RGB.hex(0x49C46B),
        Tool.comb: RGB.hex(0xFFB21F),
        Tool.brush: RGB.hex(0xF26BA8),
        Tool.spray: RGB.hex(0x3AA6F2),
        Tool.shampoo: RGB.hex(0x1FBFA0),
        Tool.dryer: RGB.hex(0xFF8743),
        Tool.curler: RGB.hex(0x9670FF),
        Tool.straightener: RGB.hex(0x3D7BF2),
        Tool.color: RGB.hex(0xFF6A3D),
      }[this]!;

  /// The working end of the tool in its 100×100 art box.
  Offset get tip => const {
        Tool.scissors: Offset(50, 9),
        Tool.grow: Offset(50, 10),
        Tool.comb: Offset(50, 70),
        Tool.brush: Offset(50, 30),
        Tool.spray: Offset(21, 22),
        Tool.shampoo: Offset(79, 18),
        Tool.dryer: Offset(6, 41),
        Tool.curler: Offset(59, 37),
        Tool.straightener: Offset(56, 33),
        Tool.color: Offset(13, 9),
      }[this]!;

  /// Degrees, clockwise, while held in your hand.
  double get handAngle => const {Tool.grow: 150.0, Tool.shampoo: 40.0, Tool.dryer: -20.0}[this] ?? 0;

  /// Degrees while resting on the counter.
  double get restAngle => const {Tool.scissors: -32.0, Tool.comb: -14.0, Tool.brush: 18.0, Tool.dryer: -6.0}[this] ?? 0;

  Offset tipOffset(double size) {
    final x = (tip.dx - 50) * size / 100, y = (tip.dy - 50) * size / 100;
    final a = degToRad(handAngle);
    return Offset(x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a));
  }
}

class Dye {
  final RGB? solid;
  const Dye.solid(RGB c) : solid = c;
  const Dye.rainbow() : solid = null;

  bool get isRainbow => solid == null;
  RGB get base => solid ?? const RGB.hex(0x9670FF);

  static const palette = <Dye>[
    Dye.solid(RGB.hex(0xFF5FA2)), Dye.solid(RGB.hex(0xB15CFF)), Dye.solid(RGB.hex(0x3FA9FF)), Dye.solid(RGB.hex(0x22CCB0)),
    Dye.solid(RGB.hex(0x6BD45B)), Dye.solid(RGB.hex(0xFFD43B)), Dye.solid(RGB.hex(0xFF8A3D)), Dye.solid(RGB.hex(0xE63946)),
    Dye.solid(RGB.hex(0xF4D58D)), Dye.solid(RGB.hex(0x8B5A3C)), Dye.solid(RGB.hex(0x2A2230)), Dye.solid(RGB.hex(0xF5F5F5)),
    Dye.rainbow(),
  ];

  static const rainbowColors = [
    Color(0xFFFF3B30), Color(0xFFFF9500), Color(0xFFFFCC00), Color(0xFF34C759), Color(0xFF007AFF), Color(0xFFAF52DE), Color(0xFFFF3B30),
  ];

  RGB colorAt(Offset p) {
    if (solid != null) return solid!;
    final band = ((p.dy + p.dx * 0.35) / 22).floor();
    final idx = ((band % 7) + 7) % 7;
    return RGB.hue(idx / 7.0, s: 0.62, v: 1);
  }

  @override
  bool operator ==(Object other) => other is Dye && other.solid == solid;

  @override
  int get hashCode => solid.hashCode;
}

// MARK: - Effects

enum ParticleKind { dot, bubble, drop, mist, steam }

class Particle {
  final Offset pos;
  final Offset vel;
  final double gravity;
  final RGB color;
  final double born, life, size;
  final ParticleKind kind;
  Particle(this.pos, this.vel, this.gravity, this.color, this.born, this.life, this.size, [this.kind = ParticleKind.dot]);
}

/// A snipped piece of hair falling to the floor.
class Clump {
  final Strand strand;
  final double born, drift, spin;
  Clump(this.strand, this.born, this.drift, this.spin);
}

/// A blob of shampoo foam sitting on the hair.
class Sud {
  final Offset pos;
  final double r, born, life, phase;
  Sud(this.pos, this.r, this.born, this.life, this.phase);
}

/// Facial expressions. Clients react to what you do, and their resting face
/// depends on how they feel about their hair.
enum Mood { smile, happy, surprised, amazed, blissful, scrunched, windswept, worried, grumpy }

class FX {
  final Offset? lookTarget;
  final Mood mood;
  final List<Particle> particles;
  final List<Clump> clumps;
  final List<Sud> suds;
  final double now;
  const FX({this.lookTarget, required this.mood, this.particles = const [], this.clumps = const [], this.suds = const [], required this.now});
}

double nowSeconds() => DateTime.now().microsecondsSinceEpoch / 1e6;

// MARK: - Game state

class ClientLook extends ChangeNotifier {
  final Client client;
  List<Strand> strands;
  final List<PlacedAccessory> accessories = [];
  RGB shirt;

  /// Bumps whenever the hair changes, so the hair layers know to redraw.
  int hairVersion = 0;
  int styleVersion = 0;

  ClientLook(this.client)
      : strands = HairEngine.makeStrands(client),
        shirt = client.shirt;

  void hairChanged() {
    hairVersion++;
    notifyListeners();
  }

  void styleChanged() {
    styleVersion++;
    notifyListeners();
  }

  void resetHair() {
    strands = HairEngine.makeStrands(client);
    hairChanged();
  }

  void resetStyle() {
    accessories.clear();
    shirt = client.shirt;
    styleChanged();
  }

  void setShirt(RGB c) {
    shirt = c;
    styleChanged();
  }

  void addAccessory(AccessoryKind kind) {
    final r = math.Random();
    accessories.add(PlacedAccessory(kind.emoji, kind.spot + Offset(r.nextDouble() * 16 - 8, r.nextDouble() * 12 - 6), kind.size));
    styleChanged();
  }

  void removeAccessory(int id) {
    accessories.removeWhere((a) => a.id == id);
    styleChanged();
  }

  void bringToFront(int id) {
    final i = accessories.indexWhere((a) => a.id == id);
    if (i < 0 || i == accessories.length - 1) return;
    accessories.add(accessories.removeAt(i));
    styleChanged();
  }
}

class GameStore {
  final Map<String, ClientLook> looks = {for (final c in Client.all) c.id: ClientLook(c)};
  late final ClientLook titleLook = () {
    final t = ClientLook(Client.all.first);
    t.addAccessory(AccessoryKind.catalog.first);
    t.accessories.first.pos = const Offset(200, 96);
    return t;
  }();
}
