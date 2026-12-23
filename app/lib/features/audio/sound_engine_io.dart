import 'package:flutter/services.dart';

import 'sound_engine_backend.dart';

SoundEngineBackend createPlatformSoundBackend() => _MethodChannelSoundBackend();

class _MethodChannelSoundBackend implements SoundEngineBackend {
  static const MethodChannel _channel =
      MethodChannel('com.teclaviva/audio_synth');

  @override
  void playPianoNote(int midiNote, {double velocity = 0.85}) {
    _channel.invokeMethod<void>('playPianoNote', {
      'midiNote': midiNote,
      'velocity': velocity,
    }).catchError((_) {});
  }

  @override
  void stopPianoNote(int midiNote) {
    _channel.invokeMethod<void>('stopPianoNote', {
      'midiNote': midiNote,
    }).catchError((_) {});
  }

  @override
  void playMetronomeClick({required bool accent, double volume = 0.85}) {
    _channel.invokeMethod<void>('playMetronomeClick', {
      'accent': accent,
      'volume': volume,
    }).catchError((_) {});
  }

  @override
  void stopAll() {
    _channel.invokeMethod<void>('stopAll').catchError((_) {});
  }

  @override
  void dispose() {
    stopAll();
  }
}
