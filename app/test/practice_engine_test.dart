import 'package:flutter_test/flutter_test.dart';
import 'package:tecla_viva/features/audio/pitch_result.dart';
import 'package:tecla_viva/features/practice/engine/practice_engine.dart';
import 'package:tecla_viva/features/practice/models/exercise_models.dart';

PracticeExercise _simpleExercise() {
  return const PracticeExercise(
    id: 'test-ex',
    title: 'Teste',
    subtitle: 'Subtítulo',
    bpm: 60, // 1 beat = 1000 ms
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
      ExerciseNote(
        id: 2,
        midiNote: 62,
        startBeat: 1,
        durationBeats: 1,
        hand: Hand.right,
        finger: 2,
      ),
    ],
  );
}

void main() {
  group('PracticeEngine', () {
    test('counts down and scales playback by speedFactor', () {
      final engine = PracticeEngine(
        exercise: _simpleExercise(),
        speedFactor: 0.5,
      );
      engine.start();
      expect(engine.status, PracticeStatus.countdown);
      expect(engine.currentBeat, -4.0);
      expect(engine.effectiveBpm, 30.0);

      // At 30 BPM, 2 seconds = 1 beat.
      engine.advance(const Duration(seconds: 2));
      expect(engine.currentBeat, closeTo(-3.0, 0.001));
      expect(engine.currentMeasureBeat, 2);
    });

    test('evaluates perfect (green), good (yellow), and automatic miss (red)',
        () {
      final engine = PracticeEngine(exercise: _simpleExercise());
      engine.start();
      // Advance 4 seconds to reach beat 0 (60 BPM).
      engine.advance(const Duration(seconds: 4));
      expect(engine.status, PracticeStatus.playing);
      expect(engine.currentBeat, closeTo(0.0, 0.001));

      // Hit note 1 within 120ms -> perfect.
      engine.advance(const Duration(milliseconds: 50));
      engine.handleNoteOn(60);
      expect(engine.evaluatedNotes[0].accuracy, NoteAccuracy.perfect);
      expect(engine.perfectCount, 1);

      // Advance past note 2 + >280ms -> automatic miss.
      engine.advance(const Duration(milliseconds: 1400));
      expect(engine.evaluatedNotes[1].accuracy, NoteAccuracy.miss);
      expect(engine.missCount, 1);

      // Advance to completion.
      engine.advance(const Duration(seconds: 5));
      expect(engine.status, PracticeStatus.completed);
      expect(engine.summary.totalNotes, 2);
    });

    test('good timing window yields yellow accuracy', () {
      final engine = PracticeEngine(exercise: _simpleExercise());
      engine.start();
      engine.advance(const Duration(seconds: 4));
      // 200ms late (>120ms, <=280ms) -> good (yellow).
      engine.advance(const Duration(milliseconds: 200));
      engine.handleNoteOn(60);
      expect(engine.evaluatedNotes[0].accuracy, NoteAccuracy.good);
      expect(engine.goodCount, 1);
    });

    test('Wait Mode pauses at startBeat until correct note is played', () {
      final engine = PracticeEngine(
        exercise: _simpleExercise(),
        waitMode: true,
      );
      engine.start();
      engine.advance(const Duration(seconds: 5));
      expect(engine.status, PracticeStatus.waiting);
      expect(engine.currentBeat, closeTo(0.0, 0.001));
      expect(engine.waitingTargetNotes, {60});

      // Wrong note does not advance.
      engine.handleNoteOn(61);
      expect(engine.status, PracticeStatus.waiting);
      expect(engine.lastFeedback?.accuracy, NoteAccuracy.miss);
      expect(engine.evaluatedNotes[0].accuracy, NoteAccuracy.pending);

      // Correct note marks perfect and resumes playback.
      engine.handleNoteOn(60);
      expect(engine.evaluatedNotes[0].accuracy, NoteAccuracy.perfect);
      expect(engine.status, PracticeStatus.playing);
    });

    test('debounces microphone pitch (requires 2 stable frames)', () {
      final engine = PracticeEngine(
        exercise: _simpleExercise(),
        waitMode: true,
      );
      engine.start();
      engine.advance(const Duration(seconds: 5));
      expect(engine.status, PracticeStatus.waiting);

      const voicedC4 = PitchResult(
        frequencyHz: 261.63,
        confidence: 0.92,
        midiNote: 60,
        centsOffset: 0,
        isVoiced: true,
      );

      // 1st frame should not trigger yet.
      engine.handleMicrophonePitch(voicedC4);
      expect(engine.evaluatedNotes[0].accuracy, NoteAccuracy.pending);

      // 2nd stable frame triggers Note On.
      engine.handleMicrophonePitch(voicedC4);
      expect(engine.evaluatedNotes[0].accuracy, NoteAccuracy.perfect);
    });
  });
}
