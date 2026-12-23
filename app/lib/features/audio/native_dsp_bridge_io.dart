import 'dart:ffi' as ffi;
import 'dart:io';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import 'audio_calibration.dart';
import 'pitch_result.dart';
import 'yin_dart.dart';

final class _TeclaPitchResultNative extends ffi.Struct {
  @ffi.Float()
  external double frequencyHz;

  @ffi.Float()
  external double confidence;

  @ffi.Int32()
  external int midiNote;

  @ffi.Float()
  external double centsOffset;

  @ffi.Int32()
  external int isVoiced;
}

typedef _DetectPitchC = _TeclaPitchResultNative Function(
  ffi.Pointer<ffi.Float> samples,
  ffi.Int32 sampleCount,
  ffi.Int32 sampleRate,
  ffi.Float threshold,
  ffi.Float minFreqHz,
  ffi.Float maxFreqHz,
);

typedef _DetectPitchDart = _TeclaPitchResultNative Function(
  ffi.Pointer<ffi.Float> samples,
  int sampleCount,
  int sampleRate,
  double threshold,
  double minFreqHz,
  double maxFreqHz,
);

class NativeDspBridge {
  NativeDspBridge() {
    _tryLoadNative();
  }

  _DetectPitchDart? _nativeDetect;

  bool get isNativeLoaded => _nativeDetect != null;

  void _tryLoadNative() {
    try {
      final ffi.DynamicLibrary lib;
      if (Platform.isAndroid || Platform.isLinux) {
        lib = ffi.DynamicLibrary.open('libtecla_dsp.so');
      } else if (Platform.isIOS || Platform.isMacOS) {
        lib = ffi.DynamicLibrary.process();
      } else if (Platform.isWindows) {
        lib = ffi.DynamicLibrary.open('tecla_dsp.dll');
      } else {
        return;
      }

      _nativeDetect = lib
          .lookup<ffi.NativeFunction<_DetectPitchC>>('tecla_detect_pitch_yin')
          .asFunction<_DetectPitchDart>();
    } catch (_) {
      _nativeDetect = null;
    }
  }

  PitchResult detectPitch(
    Float32List samples,
    int sampleRate, {
    double threshold = 0.15,
    double minFreqHz = 60.0,
    double maxFreqHz = 4186.0,
    double minRms = 0.0056,
  }) {
    // Pre-gate silence in Dart to avoid FFI allocation/call overhead.
    if (computeFrameRms(samples) < minRms) {
      return PitchResult.unvoiced();
    }

    final fn = _nativeDetect;
    if (fn == null) {
      return YinPitchDetectorDart.detect(
        samples,
        sampleRate,
        threshold: threshold,
        minFreqHz: minFreqHz,
        maxFreqHz: maxFreqHz,
        minRms: minRms,
      );
    }

    final ptr = calloc<ffi.Float>(samples.length);
    try {
      ptr.asTypedList(samples.length).setAll(0, samples);
      final res = fn(
        ptr,
        samples.length,
        sampleRate,
        threshold,
        minFreqHz,
        maxFreqHz,
      );
      return PitchResult(
        frequencyHz: res.frequencyHz,
        confidence: res.confidence,
        midiNote: res.midiNote,
        centsOffset: res.centsOffset,
        isVoiced: res.isVoiced != 0,
      );
    } finally {
      calloc.free(ptr);
    }
  }
}
