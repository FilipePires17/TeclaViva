import 'dart:typed_data';

import 'audio_calibration.dart';
import 'pitch_result.dart';
import 'yin_dart.dart';

class NativeDspBridge {
  NativeDspBridge();

  bool get isNativeLoaded => false;

  PitchResult detectPitch(
    Float32List samples,
    int sampleRate, {
    double threshold = 0.15,
    double minFreqHz = 60.0,
    double maxFreqHz = 4186.0,
    double minRms = 0.0056,
  }) {
    if (computeFrameRms(samples) < minRms) {
      return PitchResult.unvoiced();
    }
    return YinPitchDetectorDart.detect(
      samples,
      sampleRate,
      threshold: threshold,
      minFreqHz: minFreqHz,
      maxFreqHz: maxFreqHz,
      minRms: minRms,
    );
  }
}
