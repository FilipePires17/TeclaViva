import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tecla_viva/features/audio/yin_dart.dart';

Float32List _synthesizeTone(
  int sampleRate,
  int sampleCount,
  double freqHz, {
  bool withHarmonics = false,
}) {
  final buffer = Float32List(sampleCount);
  for (var i = 0; i < sampleCount; i++) {
    final t = i / sampleRate;
    var sample = 0.6 * math.sin(2.0 * math.pi * freqHz * t);
    if (withHarmonics) {
      sample += 0.25 * math.sin(2.0 * math.pi * 2.0 * freqHz * t);
      sample += 0.12 * math.sin(2.0 * math.pi * 3.0 * freqHz * t);
    }
    buffer[i] = sample;
  }
  return buffer;
}

void main() {
  const sampleRate = 44100;
  const frameSize = 2048;

  group('YinPitchDetectorDart', () {
    test('marks silence as unvoiced', () {
      final silence = Float32List(frameSize);
      final res = YinPitchDetectorDart.detect(silence, sampleRate);
      expect(res.isVoiced, isFalse);
    });

    test('detects A4, C4 with harmonics, E3, and C6 accurately', () {
      final cases = [
        (freq: 440.0, midi: 69, harmonics: false),
        (freq: 261.6256, midi: 60, harmonics: true),
        (freq: 164.8138, midi: 52, harmonics: false),
        (freq: 1046.5023, midi: 84, harmonics: false),
      ];

      for (final c in cases) {
        final tone = _synthesizeTone(
          sampleRate,
          frameSize,
          c.freq,
          withHarmonics: c.harmonics,
        );
        final res = YinPitchDetectorDart.detect(tone, sampleRate);
        expect(res.isVoiced, isTrue);
        expect(res.midiNote, c.midi);
        expect((res.frequencyHz - c.freq).abs(), lessThan(2.0));
      }
    });

    test('converts PCM16 little-endian bytes to normalized Float32', () {
      final data = ByteData(4)
        ..setInt16(0, 16384, Endian.little)
        ..setInt16(2, -16384, Endian.little);
      final floats = pcm16ToFloat32(data.buffer.asUint8List());
      expect(floats[0], closeTo(0.5, 0.001));
      expect(floats[1], closeTo(-0.5, 0.001));
    });
  });
}
