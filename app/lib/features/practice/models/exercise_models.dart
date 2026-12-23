import 'package:flutter/material.dart';

enum Hand {
  right,
  left;

  String get labelPt => switch (this) {
        Hand.right => 'Mão Direita',
        Hand.left => 'Mão Esquerda',
      };

  String get shortLabel => switch (this) {
        Hand.right => 'MD',
        Hand.left => 'ME',
      };

  /// Distinct from feedback green/yellow/red so hand coding stays readable.
  Color get color => switch (this) {
        Hand.right => const Color(0xFF38BDF8), // Sky blue
        Hand.left => const Color(0xFFA78BFA), // Violet
      };
}

enum NoteAccuracy {
  pending,
  perfect,
  good,
  miss;

  String get labelPt => switch (this) {
        NoteAccuracy.pending => '',
        NoteAccuracy.perfect => 'Perfeito!',
        NoteAccuracy.good => 'Quase lá',
        NoteAccuracy.miss => 'Errou',
      };

  Color get color => switch (this) {
        NoteAccuracy.pending => Colors.transparent,
        NoteAccuracy.perfect => const Color(0xFF22C55E), // Green
        NoteAccuracy.good => const Color(0xFFEAB308), // Yellow
        NoteAccuracy.miss => const Color(0xFFEF4444), // Red
      };
}

class ExerciseNote {
  const ExerciseNote({
    required this.id,
    required this.midiNote,
    required this.startBeat,
    required this.durationBeats,
    required this.hand,
    required this.finger,
  });

  final int id;
  final int midiNote;
  final double startBeat;
  final double durationBeats;
  final Hand hand;
  final int finger;
}

class PracticeExercise {
  const PracticeExercise({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.bpm,
    required this.notes,
    this.beatsPerMeasure = 4,
    this.minMidi = 48, // C3
    this.maxMidi = 72, // C5
  });

  final String id;
  final String title;
  final String subtitle;
  final int bpm;
  final int beatsPerMeasure;
  final int minMidi;
  final int maxMidi;
  final List<ExerciseNote> notes;

  double get lastNoteEndBeat {
    if (notes.isEmpty) return 0.0;
    var maxEnd = 0.0;
    for (final n in notes) {
      final end = n.startBeat + n.durationBeats;
      if (end > maxEnd) maxEnd = end;
    }
    return maxEnd;
  }

  double get totalBeats => notes.isEmpty ? 4.0 : lastNoteEndBeat + 2.0;
}

class EvaluatedNote {
  const EvaluatedNote({
    required this.note,
    this.accuracy = NoteAccuracy.pending,
    this.timingErrorMs,
    this.hitAtBeat,
  });

  final ExerciseNote note;
  final NoteAccuracy accuracy;
  final double? timingErrorMs;
  final double? hitAtBeat;

  EvaluatedNote copyWith({
    NoteAccuracy? accuracy,
    double? timingErrorMs,
    double? hitAtBeat,
  }) {
    return EvaluatedNote(
      note: note,
      accuracy: accuracy ?? this.accuracy,
      timingErrorMs: timingErrorMs ?? this.timingErrorMs,
      hitAtBeat: hitAtBeat ?? this.hitAtBeat,
    );
  }
}

class FeedbackEvent {
  const FeedbackEvent({
    required this.accuracy,
    required this.midiNote,
    required this.label,
    required this.timestamp,
    this.timingErrorMs,
  });

  final NoteAccuracy accuracy;
  final int midiNote;
  final String label;
  final double? timingErrorMs;
  final DateTime timestamp;
}

class PracticeSummary {
  const PracticeSummary({
    required this.exerciseId,
    required this.totalNotes,
    required this.perfectCount,
    required this.goodCount,
    required this.missCount,
    required this.bestStreak,
    required this.accuracyPercent,
    required this.waitMode,
    required this.speedFactor,
  });

  final String exerciseId;
  final int totalNotes;
  final int perfectCount;
  final int goodCount;
  final int missCount;
  final int bestStreak;
  final double accuracyPercent;
  final bool waitMode;
  final double speedFactor;
}
