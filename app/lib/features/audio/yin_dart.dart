import 'dart:math' as math;
import 'dart:typed_data';

import '../../core/music/note_utils.dart';
import 'pitch_result.dart';

Float32List pcm16ToFloat32(Uint8List bytes) {
  final sampleCount = bytes.length ~/ 2;
  final out = Float32List(sampleCount);
  final data = ByteData.sublistView(bytes);
  for (var i = 0; i < sampleCount; i++) {
    final sample = data.getInt16(i * 2, Endian.little);
    out[i] = sample / 32768.0;
  }
  return out;
}

class YinPitchDetectorDart {
  const YinPitchDetectorDart._();

  static const double _minRmsEnergy = 0.0056; // ~ -45 dBFS
  static const double _defaultThreshold = 0.15;
  static const double _defaultMinFreqHz = 60.0;
  static const double _defaultMaxFreqHz = 4186.0;

  static PitchResult detect(
    Float32List samples,
    int sampleRate, {
    double threshold = _defaultThreshold,
    double minFreqHz = _defaultMinFreqHz,
    double maxFreqHz = _defaultMaxFreqHz,
    double minRms = _minRmsEnergy,
  }) {
    final sampleCount = samples.length;
    if (sampleCount < 64 || sampleRate <= 0) {
      return PitchResult.unvoiced();
    }

    var sumSq = 0.0;
    for (var i = 0; i < sampleCount; i++) {
      final s = samples[i];
      sumSq += s * s;
    }
    final rms = math.sqrt(sumSq / sampleCount);
    if (rms < minRms) {
      return PitchResult.unvoiced();
    }

    final effThreshold =
        (threshold > 0 && threshold < 1) ? threshold : _defaultThreshold;
    final effMinFreq = minFreqHz > 0 ? minFreqHz : _defaultMinFreqHz;
    final effMaxFreq = maxFreqHz > effMinFreq ? maxFreqHz : _defaultMaxFreqHz;

    final halfSize = sampleCount ~/ 2;
    final tauMin = math.max(2, (sampleRate / effMaxFreq).floor());
    final tauMax = math.min(halfSize - 1, (sampleRate / effMinFreq).ceil());

    if (tauMin >= tauMax) {
      return PitchResult.unvoiced();
    }

    final diff = Float64List(tauMax + 1);
    final cmndf = Float64List(tauMax + 1)..fillRange(0, tauMax + 1, 1.0);

    var runningSum = 0.0;
    for (var tau = 1; tau <= tauMax; tau++) {
      var sum = 0.0;
      for (var i = 0; i < halfSize; i++) {
        final delta = samples[i] - samples[i + tau];
        sum += delta * delta;
      }
      diff[tau] = sum;
      runningSum += sum;
      cmndf[tau] = runningSum > 0 ? (sum * tau / runningSum) : 1.0;
    }

    var tauEstimate = -1;
    for (var tau = tauMin; tau <= tauMax; tau++) {
      if (cmndf[tau] < effThreshold) {
        while (tau + 1 <= tauMax && cmndf[tau + 1] < cmndf[tau]) {
          tau++;
        }
        tauEstimate = tau;
        break;
      }
    }

    if (tauEstimate < 0) {
      return PitchResult.unvoiced();
    }

    var betterTau = tauEstimate.toDouble();
    if (tauEstimate > tauMin && tauEstimate < tauMax) {
      final s0 = cmndf[tauEstimate - 1];
      final s1 = cmndf[tauEstimate];
      final s2 = cmndf[tauEstimate + 1];
      final denom = 2.0 * (2.0 * s1 - s2 - s0);
      if (denom.abs() > 1e-6) {
        betterTau += (s2 - s0) / denom;
      }
    }

    if (betterTau <= 0) {
      return PitchResult.unvoiced();
    }

    final frequency = sampleRate / betterTau;
    final confidence = (1.0 - cmndf[tauEstimate]).clamp(0.0, 1.0);
    final mapped = frequencyToMidi(frequency);

    return PitchResult(
      frequencyHz: frequency,
      confidence: confidence,
      midiNote: mapped.midi,
      centsOffset: mapped.cents,
      isVoiced: true,
    );
  }
}
