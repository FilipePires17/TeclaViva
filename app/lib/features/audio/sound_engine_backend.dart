export 'sound_engine_stub.dart'
    if (dart.library.js_interop) 'sound_engine_web.dart'
    if (dart.library.io) 'sound_engine_io.dart';

abstract interface class SoundEngineBackend {
  void playPianoNote(int midiNote, {double velocity = 0.85});
  void stopPianoNote(int midiNote);
  void playMetronomeClick({required bool accent, double volume = 0.85});
  void stopAll();
  void dispose();
}
