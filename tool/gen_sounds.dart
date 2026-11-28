// Generates every salon sound effect as a small WAV file in assets/sounds.
// Run from the project folder:  dart run tool/gen_sounds.dart
//
// The sounds are synthesized in code (no recordings), so they're original and royalty-free.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

const rate = 44100;

class Noise {
  int s;
  Noise(this.s);
  double next() {
    s = (s * 1664525 + 1013904223) & 0xFFFFFFFF;
    final signed = s >= 0x80000000 ? s - 0x100000000 : s;
    return signed / 2147483647.0;
  }
}

List<double> render(double seconds, double Function(double t) f, {bool fadeOut = true}) {
  final n = (seconds * rate).floor();
  final out = List<double>.generate(n, (i) => f(i / rate).clamp(-1.0, 1.0));
  if (fadeOut) {
    final fade = math.min(n, 96);
    for (var k = 0; k < fade; k++) {
      out[n - 1 - k] *= k / fade;
    }
  }
  return out;
}

const twoPi = 2 * math.pi;

List<double> make(String name, int v) {
  final pitch = [1.0, 1.1, 0.92][v % 3];
  final noise = Noise(7 + v * 7919);
  switch (name) {
    case 'snip':
      var prev = 0.0;
      return render(0.14, (t) {
        final n = noise.next();
        final hiss = n - prev;
        prev = n;
        var s = 0.0;
        for (final (start, amp) in [(0.0, 1.0), (0.058, 0.85)]) {
          final tt = t - start;
          if (tt < 0) continue;
          s += amp * math.exp(-tt / 0.005) * hiss * 0.42;
          s += amp * math.exp(-tt / 0.028) * math.sin(twoPi * 3400 * pitch * tt) * 0.16;
          s += amp * math.exp(-tt / 0.02) * math.sin(twoPi * 5100 * pitch * tt) * 0.07;
        }
        return s;
      });
    case 'comb':
      var prev = 0.0;
      final gap = 0.011 / pitch;
      return render(0.2, (t) {
        final n = noise.next();
        final hiss = n - prev;
        prev = n;
        final tick = math.exp(-(t % gap) / 0.0013);
        final swell = math.sin(math.pi * t / 0.2);
        return tick * swell * hiss * 0.42;
      });
    case 'brush':
      // Soft bristles sweeping through hair: a gentle, airy "fwsh".
      var lp = 0.0, prev = 0.0;
      return render(0.24, (t) {
        final n = noise.next();
        lp += (n - lp) * 0.35;
        final airy = lp - prev;
        prev = lp;
        final swell = math.sin(math.pi * t / 0.24);
        final rustle = 1 + 0.35 * math.sin(twoPi * 38 * pitch * t);
        return swell * swell * rustle * (airy * 1.4 + lp * 0.18) * 0.55;
      });
    case 'spray':
      var prev = 0.0;
      return render(0.26, (t) {
        final n = noise.next();
        final hiss = n - prev;
        prev = n;
        final env = math.min(1.0, t / 0.006) * math.exp(-t / (0.075 * pitch));
        return env * (hiss * 0.45 + n * 0.1);
      });
    case 'squish':
      var phase = 0.0;
      return render(0.12, (t) {
        final f = math.max(160.0, (1100 - 7200 * t) * pitch);
        phase += twoPi * f / rate;
        final env = math.min(1.0, t / 0.004) * math.exp(-t / 0.035);
        return env * math.sin(phase) * 0.42 + noise.next() * env * 0.03;
      });
    case 'pop':
      var phase = 0.0;
      return render(0.07, (t) {
        final f = (1600 - 12000 * t) * pitch;
        phase += twoPi * math.max(300.0, f) / rate;
        return math.exp(-t / 0.012) * math.sin(phase) * 0.4;
      });
    case 'pick':
      return render(0.1, (t) {
        final env = math.min(1.0, t / 0.002) * math.exp(-t / 0.022);
        final tone = math.sin(twoPi * 820 * pitch * t) + 0.35 * math.sin(twoPi * 1640 * pitch * t);
        return env * tone * 0.3;
      });
    case 'sparkle':
      final notes = [1046.5, 1318.5, 1568.0, 2093.0].map((f) => f * pitch).toList();
      return render(0.75, (t) {
        var s = 0.0;
        for (var k = 0; k < notes.length; k++) {
          final tt = t - k * 0.07;
          if (tt < 0) continue;
          final env = math.min(1.0, tt / 0.003) * math.exp(-tt / 0.22);
          final vib = 1 + 0.004 * math.sin(twoPi * 6 * tt);
          s += env * (math.sin(twoPi * notes[k] * vib * tt) + 0.3 * math.sin(twoPi * 2 * notes[k] * tt));
        }
        return s * 0.12;
      });
    case 'dryer':
      var lp = 0.0;
      return render(2.0, (t) {
        final n = noise.next();
        lp += (n - lp) * 0.09;
        final hum = 0.22 * math.sin(twoPi * 120 * t) + 0.1 * math.sin(twoPi * 240 * t) + 0.05 * math.sin(twoPi * 360 * t);
        final flutter = 1 + 0.08 * math.sin(twoPi * 4 * t);
        return (lp * 1.5 * flutter + n * 0.05 + hum) * 0.32;
      }, fadeOut: false);
    case 'sizzle':
      var prev = 0.0;
      return render(0.36, (t) {
        final n = noise.next();
        final hiss = n - prev;
        prev = n;
        final crackle = noise.next().abs() > 0.985 ? 1.8 : 0.3;
        final env = math.sin(math.pi * t / 0.36);
        return env * hiss * crackle * 0.2;
      });
    case 'clamp':
      return render(0.07, (t) {
        final thud = math.exp(-t / 0.014) * math.sin(twoPi * 260 * pitch * t);
        final click = noise.next() * math.exp(-t / 0.004);
        return thud * 0.5 + click * 0.3;
      });
    case 'splat':
      var lp = 0.0;
      var phase = 0.0;
      return render(0.13, (t) {
        final n = noise.next();
        lp += (n - lp) * 0.22;
        phase += twoPi * math.max(90.0, (260 - 900 * t) * pitch) / rate;
        final env = math.min(1.0, t / 0.003) * math.exp(-t / 0.032);
        return env * (lp * 1.1 + math.sin(phase) * 0.35);
      });
  }
  throw ArgumentError(name);
}

Uint8List wav(List<double> samples) {
  final data = ByteData(44 + samples.length * 2);
  void str(int o, String s) {
    for (var i = 0; i < s.length; i++) {
      data.setUint8(o + i, s.codeUnitAt(i));
    }
  }

  str(0, 'RIFF');
  data.setUint32(4, 36 + samples.length * 2, Endian.little);
  str(8, 'WAVE');
  str(12, 'fmt ');
  data.setUint32(16, 16, Endian.little);
  data.setUint16(20, 1, Endian.little); // PCM
  data.setUint16(22, 1, Endian.little); // mono
  data.setUint32(24, rate, Endian.little);
  data.setUint32(28, rate * 2, Endian.little);
  data.setUint16(32, 2, Endian.little);
  data.setUint16(34, 16, Endian.little);
  str(36, 'data');
  data.setUint32(40, samples.length * 2, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    data.setInt16(44 + i * 2, (samples[i] * 32767).round(), Endian.little);
  }
  return data.buffer.asUint8List();
}

void main() {
  const names = ['snip', 'comb', 'brush', 'spray', 'squish', 'pop', 'pick', 'sparkle', 'dryer', 'sizzle', 'clamp', 'splat'];
  Directory('assets/sounds').createSync(recursive: true);
  for (final name in names) {
    final variants = name == 'dryer' ? 1 : 3;
    for (var v = 0; v < variants; v++) {
      final s = make(name, v);
      final peak = s.fold<double>(0, (m, x) => math.max(m, x.abs()));
      File('assets/sounds/${name}_$v.wav').writeAsBytesSync(wav(s));
      if (v == 0) print('${name.padRight(8)} ${(s.length / rate).toStringAsFixed(2)}s  peak ${peak.toStringAsFixed(2)}');
    }
  }
}
