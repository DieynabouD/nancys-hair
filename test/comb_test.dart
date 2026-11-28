// Combing in any direction should leave hair lying neatly: no strands flipping into loops
// or shooting up above the head.
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:nancys_hair/hair_engine.dart';
import 'package:nancys_hair/models.dart';

/// Net amount a strand turns from root to tip, in half-turns (1.0 = a U-turn).
double netTurn(List<Offset> pts) {
  var total = 0.0;
  for (var i = 2; i < pts.length; i++) {
    final a = pts[i - 1] - pts[i - 2], b = pts[i] - pts[i - 1];
    if (a.distance < 0.01 || b.distance < 0.01) continue;
    total += math.atan2(a.dx * b.dy - a.dy * b.dx, a.dx * b.dx + a.dy * b.dy);
  }
  return total.abs() / math.pi;
}

/// The strand's spine (its path with the curl wiggles taken out).
List<Offset> spine(Strand s) => HairEngine.computePoints(s.clone()..curl = 0);

/// Checks one combed strand against the same strand before combing. Returns a problem, or null.
String? problem(Strand s, Strand before) {
  final turn = netTurn(spine(s));
  if (turn >= 1.15) return 'looped back on itself (turn ${turn.toStringAsFixed(2)})';
  double top(List<Offset> pts) => pts.map((p) => p.dy).reduce(math.min);
  final rise = top(before.points) - top(s.points);
  if (rise > 4) return 'combing lifted it ${rise.round()} higher';
  return null;
}

/// Drag the comb in a straight line, the way a finger would (many small moves).
void stroke(List<Strand> strands, Offset from, Offset to, {int steps = 24}) {
  var last = from;
  for (var i = 1; i <= steps; i++) {
    final p = Offset.lerp(from, to, i / steps)!;
    HairEngine.comb(strands, p, p - last);
    last = p;
  }
}

void main() {
  const C = Stage.headCenter;
  final strokes = <String, List<(Offset, Offset)>>{
    'sideways across the top': [(C + const Offset(-110, -70), C + const Offset(110, -60))],
    'sideways back and forth': [
      (C + const Offset(-110, -70), C + const Offset(110, -60)),
      (C + const Offset(110, -40), C + const Offset(-110, -30)),
    ],
    'down the sides': [
      (C + const Offset(-120, -70), C + const Offset(-130, 200)),
      (C + const Offset(120, -70), C + const Offset(130, 200)),
    ],
    'diagonal up over the head': [(C + const Offset(-130, 120), C + const Offset(60, -120))],
    'all over': [
      for (var k = 0; k < 6; k++)
        (C + Offset(-130, -100 + k * 40.0), C + Offset(130, -80 + k * 40.0)),
      (C + const Offset(-120, 80), C + const Offset(-100, -110)),
    ],
  };

  for (final client in Client.all) {
    for (final entry in strokes.entries) {
      test('${client.name}: combing ${entry.key} stays neat', () {
        final before = {for (final s in HairEngine.makeStrands(client)) s.id: s};
        final strands = HairEngine.makeStrands(client);
        for (final (a, b) in entry.value) {
          stroke(strands, a, b);
        }
        for (final s in strands.where((s) => !s.front && s.points.length > 4)) {
          final p = problem(s, before[s.id]!);
          expect(p, isNull, reason: 'strand ${s.id}: $p');
        }
      });
    }
  }

  // Lots of random strokes, fast and slow, like real (and Android) swipes.
  for (final client in Client.all) {
    test('${client.name}: 300 random comb sessions stay neat', () {
      final rnd = math.Random(42);
      final before = {for (final s in HairEngine.makeStrands(client)) s.id: s};
      for (var session = 0; session < 300; session++) {
        final strands = HairEngine.makeStrands(client);
        for (var k = 0; k < 4; k++) {
          Offset pt() => C + Offset(rnd.nextDouble() * 300 - 150, rnd.nextDouble() * 330 - 130);
          stroke(strands, pt(), pt(), steps: 4 + rnd.nextInt(30));
        }
        for (final s in strands.where((s) => !s.front && s.points.length > 4)) {
          final p = problem(s, before[s.id]!);
          if (p != null) {
            final a = math.atan2(s.root.dy - C.dy, s.root.dx - C.dx) * 180 / math.pi;
            fail('session $session, strand at ${a.round()}°: $p, sweep (${s.sweep.dx.toStringAsFixed(2)},${s.sweep.dy.toStringAsFixed(2)})');
          }
        }
      }
    });
  }
}
