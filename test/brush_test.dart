// The brush moves hair without straightening it: curls and volume stay put,
// and (like the comb) it never flips strands into loops or lifts them up.
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:nancys_hair/hair_engine.dart';
import 'package:nancys_hair/models.dart';

import 'comb_test.dart' show problem;

void brushStroke(List<Strand> strands, Offset from, Offset to, {int steps = 24}) {
  var last = from;
  for (var i = 1; i <= steps; i++) {
    final p = Offset.lerp(from, to, i / steps)!;
    HairEngine.comb(strands, p, p - last, radius: 56, smooth: false);
    last = p;
  }
}

void main() {
  const C = Stage.headCenter;

  for (final client in Client.all) {
    test('${client.name}: brushing keeps curls and volume, but moves the hair', () {
      final before = {for (final s in HairEngine.makeStrands(client)) s.id: s};
      final strands = HairEngine.makeStrands(client);
      brushStroke(strands, C + const Offset(-110, -70), C + const Offset(110, -60));
      brushStroke(strands, C + const Offset(-120, -60), C + const Offset(-130, 200));
      var moved = 0;
      for (final s in strands) {
        final b = before[s.id]!;
        expect(s.curl, b.curl, reason: 'brush changed the curl of strand ${s.id}');
        expect(s.volume, b.volume, reason: 'brush changed the volume of strand ${s.id}');
        if (s.points.length > 1 && (s.points.last - b.points.last).distance > 3) moved++;
      }
      expect(moved, greaterThan(10), reason: 'the brush should actually move hair');
    });

    test('${client.name}: 300 random brush sessions stay neat', () {
      final rnd = math.Random(7);
      final before = {for (final s in HairEngine.makeStrands(client)) s.id: s};
      for (var session = 0; session < 300; session++) {
        final strands = HairEngine.makeStrands(client);
        for (var k = 0; k < 4; k++) {
          Offset pt() => C + Offset(rnd.nextDouble() * 300 - 150, rnd.nextDouble() * 330 - 130);
          brushStroke(strands, pt(), pt(), steps: 4 + rnd.nextInt(30));
        }
        for (final s in strands.where((s) => !s.front && s.points.length > 4)) {
          final p = problem(s, before[s.id]!);
          if (p != null) fail('session $session, strand ${s.id}: $p');
        }
      }
    });
  }

  test('the comb still straightens (unchanged)', () {
    final nancy = Client.all.first;
    final strands = HairEngine.makeStrands(nancy);
    var last = C + const Offset(-110, -70);
    for (var i = 1; i <= 24; i++) {
      final p = Offset.lerp(C + const Offset(-110, -70), C + const Offset(110, -60), i / 24)!;
      HairEngine.comb(strands, p, p - last);
      last = p;
    }
    expect(strands.any((s) => s.curl < nancy.curl - 0.05), isTrue);
  });

  // Brushed hair lies down: strands the brush touched don't stand up in tufts above the scalp.
  for (final client in Client.all) {
    test('${client.name}: brushing across the top leaves no tufts', () {
      const R = Stage.headRadius;
      final strands = HairEngine.makeStrands(client);
      brushStroke(strands, C + const Offset(-110, -70), C + const Offset(110, -60));
      brushStroke(strands, C + const Offset(110, -40), C + const Offset(-110, -30));
      final tufts = strands
          .where((s) => !s.front && s.sweep.distance > 0.3 && s.points.length > 4)
          .where((s) => HairEngine.computePoints(s.clone()..curl = 0).any((p) => p.dy < C.dy - R - 30))
          .length;
      expect(tufts, lessThanOrEqualTo(1), reason: '$tufts brushed strands still standing up');
    });
  }
}
