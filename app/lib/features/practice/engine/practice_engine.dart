import 'package:flutter/foundation.dart';

import '../../audio/pitch_result.dart';
import '../models/exercise_models.dart';

enum PracticeStatus {
  idle,
  countdown,
  playing,
  waiting,
  paused,
  completed,
}

class _ActiveKeyFeedback {
  _ActiveKeyFeedback({
    required this.accuracy,
    required this.remainingSeconds,
  });

  final NoteAccuracy accuracy;
  double remainingSeconds;
}

class PracticeEngine extends ChangeNotifier {
  PracticeEngine({
    required this._exercise,
    this._waitMode = false,
    double speedFactor = 1.0,
    this.onNoteEvaluated,
    this.onCompleted,
    this.onMetronomeBeat,
  }) : _speedFactor = speedFactor.clamp(0.5, 1.0) {
    _resetNotes();
  }

  static const double perfectWindowMs = 120.0;
  static const double goodWindowMs = 280.0;
  static const double micBaseLatencyMs = 90.0;
  static const double micPerfectWindowMs = 175.0;
  static const double micGoodWindowMs = 360.0;
  static const double _keyFeedbackDurationSec = 0.45;
  static const double _waitBeatEpsilon = 0.05;
  static const double _minMicConfidence = 0.78;
  static const int _micStableFramesRequired = 2;
  static const int _minReattackFrames = 8;
  static const double _reattackRatio = 1.65;
  static const double _minReattackRms = 0.015;

  PracticeExercise _exercise;
  PracticeStatus _status = PracticeStatus.idle;
  bool _waitMode;
  double _speedFactor;
  double _latencyOffsetMs = 0.0;
  double _currentBeat = 0.0;
  int? _lastEmittedBeatIndex;
  bool _completionFired = false;

  late List<EvaluatedNote> _evaluatedNotes;
  final Set<int> _pressedKeys = <int>{};
  final Map<int, _ActiveKeyFeedback> _activeKeyFeedback = {};
  FeedbackEvent? _lastFeedback;

  int _perfectCount = 0;
  int _goodCount = 0;
  int _missCount = 0;
  int _currentStreak = 0;
  int _bestStreak = 0;

  // Acoustic microphone debounce & onset re-attack state.
  int? _candidateMicMidi;
  int _candidateMicFrames = 0;
  int? _activeMicMidi;
  double _minRmsSinceOnset = double.infinity;
  int _framesSinceLastOnset = 0;

  final void Function(EvaluatedNote evaluated)? onNoteEvaluated;
  final void Function(PracticeSummary summary)? onCompleted;
  final void Function(int measureBeat, bool isAccent)? onMetronomeBeat;

  PracticeExercise get exercise => _exercise;
  PracticeStatus get status => _status;
  bool get waitMode => _waitMode;
  double get speedFactor => _speedFactor;
  double get latencyOffsetMs => _latencyOffsetMs;
  double get effectiveBpm => _exercise.bpm * _speedFactor;
  double get currentBeat => _currentBeat;
  List<EvaluatedNote> get evaluatedNotes => List.unmodifiable(_evaluatedNotes);
  Set<int> get pressedKeys => Set.unmodifiable(_pressedKeys);
  FeedbackEvent? get lastFeedback => _lastFeedback;

  int get perfectCount => _perfectCount;
  int get goodCount => _goodCount;
  int get missCount => _missCount;
  int get currentStreak => _currentStreak;
  int get bestStreak => _bestStreak;

  int get evaluatedCount => _perfectCount + _goodCount + _missCount;

  double get accuracyPercent {
    if (evaluatedCount == 0) return 100.0;
    return ((_perfectCount + _goodCount * 0.6) / evaluatedCount) * 100.0;
  }

  PracticeSummary get summary => PracticeSummary(
        exerciseId: _exercise.id,
        totalNotes: _evaluatedNotes.length,
        perfectCount: _perfectCount,
        goodCount: _goodCount,
        missCount: _missCount,
        bestStreak: _bestStreak,
        accuracyPercent: accuracyPercent,
        waitMode: _waitMode,
        speedFactor: _speedFactor,
      );

  /// Current beat inside the measure, strictly in `1..beatsPerMeasure`.
  int get currentMeasureBeat {
    final bpm = _exercise.beatsPerMeasure;
    final raw = _currentBeat.floor();
    return (((raw % bpm) + bpm) % bpm) + 1;
  }

  /// Visual pulse strength (`1.0` at integer beat boundary, decaying to `0.0`).
  double get beatPulse {
    if (_status != PracticeStatus.countdown &&
        _status != PracticeStatus.playing &&
        _status != PracticeStatus.waiting) {
      return 0.0;
    }
    final frac = _currentBeat - _currentBeat.floorToDouble();
    if (frac >= 0.25) return 0.0;
    return 1.0 - (frac / 0.25);
  }

  /// Map of recent per-key feedback glows (auto-cleared in [advance]).
  Map<int, NoteAccuracy> get keyFeedback => {
        for (final entry in _activeKeyFeedback.entries)
          entry.key: entry.value.accuracy,
      };

  /// MIDI notes currently required in Wait Mode or approaching within 0.5 beats.
  Set<int> get waitingTargetNotes {
    final targets = <int>{};
    for (final ev in _evaluatedNotes) {
      if (ev.accuracy != NoteAccuracy.pending) continue;
      if (_status == PracticeStatus.waiting &&
          (ev.note.startBeat - _currentBeat).abs() <= _waitBeatEpsilon) {
        targets.add(ev.note.midiNote);
      } else if (_status != PracticeStatus.waiting) {
        final delta = ev.note.startBeat - _currentBeat;
        if (delta >= -0.15 && delta <= 0.5) {
          targets.add(ev.note.midiNote);
        }
      }
    }
    return targets;
  }

  /// Finger hints (`midiNote -> finger 1..5`) for upcoming/waiting notes.
  Map<int, int> get upcomingFingerHints {
    final hints = <int, int>{};
    for (final ev in _evaluatedNotes) {
      if (ev.accuracy != NoteAccuracy.pending) continue;
      final delta = ev.note.startBeat - _currentBeat;
      if (delta >= -0.15 && delta <= 1.0) {
        hints.putIfAbsent(ev.note.midiNote, () => ev.note.finger);
      }
    }
    return hints;
  }

  /// Hand color hints (`midiNote -> Hand`) for upcoming/waiting notes.
  Map<int, Hand> get upcomingHandHints {
    final hints = <int, Hand>{};
    for (final ev in _evaluatedNotes) {
      if (ev.accuracy != NoteAccuracy.pending) continue;
      final delta = ev.note.startBeat - _currentBeat;
      if (delta >= -0.15 && delta <= 1.0) {
        hints.putIfAbsent(ev.note.midiNote, () => ev.note.hand);
      }
    }
    return hints;
  }

  void _resetNotes() {
    _evaluatedNotes = _exercise.notes
        .map((n) => EvaluatedNote(note: n))
        .toList(growable: true);
    _perfectCount = 0;
    _goodCount = 0;
    _missCount = 0;
    _currentStreak = 0;
    _bestStreak = 0;
    _activeKeyFeedback.clear();
    _lastFeedback = null;
    _completionFired = false;
    _currentBeat = 0.0;
    _lastEmittedBeatIndex = null;
  }

  void loadExercise(PracticeExercise next) {
    _exercise = next;
    _status = PracticeStatus.idle;
    _pressedKeys.clear();
    _resetMicDebounce();
    _resetNotes();
    notifyListeners();
  }

  void start() {
    if (_status == PracticeStatus.idle || _status == PracticeStatus.completed) {
      _resetNotes();
      _currentBeat = -_exercise.beatsPerMeasure.toDouble();
      _status = PracticeStatus.countdown;
      _emitBeatIfChanged();
      notifyListeners();
      return;
    }
    if (_status == PracticeStatus.paused) {
      _status = _currentBeat < 0
          ? PracticeStatus.countdown
          : PracticeStatus.playing;
      notifyListeners();
    }
  }

  void pause() {
    if (_status == PracticeStatus.countdown ||
        _status == PracticeStatus.playing ||
        _status == PracticeStatus.waiting) {
      _status = PracticeStatus.paused;
      notifyListeners();
    }
  }

  void restart() {
    _resetNotes();
    _currentBeat = -_exercise.beatsPerMeasure.toDouble();
    _status = PracticeStatus.countdown;
    _emitBeatIfChanged();
    notifyListeners();
  }

  void _emitBeatIfChanged() {
    if (_status != PracticeStatus.countdown &&
        _status != PracticeStatus.playing) {
      return;
    }
    final beatIndex = _currentBeat.floor();
    if (beatIndex == _lastEmittedBeatIndex) return;
    _lastEmittedBeatIndex = beatIndex;
    final measureBeat = currentMeasureBeat;
    onMetronomeBeat?.call(measureBeat, measureBeat == 1);
  }

  void setWaitMode(bool enabled) {
    if (_waitMode == enabled) return;
    _waitMode = enabled;
    if (!enabled && _status == PracticeStatus.waiting) {
      _status = PracticeStatus.playing;
    }
    notifyListeners();
  }

  void setSpeedFactor(double value) {
    final clamped = value.clamp(0.5, 1.0);
    if ((_speedFactor - clamped).abs() < 1e-4) return;
    _speedFactor = clamped;
    notifyListeners();
  }

  void setLatencyOffsetMs(double ms) {
    final clamped = ms.clamp(-150.0, 250.0);
    if ((_latencyOffsetMs - clamped).abs() < 1e-4) return;
    _latencyOffsetMs = clamped;
    notifyListeners();
  }

  void advance(Duration dt) {
    if (dt <= Duration.zero) return;

    final elapsedSec = dt.inMicroseconds / 1e6;
    var dirty = _decayKeyFeedback(elapsedSec);

    if (_status != PracticeStatus.countdown &&
        _status != PracticeStatus.playing &&
        _status != PracticeStatus.waiting) {
      if (dirty) notifyListeners();
      return;
    }

    final deltaBeats = elapsedSec * (effectiveBpm / 60.0);

    if (_waitMode) {
      final nextBeat = _earliestPendingBeat();
      if (nextBeat != null) {
        if (_currentBeat + deltaBeats >= nextBeat) {
          _currentBeat = nextBeat;
          _status = PracticeStatus.waiting;
        } else {
          _currentBeat += deltaBeats;
          _status = _currentBeat < 0
              ? PracticeStatus.countdown
              : PracticeStatus.playing;
          _emitBeatIfChanged();
        }
      } else {
        _currentBeat += deltaBeats;
        _status = PracticeStatus.playing;
        _emitBeatIfChanged();
        if (_currentBeat >= _exercise.lastNoteEndBeat + 0.5) {
          _complete();
        }
      }
      dirty = true;
    } else {
      _currentBeat += deltaBeats;
      _status = _currentBeat < 0
          ? PracticeStatus.countdown
          : PracticeStatus.playing;
      _emitBeatIfChanged();

      final missWindowBeats =
          (goodWindowMs / 1000.0) * (effectiveBpm / 60.0);

      for (var i = 0; i < _evaluatedNotes.length; i++) {
        final ev = _evaluatedNotes[i];
        if (ev.accuracy != NoteAccuracy.pending) continue;
        if (_currentBeat - ev.note.startBeat > missWindowBeats) {
          final updated = ev.copyWith(accuracy: NoteAccuracy.miss);
          _evaluatedNotes[i] = updated;
          _missCount++;
          _currentStreak = 0;
          _setKeyFeedback(ev.note.midiNote, NoteAccuracy.miss);
          _lastFeedback = FeedbackEvent(
            accuracy: NoteAccuracy.miss,
            midiNote: ev.note.midiNote,
            label: NoteAccuracy.miss.labelPt,
            timestamp: DateTime.now(),
          );
          onNoteEvaluated?.call(updated);
        }
      }

      if (_currentBeat >= _exercise.totalBeats) {
        _complete();
      }
      dirty = true;
    }

    if (dirty) notifyListeners();
  }

  void handleNoteOn(int midiNote, {bool isAcousticMic = false}) {
    _pressedKeys.add(midiNote);

    if (_status != PracticeStatus.playing &&
        _status != PracticeStatus.waiting &&
        _status != PracticeStatus.countdown) {
      notifyListeners();
      return;
    }

    if (_waitMode && _status == PracticeStatus.waiting) {
      final index = _evaluatedNotes.indexWhere(
        (ev) =>
            ev.accuracy == NoteAccuracy.pending &&
            ev.note.midiNote == midiNote &&
            (ev.note.startBeat - _currentBeat).abs() <= _waitBeatEpsilon,
      );

      if (index >= 0) {
        final updated = _evaluatedNotes[index].copyWith(
          accuracy: NoteAccuracy.perfect,
          timingErrorMs: 0.0,
          hitAtBeat: _currentBeat,
        );
        _evaluatedNotes[index] = updated;
        _perfectCount++;
        _currentStreak++;
        if (_currentStreak > _bestStreak) _bestStreak = _currentStreak;
        _setKeyFeedback(midiNote, NoteAccuracy.perfect);
        _lastFeedback = FeedbackEvent(
          accuracy: NoteAccuracy.perfect,
          midiNote: midiNote,
          label: NoteAccuracy.perfect.labelPt,
          timingErrorMs: 0.0,
          timestamp: DateTime.now(),
        );
        onNoteEvaluated?.call(updated);

        final remainingAtBeat = _evaluatedNotes.any(
          (ev) =>
              ev.accuracy == NoteAccuracy.pending &&
              (ev.note.startBeat - _currentBeat).abs() <= _waitBeatEpsilon,
        );
        if (!remainingAtBeat) {
          if (_earliestPendingBeat() == null) {
            _status = PracticeStatus.playing;
          } else {
            _status = PracticeStatus.playing;
          }
        }
      } else {
        _setKeyFeedback(midiNote, NoteAccuracy.miss);
        _lastFeedback = FeedbackEvent(
          accuracy: NoteAccuracy.miss,
          midiNote: midiNote,
          label: 'Nota incorreta',
          timestamp: DateTime.now(),
        );
      }

      notifyListeners();
      return;
    }

    // Normal timing evaluation mode.
    final msPerBeat = 60000.0 / effectiveBpm;
    final effectiveLatencyMs =
        _latencyOffsetMs + (isAcousticMic ? micBaseLatencyMs : 0.0);
    final effPerfectWindowMs =
        isAcousticMic ? micPerfectWindowMs : perfectWindowMs;
    final effGoodWindowMs = isAcousticMic ? micGoodWindowMs : goodWindowMs;

    int? bestIndex;
    double bestAbsErrorMs = double.infinity;
    double bestSignedErrorMs = 0.0;

    for (var i = 0; i < _evaluatedNotes.length; i++) {
      final ev = _evaluatedNotes[i];
      if (ev.accuracy != NoteAccuracy.pending) continue;
      if (ev.note.midiNote != midiNote) continue;
      final errorMs =
          (_currentBeat - ev.note.startBeat) * msPerBeat - effectiveLatencyMs;
      final absErr = errorMs.abs();
      if (absErr < bestAbsErrorMs) {
        bestAbsErrorMs = absErr;
        bestSignedErrorMs = errorMs;
        bestIndex = i;
      }
    }

    if (bestIndex != null && bestAbsErrorMs <= effGoodWindowMs) {
      final accuracy = bestAbsErrorMs <= effPerfectWindowMs
          ? NoteAccuracy.perfect
          : NoteAccuracy.good;
      final updated = _evaluatedNotes[bestIndex].copyWith(
        accuracy: accuracy,
        timingErrorMs: bestSignedErrorMs,
        hitAtBeat: _currentBeat,
      );
      _evaluatedNotes[bestIndex] = updated;
      if (accuracy == NoteAccuracy.perfect) {
        _perfectCount++;
      } else {
        _goodCount++;
      }
      _currentStreak++;
      if (_currentStreak > _bestStreak) _bestStreak = _currentStreak;
      _setKeyFeedback(midiNote, accuracy);
      _lastFeedback = FeedbackEvent(
        accuracy: accuracy,
        midiNote: midiNote,
        label: accuracy.labelPt,
        timingErrorMs: bestSignedErrorMs,
        timestamp: DateTime.now(),
      );
      onNoteEvaluated?.call(updated);
    } else if (_status != PracticeStatus.countdown && !isAcousticMic) {
      _setKeyFeedback(midiNote, NoteAccuracy.miss);
      _lastFeedback = FeedbackEvent(
        accuracy: NoteAccuracy.miss,
        midiNote: midiNote,
        label: 'Nota incorreta',
        timestamp: DateTime.now(),
      );
    }

    notifyListeners();
  }

  void handleNoteOff(int midiNote) {
    if (_pressedKeys.remove(midiNote)) {
      notifyListeners();
    }
  }

  void handleMicrophonePitch(PitchResult result) {
    if (!result.isVoiced || result.confidence < _minMicConfidence) {
      if (_activeMicMidi != null) {
        final prev = _activeMicMidi!;
        _activeMicMidi = null;
        handleNoteOff(prev);
      }
      _candidateMicMidi = null;
      _candidateMicFrames = 0;
      _minRmsSinceOnset = double.infinity;
      _framesSinceLastOnset = 0;
      return;
    }

    final midi = result.midiNote;

    // Detect re-attack (onset) when a repeated key is struck while still ringing.
    if (_activeMicMidi == midi) {
      _framesSinceLastOnset++;
      if (result.rms > 0) {
        if (result.rms < _minRmsSinceOnset) {
          _minRmsSinceOnset = result.rms;
        }
        if (_framesSinceLastOnset >= _minReattackFrames &&
            result.rms >= _minRmsSinceOnset * _reattackRatio &&
            result.rms >= _minReattackRms) {
          _framesSinceLastOnset = 0;
          _minRmsSinceOnset = result.rms;
          handleNoteOn(midi, isAcousticMic: true);
        }
      }
      return;
    }

    if (_candidateMicMidi == midi) {
      _candidateMicFrames++;
    } else {
      _candidateMicMidi = midi;
      _candidateMicFrames = 1;
    }

    if (_candidateMicFrames >= _micStableFramesRequired) {
      if (_activeMicMidi != null) {
        handleNoteOff(_activeMicMidi!);
      }
      _activeMicMidi = midi;
      _framesSinceLastOnset = 0;
      _minRmsSinceOnset = result.rms > 0 ? result.rms : double.infinity;
      handleNoteOn(midi, isAcousticMic: true);
    }
  }

  void _resetMicDebounce() {
    _candidateMicMidi = null;
    _candidateMicFrames = 0;
    _activeMicMidi = null;
    _minRmsSinceOnset = double.infinity;
    _framesSinceLastOnset = 0;
  }

  double? _earliestPendingBeat() {
    double? earliest;
    for (final ev in _evaluatedNotes) {
      if (ev.accuracy != NoteAccuracy.pending) continue;
      if (earliest == null || ev.note.startBeat < earliest) {
        earliest = ev.note.startBeat;
      }
    }
    return earliest;
  }

  void _setKeyFeedback(int midiNote, NoteAccuracy accuracy) {
    _activeKeyFeedback[midiNote] = _ActiveKeyFeedback(
      accuracy: accuracy,
      remainingSeconds: _keyFeedbackDurationSec,
    );
  }

  bool _decayKeyFeedback(double elapsedSec) {
    if (_activeKeyFeedback.isEmpty) return false;
    final toRemove = <int>[];
    for (final entry in _activeKeyFeedback.entries) {
      entry.value.remainingSeconds -= elapsedSec;
      if (entry.value.remainingSeconds <= 0) {
        toRemove.add(entry.key);
      }
    }
    for (final key in toRemove) {
      _activeKeyFeedback.remove(key);
    }
    return toRemove.isNotEmpty;
  }

  void _complete() {
    _status = PracticeStatus.completed;
    if (!_completionFired) {
      _completionFired = true;
      onCompleted?.call(summary);
    }
  }
}
