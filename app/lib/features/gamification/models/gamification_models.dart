import 'package:flutter/material.dart';

import '../../practice/models/exercise_models.dart';

enum TrackId {
  postureAndNotes,
  rightHand,
  leftHand;

  String get slug => switch (this) {
        TrackId.postureAndNotes => 'postura-e-notas',
        TrackId.rightHand => 'mao-direita',
        TrackId.leftHand => 'mao-esquerda',
      };

  String get titlePt => switch (this) {
        TrackId.postureAndNotes => 'Postura e Notas',
        TrackId.rightHand => 'Mão Direita',
        TrackId.leftHand => 'Mão Esquerda',
      };

  String get subtitlePt => switch (this) {
        TrackId.postureAndNotes =>
          'Dó central, postura natural e primeira música completa',
        TrackId.rightHand =>
          'Agilidade, posição de 5 dedos e melodias com a mão direita',
        TrackId.leftHand =>
          'Baixos estáveis, independência e leitura com a mão esquerda',
      };

  Color get accentColor => switch (this) {
        TrackId.postureAndNotes => const Color(0xFF38BDF8),
        TrackId.rightHand => const Color(0xFF22C55E),
        TrackId.leftHand => const Color(0xFFA78BFA),
      };
}

enum SkillNodeStatus {
  locked,
  available,
  completed,
}

class SkillNode {
  const SkillNode({
    required this.id,
    required this.track,
    required this.title,
    required this.description,
    required this.prerequisiteIds,
    required this.exercise,
    this.isBoss = false,
    this.minAccuracyToPass = 70.0,
    this.baseXp = 40,
  });

  final String id;
  final TrackId track;
  final String title;
  final String description;
  final List<String> prerequisiteIds;
  final PracticeExercise exercise;
  final bool isBoss;
  final double minAccuracyToPass;
  final int baseXp;
}

class XpBreakdown {
  const XpBreakdown({
    required this.baseXp,
    required this.accuracyBonus,
    required this.speedBonus,
    required this.consistencyBonus,
    required this.perfectBonus,
    required this.waitModeMultiplier,
    required this.totalXp,
  });

  final int baseXp;
  final int accuracyBonus;
  final int speedBonus;
  final int consistencyBonus;
  final int perfectBonus;
  final double waitModeMultiplier;
  final int totalXp;
}

enum MissionType {
  completeLessons,
  hitPerfectNotes,
  completeWithoutWaitMode,
  defeatBoss,
}

class Mission {
  const Mission({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.target,
    this.progress = 0,
    required this.xpReward,
    this.claimed = false,
  });

  final String id;
  final String title;
  final String description;
  final MissionType type;
  final int target;
  final int progress;
  final int xpReward;
  final bool claimed;

  bool get isCompleted => progress >= target;

  Mission copyWith({
    int? progress,
    bool? claimed,
  }) {
    return Mission(
      id: id,
      title: title,
      description: description,
      type: type,
      target: target,
      progress: progress ?? this.progress,
      xpReward: xpReward,
      claimed: claimed ?? this.claimed,
    );
  }
}

class LessonCompletionRecord {
  const LessonCompletionRecord({
    required this.lessonId,
    required this.bestAccuracy,
    required this.attempts,
    required this.passed,
    required this.lastPlayedAt,
  });

  final String lessonId;
  final double bestAccuracy;
  final int attempts;
  final bool passed;
  final DateTime lastPlayedAt;
}

class PracticeOutcome {
  const PracticeOutcome({
    required this.lessonId,
    required this.xp,
    required this.passed,
    required this.requiredAccuracy,
    required this.isBoss,
    required this.leveledUp,
    required this.newLevel,
    required this.newlyUnlockedNodeIds,
    required this.newlyCompletedMissions,
    required this.streakDays,
    required this.emittedEvents,
  });

  final String lessonId;
  final XpBreakdown xp;
  final bool passed;
  final double requiredAccuracy;
  final bool isBoss;
  final bool leveledUp;
  final int newLevel;
  final List<String> newlyUnlockedNodeIds;
  final List<Mission> newlyCompletedMissions;
  final int streakDays;
  final List<String> emittedEvents;
}
