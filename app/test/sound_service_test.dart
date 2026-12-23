import 'package:flutter_test/flutter_test.dart';
import 'package:tecla_viva/features/audio/sound_engine_backend.dart';
import 'package:tecla_viva/features/audio/sound_service.dart';
import 'package:tecla_viva/features/practice/engine/practice_engine.dart';
import 'package:tecla_viva/features/practice/models/exercise_models.dart';

class _FakeSoundBackend implements SoundEngineBackend {
  final List<int> playedNotes = [];
  final List<int> stoppedNotes = [];
  final List<bool> clicks = [];
  bool stoppedAll = false;

  @override
  void playPianoNote(int midiNote, {double velocity = 0.85}) {
    playedNotes.add(midiNote);
  }

  @override
  void stopPianoNote(int midiNote) {
    stoppedNotes.add(midiNote);
  }

  @override
  void playMetronomeClick({required bool accent, double volume = 0.85}) {
    clicks.add(accent);
  }

  @override
  void stopAll() {
    stoppedAll = true;
  }

  @override
  void dispose() {}
}

void main() {
  test('TeclaSoundService routes and mutes piano and metronome independently',
      () {
    final fake = _FakeSoundBackend();
    final service = TeclaSoundService(backend: fake);

    service.playPianoNote(60);
    service.stopPianoNote(60);
    service.playMetronomeClick(accent: true);
    expect(fake.playedNotes, [60]);
    expect(fake.stoppedNotes, [60]);
    expect(fake.clicks, [true]);

    service.setMetronomeSoundEnabled(false);
    service.playMetronomeClick(accent: false);
    expect(fake.clicks, [true]);

    service.setPianoSoundEnabled(false);
    expect(fake.stoppedAll, isTrue);
    service.playPianoNote(64);
    expect(fake.playedNotes, [60]);
  });

  test('PracticeEngine emits metronome clicks and pauses them in Wait Mode', () {
    final beats = <(int, bool)>[];
    final engine = PracticeEngine(
      exercise: const PracticeExercise(
        id: 'metro-test',
        title: 'Metrônomo',
        subtitle: '',
        bpm: 60, // 1 beat = 1s
        beatsPerMeasure: 4,
        notes: [
          ExerciseNote(
            id: 1,
            midiNote: 60,
            startBeat: 0,
            durationBeats: 1,
            hand: Hand.right,
            finger: 1,
          ),
        ],
      ),
      waitMode: true,
      onMetronomeBeat: (beat, isAccent) => beats.add((beat, isAccent)),
    );

    engine.start(); // beat -4 -> measureBeat 1 (accent)
    engine.advance(const Duration(seconds: 1)); // beat -3 -> 2
    engine.advance(const Duration(seconds: 1)); // beat -2 -> 3
    engine.advance(const Duration(seconds: 1)); // beat -1 -> 4
    expect(beats, [(1, true), (2, false), (3, false), (4, false)]);

    // Enter Wait Mode at beat 0 -> should not keep clicking while waiting.
    engine.advance(const Duration(seconds: 2));
    expect(engine.status, PracticeStatus.waiting);
    final countWhenWaiting = beats.length;
    engine.advance(const Duration(seconds: 3));
    expect(beats.length, countWhenWaiting);
  });
}
