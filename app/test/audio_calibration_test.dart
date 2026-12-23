import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tecla_viva/features/audio/audio_calibration.dart';
import 'package:tecla_viva/features/audio/circular_audio_buffer.dart';
import 'package:tecla_viva/features/audio/pitch_result.dart';
import 'package:tecla_viva/features/practice/engine/practice_engine.dart';
import 'package:tecla_viva/features/practice/models/exercise_models.dart';

void main() {
  group('CircularAudioBuffer', () {
    test('copies frames in FIFO order and discards hops cleanly', () {
      final buf = CircularAudioBuffer(8);
      buf.write(Float32List.fromList([1, 2, 3, 4]));
      final frame = Float32List(4);

      expect(buf.available, 4);
      expect(buf.copyFrame(frame), isTrue);
      expect(frame, [1, 2, 3, 4]);

      buf.discard(2);
      buf.write(Float32List.fromList([5, 6]));
      expect(buf.copyFrame(frame), isTrue);
      expect(frame, [3, 4, 5, 6]);
    });
  });

  group('AudioCalibrationController', () {
    test('calibrates noise floor and checks reference note C4', () {
      final cal = AudioCalibrationController();
      final newGate = cal.calibrateNoiseFloor([0.008, 0.012, 0.010]);
      expect(cal.measuredNoiseFloorRms, closeTo(0.010, 0.0001));
      expect(newGate, closeTo(0.025, 0.0001));

      final match = cal.verifyReferenceNote(
        const PitchResult(
          frequencyHz: 261.63,
          confidence: 0.92,
          midiNote: 60,
          centsOffset: 0.2,
          isVoiced: true,
        ),
      );
      expect(match.matched, isTrue);
      expect(match.detectedLabel, 'Dó 4');

      final wrong = cal.verifyReferenceNote(
        const PitchResult(
          frequencyHz: 440.0,
          confidence: 0.95,
          midiNote: 69,
          centsOffset: 0.0,
          isVoiced: true,
        ),
      );
      expect(wrong.matched, isFalse);
      expect(wrong.detectedLabel, 'Lá 4');
    });

    test('switches to low-latency Android profile and clamps latency offset',
        () {
      final cal = AudioCalibrationController();
      cal.setPerformanceProfile(AudioPerformanceProfile.lowLatencyAndroid);
      expect(cal.performanceProfile.frameSize, 1024);
      expect(cal.performanceProfile.hopSize, 256);

      cal.setLatencyOffsetMs(400);
      expect(cal.latencyOffsetMs, 250.0);
      cal.setLatencyOffsetMs(-300);
      expect(cal.latencyOffsetMs, -150.0);
    });
  });

  group('PracticeEngine latency compensation', () {
    test('compensates microphone latency offset when grading notes', () {
      final engine = PracticeEngine(
        exercise: const PracticeExercise(
          id: 'lat-test',
          title: 'Latência',
          subtitle: '',
          bpm: 60,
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
      );
      engine.setLatencyOffsetMs(80);
      engine.start();
      // Reach beat 0 (4s countdown) + 80ms late hit.
      engine.advance(const Duration(milliseconds: 4080));
      engine.handleNoteOn(60);

      expect(engine.evaluatedNotes.first.accuracy, NoteAccuracy.perfect);
      expect(engine.evaluatedNotes.first.timingErrorMs!.abs(), lessThan(5.0));
    });

    test('detects repeated notes via RMS re-attack onset on acoustic mic', () {
      final engine = PracticeEngine(
        exercise: const PracticeExercise(
          id: 'reattack-test',
          title: 'Repetição',
          subtitle: '',
          bpm: 60,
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
              midiNote: 60,
              startBeat: 1,
              durationBeats: 1,
              hand: Hand.right,
              finger: 1,
            ),
          ],
        ),
        waitMode: true,
      );
      engine.start();
      engine.advance(const Duration(seconds: 5));
      expect(engine.status, PracticeStatus.waiting);

      PitchResult c4(double rms) => PitchResult(
            frequencyHz: 261.63,
            confidence: 0.92,
            midiNote: 60,
            centsOffset: 0,
            isVoiced: true,
            rms: rms,
          );

      // First strike (2 stable frames) hits note 1.
      engine.handleMicrophonePitch(c4(0.06));
      engine.handleMicrophonePitch(c4(0.055));
      expect(engine.evaluatedNotes[0].accuracy, NoteAccuracy.perfect);

      // Advance to wait on note 2 while C4 rings down to 0.015.
      engine.advance(const Duration(seconds: 2));
      expect(engine.status, PracticeStatus.waiting);
      for (var i = 0; i < 8; i++) {
        engine.handleMicrophonePitch(c4(0.015));
      }
      expect(engine.evaluatedNotes[1].accuracy, NoteAccuracy.pending);

      // Sudden RMS re-attack (0.05 >= 0.015 * 1.65) triggers note 2!
      engine.handleMicrophonePitch(c4(0.05));
      expect(engine.evaluatedNotes[1].accuracy, NoteAccuracy.perfect);
    });

    test('acoustic mic base latency compensation awards perfect at 130ms late',
        () {
      final engine = PracticeEngine(
        exercise: const PracticeExercise(
          id: 'mic-win',
          title: 'Janela Mic',
          subtitle: '',
          bpm: 60,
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
      );
      engine.start();
      engine.advance(const Duration(milliseconds: 4130));
      engine.handleNoteOn(60, isAcousticMic: true);
      expect(engine.evaluatedNotes.first.accuracy, NoteAccuracy.perfect);
    });
  });
}
