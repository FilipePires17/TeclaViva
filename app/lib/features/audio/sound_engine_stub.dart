import 'sound_engine_backend.dart';

SoundEngineBackend createPlatformSoundBackend() => _NoopSoundBackend();

class _NoopSoundBackend implements SoundEngineBackend {
  @override
  void playPianoNote(int midiNote, {double velocity = 0.85}) {}

  @override
  void stopPianoNote(int midiNote) {}

  @override
  void playMetronomeClick({required bool accent, double volume = 0.85}) {}

  @override
  void stopAll() {}

  @override
  void dispose() {}
}
