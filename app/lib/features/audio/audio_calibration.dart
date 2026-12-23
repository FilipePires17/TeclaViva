import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../core/music/note_utils.dart';
import 'pitch_result.dart';

enum AudioPerformanceProfile {
  balanced,
  lowLatencyAndroid;

  String get labelPt => switch (this) {
        AudioPerformanceProfile.balanced => 'Balanceado (2048)',
        AudioPerformanceProfile.lowLatencyAndroid =>
          'Baixa Latência Android (1024)',
      };

  int get frameSize => switch (this) {
        AudioPerformanceProfile.balanced => 2048,
        AudioPerformanceProfile.lowLatencyAndroid => 1024,
      };

  int get hopSize => switch (this) {
        AudioPerformanceProfile.balanced => 512,
        AudioPerformanceProfile.lowLatencyAndroid => 256,
      };
}

double computeFrameRms(Float32List samples) {
  if (samples.isEmpty) return 0.0;
  var sumSq = 0.0;
  for (var i = 0; i < samples.length; i++) {
    final s = samples[i];
    sumSq += s * s;
  }
  return math.sqrt(sumSq / samples.length);
}

class CalibrationCheckResult {
  const CalibrationCheckResult({
    required this.matched,
    required this.detectedLabel,
    required this.centsOffset,
  });

  final bool matched;
  final String detectedLabel;
  final double centsOffset;
}

class AudioCalibrationController extends ChangeNotifier {
  static const double defaultNoiseGateRms = 0.0056;
  static const double defaultYinThreshold = 0.15;
  static const double defaultLatencyOffsetMs = 0.0;

  double _noiseGateRms = defaultNoiseGateRms;
  double _measuredNoiseFloorRms = 0.0;
  double _yinThreshold = defaultYinThreshold;
  double _latencyOffsetMs = defaultLatencyOffsetMs;
  AudioPerformanceProfile _performanceProfile =
      AudioPerformanceProfile.balanced;

  double get noiseGateRms => _noiseGateRms;
  double get measuredNoiseFloorRms => _measuredNoiseFloorRms;
  double get yinThreshold => _yinThreshold;
  double get latencyOffsetMs => _latencyOffsetMs;
  AudioPerformanceProfile get performanceProfile => _performanceProfile;

  double calibrateNoiseFloor(List<double> rmsSamples) {
    if (rmsSamples.isEmpty) return _noiseGateRms;
    var sum = 0.0;
    for (final s in rmsSamples) {
      sum += s;
    }
    final avg = sum / rmsSamples.length;
    _measuredNoiseFloorRms = avg;
    _noiseGateRms = (avg * 2.5).clamp(0.004, 0.08);
    notifyListeners();
    return _noiseGateRms;
  }

  CalibrationCheckResult verifyReferenceNote(
    PitchResult pitch, {
    int expectedMidi = 60,
  }) {
    if (!pitch.isVoiced || pitch.confidence < 0.75) {
      return const CalibrationCheckResult(
        matched: false,
        detectedLabel: '—',
        centsOffset: 0.0,
      );
    }
    return CalibrationCheckResult(
      matched: pitch.midiNote == expectedMidi,
      detectedLabel: noteNamePt(pitch.midiNote),
      centsOffset: pitch.centsOffset,
    );
  }

  void setNoiseGateRms(double rms) {
    final clamped = rms.clamp(0.003, 0.08);
    if ((_noiseGateRms - clamped).abs() < 1e-6) return;
    _noiseGateRms = clamped;
    notifyListeners();
  }

  void setYinThreshold(double threshold) {
    final clamped = threshold.clamp(0.08, 0.25);
    if ((_yinThreshold - clamped).abs() < 1e-6) return;
    _yinThreshold = clamped;
    notifyListeners();
  }

  void setLatencyOffsetMs(double ms) {
    final clamped = ms.clamp(-150.0, 250.0);
    if ((_latencyOffsetMs - clamped).abs() < 1e-4) return;
    _latencyOffsetMs = clamped;
    notifyListeners();
  }

  void setPerformanceProfile(AudioPerformanceProfile profile) {
    if (_performanceProfile == profile) return;
    _performanceProfile = profile;
    notifyListeners();
  }

  void resetDefaults() {
    _noiseGateRms = defaultNoiseGateRms;
    _measuredNoiseFloorRms = 0.0;
    _yinThreshold = defaultYinThreshold;
    _latencyOffsetMs = defaultLatencyOffsetMs;
    _performanceProfile = AudioPerformanceProfile.balanced;
    notifyListeners();
  }
}
