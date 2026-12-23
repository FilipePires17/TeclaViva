import 'package:flutter/foundation.dart';

import 'sound_engine_backend.dart';

class TeclaSoundService extends ChangeNotifier {
  TeclaSoundService({SoundEngineBackend? backend})
      : _backend = backend ?? createPlatformSoundBackend();

  final SoundEngineBackend _backend;

  bool _metronomeSoundEnabled = true;
  bool _pianoSoundEnabled = true;
  double _masterVolume = 0.85;

  bool get metronomeSoundEnabled => _metronomeSoundEnabled;
  bool get pianoSoundEnabled => _pianoSoundEnabled;
  double get masterVolume => _masterVolume;

  void setMetronomeSoundEnabled(bool enabled) {
    if (_metronomeSoundEnabled == enabled) return;
    _metronomeSoundEnabled = enabled;
    notifyListeners();
  }

  void setPianoSoundEnabled(bool enabled) {
    if (_pianoSoundEnabled == enabled) return;
    _pianoSoundEnabled = enabled;
    if (!enabled) {
      _backend.stopAll();
    }
    notifyListeners();
  }

  void setMasterVolume(double volume) {
    final clamped = volume.clamp(0.0, 1.0);
    if ((_masterVolume - clamped).abs() < 1e-4) return;
    _masterVolume = clamped;
    notifyListeners();
  }

  void playPianoNote(int midiNote, {double velocity = 0.85}) {
    if (!_pianoSoundEnabled) return;
    _backend.playPianoNote(
      midiNote,
      velocity: (velocity * _masterVolume).clamp(0.0, 1.0),
    );
  }

  void stopPianoNote(int midiNote) {
    _backend.stopPianoNote(midiNote);
  }

  void playMetronomeClick({required bool accent}) {
    if (!_metronomeSoundEnabled) return;
    _backend.playMetronomeClick(accent: accent, volume: _masterVolume);
  }

  void stopAll() {
    _backend.stopAll();
  }

  @override
  void dispose() {
    _backend.dispose();
    super.dispose();
  }
}
