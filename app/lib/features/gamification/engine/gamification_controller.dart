import 'package:flutter/foundation.dart';

import '../../practice/models/exercise_models.dart';
import '../curriculum/initial_curriculum.dart';
import '../models/gamification_models.dart';
import '../storage/gamification_storage.dart';

class GamificationController extends ChangeNotifier {
  GamificationController({
    this.skillTree = kInitialSkillTree,
    this.onEmitEvent,
    this.storage,
  }) : _missions = _createInitialMissions();

  final List<SkillNode> skillTree;
  final GamificationStorage? storage;
  final void Function(
    String eventType,
    String? lessonId,
    Map<String, dynamic> payload,
  )? onEmitEvent;

  int _totalXp = 0;
  int _currentStreakDays = 0;
  int _longestStreakDays = 0;
  DateTime? _lastPracticeDate;
  final Set<String> _practicedDateKeys = <String>{};
  final Map<String, LessonCompletionRecord> _completions = {};
  final List<Mission> _missions;

  static List<Mission> _createInitialMissions() => [
        const Mission(
          id: 'm-2-licoes',
          title: 'Pratique 2 lições',
          description: 'Conclua duas sessões de exercício para criar ritmo.',
          type: MissionType.completeLessons,
          target: 2,
          xpReward: 50,
        ),
        const Mission(
          id: 'm-15-perfeitas',
          title: 'Acerte 15 notas Perfeitas',
          description: 'Busque o feedback verde tocando no tempo exato.',
          type: MissionType.hitPerfectNotes,
          target: 15,
          xpReward: 40,
        ),
        const Mission(
          id: 'm-sem-espera',
          title: 'Conclua 1 lição sem Modo Espera',
          description: 'Acompanhe o metrônomo do início ao fim.',
          type: MissionType.completeWithoutWaitMode,
          target: 1,
          xpReward: 60,
        ),
        const Mission(
          id: 'm-chefao',
          title: 'Vença 1 Desafio Chefão (≥80%)',
          description: 'Derrote uma música de domínio público na trilha.',
          type: MissionType.defeatBoss,
          target: 1,
          xpReward: 100,
        ),
      ];

  int get totalXp => _totalXp;
  int get currentStreakDays => _currentStreakDays;
  int get longestStreakDays => _longestStreakDays;
  Set<String> get practicedDateKeys => Set.unmodifiable(_practicedDateKeys);
  int get weeklyGoalDays => 4;
  List<Mission> get missions => List.unmodifiable(_missions);
  Map<String, LessonCompletionRecord> get completions =>
      Map.unmodifiable(_completions);

  /// Incremental XP threshold to advance from [lvl] to `lvl + 1`.
  static int xpForLevelStep(int lvl) => 100 + (lvl - 1) * 50;

  ({int level, int xpIntoLevel, int xpRequired}) _computeLevelState() {
    var lvl = 1;
    var remaining = _totalXp;
    while (remaining >= xpForLevelStep(lvl)) {
      remaining -= xpForLevelStep(lvl);
      lvl++;
    }
    return (
      level: lvl,
      xpIntoLevel: remaining,
      xpRequired: xpForLevelStep(lvl),
    );
  }

  int get level => _computeLevelState().level;
  int get xpIntoCurrentLevel => _computeLevelState().xpIntoLevel;
  int get xpRequiredForNextLevel => _computeLevelState().xpRequired;

  double get levelProgress {
    final state = _computeLevelState();
    return (state.xpIntoLevel / state.xpRequired).clamp(0.0, 1.0);
  }

  SkillNodeStatus statusForNode(String nodeId) {
    if (_completions[nodeId]?.passed == true) {
      return SkillNodeStatus.completed;
    }
    final node = findSkillNodeById(nodeId, tree: skillTree);
    if (node == null) return SkillNodeStatus.locked;
    final allPrereqsMet = node.prerequisiteIds.every(
      (preId) => _completions[preId]?.passed == true,
    );
    return allPrereqsMet ? SkillNodeStatus.available : SkillNodeStatus.locked;
  }

  List<SkillNode> nodesForTrack(TrackId track) {
    return skillTree.where((n) => n.track == track).toList(growable: false);
  }

  bool isTrackUnlocked(TrackId track) {
    return nodesForTrack(track)
        .any((n) => statusForNode(n.id) != SkillNodeStatus.locked);
  }

  static XpBreakdown calculateXp({
    required PracticeSummary summary,
    required SkillNode node,
    required int streakDays,
    required bool passed,
  }) {
    if (!passed) {
      final acc = ((summary.accuracyPercent / 100.0) * 10).round();
      return XpBreakdown(
        baseXp: 15,
        accuracyBonus: acc,
        speedBonus: 0,
        consistencyBonus: 0,
        perfectBonus: 0,
        waitModeMultiplier: 1.0,
        totalXp: 15 + acc,
      );
    }

    final baseXp = node.baseXp;
    final accuracyBonus = ((summary.accuracyPercent / 100.0) * 40).round();
    final speedBonus =
        (((summary.speedFactor - 0.5) / 0.5).clamp(0.0, 1.0) * 25).round();
    final waitModeMultiplier = summary.waitMode ? 0.75 : 1.0;
    final consistencyBonus =
        streakDays >= 2 ? (streakDays * 5).clamp(0, 25) : 0;
    final isPerfect = !summary.waitMode &&
        summary.missCount == 0 &&
        summary.accuracyPercent >= 99.5;
    final perfectBonus = isPerfect ? 20 : 0;

    final totalXp = baseXp +
        ((accuracyBonus + speedBonus) * waitModeMultiplier).round() +
        consistencyBonus +
        perfectBonus;

    return XpBreakdown(
      baseXp: baseXp,
      accuracyBonus: accuracyBonus,
      speedBonus: speedBonus,
      consistencyBonus: consistencyBonus,
      perfectBonus: perfectBonus,
      waitModeMultiplier: waitModeMultiplier,
      totalXp: totalXp,
    );
  }

  static String _formatDateKey(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  void _updateStreak(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    _practicedDateKeys.add(_formatDateKey(today));

    if (_lastPracticeDate == null) {
      _currentStreakDays = 1;
    } else {
      final diffDays = today.difference(_lastPracticeDate!).inDays;
      if (diffDays == 1) {
        _currentStreakDays++;
      } else if (diffDays > 1) {
        _currentStreakDays = 1;
      }
    }
    _lastPracticeDate = today;
    if (_currentStreakDays > _longestStreakDays) {
      _longestStreakDays = _currentStreakDays;
    }
  }

  PracticeOutcome recordLessonCompletion(
    PracticeSummary summary, {
    DateTime? now,
  }) {
    final previousLevel = level;
    final previouslyUnlocked = {
      for (final node in skillTree)
        if (statusForNode(node.id) != SkillNodeStatus.locked) node.id,
    };

    final node = findSkillNodeById(summary.exerciseId, tree: skillTree) ??
        SkillNode(
          id: summary.exerciseId,
          track: TrackId.postureAndNotes,
          title: summary.exerciseId,
          description: '',
          prerequisiteIds: const [],
          exercise: PracticeExercise(
            id: summary.exerciseId,
            title: summary.exerciseId,
            subtitle: '',
            bpm: 60,
            notes: const [],
          ),
        );

    final passed = summary.accuracyPercent >= node.minAccuracyToPass;
    final localNow = now ?? DateTime.now();
    _updateStreak(localNow);

    final xp = calculateXp(
      summary: summary,
      node: node,
      streakDays: _currentStreakDays,
      passed: passed,
    );
    _totalXp += xp.totalXp;

    final prev = _completions[node.id];
    _completions[node.id] = LessonCompletionRecord(
      lessonId: node.id,
      bestAccuracy: prev == null
          ? summary.accuracyPercent
          : (summary.accuracyPercent > prev.bestAccuracy
              ? summary.accuracyPercent
              : prev.bestAccuracy),
      attempts: (prev?.attempts ?? 0) + 1,
      passed: (prev?.passed ?? false) || passed,
      lastPlayedAt: localNow,
    );

    final emitted = <String>['licao_concluida'];
    onEmitEvent?.call('licao_concluida', node.id, {
      'accuracyPercent': summary.accuracyPercent,
      'passed': passed,
      'xp': xp.totalXp,
      'waitMode': summary.waitMode,
      'speedFactor': summary.speedFactor,
    });

    if (xp.perfectBonus > 0) {
      emitted.add('exercicio_perfeito');
      onEmitEvent?.call('exercicio_perfeito', node.id, {
        'accuracyPercent': summary.accuracyPercent,
      });
    }
    if (node.isBoss && passed) {
      emitted.add('chefao_derrotado');
      onEmitEvent?.call('chefao_derrotado', node.id, {
        'accuracyPercent': summary.accuracyPercent,
      });
    }

    // Update short missions and claim rewards once.
    final newlyCompletedMissions = <Mission>[];
    for (var i = 0; i < _missions.length; i++) {
      final m = _missions[i];
      if (m.claimed) continue;

      final delta = switch (m.type) {
        MissionType.completeLessons => 1,
        MissionType.hitPerfectNotes => summary.perfectCount,
        MissionType.completeWithoutWaitMode =>
          (!summary.waitMode && passed) ? 1 : 0,
        MissionType.defeatBoss => (node.isBoss && passed) ? 1 : 0,
      };
      if (delta <= 0) continue;

      final updated = m.copyWith(
        progress: (m.progress + delta).clamp(0, m.target),
      );
      if (updated.isCompleted && !updated.claimed) {
        final claimed = updated.copyWith(claimed: true);
        _missions[i] = claimed;
        _totalXp += claimed.xpReward;
        newlyCompletedMissions.add(claimed);
      } else {
        _missions[i] = updated;
      }
    }

    final newlyUnlocked = <String>[
      for (final n in skillTree)
        if (!previouslyUnlocked.contains(n.id) &&
            statusForNode(n.id) != SkillNodeStatus.locked)
          n.id,
    ];

    final newLevel = level;
    final snapshot = toJson();
    storage?.saveSnapshot(snapshot).catchError((_) {});
    notifyListeners();

    return PracticeOutcome(
      lessonId: node.id,
      xp: xp,
      passed: passed,
      requiredAccuracy: node.minAccuracyToPass,
      isBoss: node.isBoss,
      leveledUp: newLevel > previousLevel,
      newLevel: newLevel,
      newlyUnlockedNodeIds: newlyUnlocked,
      newlyCompletedMissions: newlyCompletedMissions,
      streakDays: _currentStreakDays,
      emittedEvents: emitted,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalXp': _totalXp,
      'currentStreakDays': _currentStreakDays,
      'longestStreakDays': _longestStreakDays,
      'lastPracticeDate': _lastPracticeDate == null
          ? null
          : _formatDateKey(_lastPracticeDate!),
      'practicedDateKeys': _practicedDateKeys.toList(growable: false),
      'completions': [
        for (final r in _completions.values)
          {
            'lessonId': r.lessonId,
            'bestAccuracy': r.bestAccuracy,
            'attempts': r.attempts,
            'passed': r.passed,
            'lastPlayedAt': r.lastPlayedAt.toIso8601String(),
          },
      ],
      'missions': [
        for (final m in _missions)
          {
            'id': m.id,
            'progress': m.progress,
            'claimed': m.claimed,
          },
      ],
    };
  }

  void restoreFromJson(Map<String, dynamic> json) {
    final xp = json['totalXp'];
    if (xp is num) _totalXp = xp.toInt().clamp(0, 1 << 30);

    final streak = json['currentStreakDays'];
    if (streak is num) _currentStreakDays = streak.toInt().clamp(0, 1 << 20);

    final longest = json['longestStreakDays'];
    if (longest is num) _longestStreakDays = longest.toInt().clamp(0, 1 << 20);

    final lastDateRaw = json['lastPracticeDate'];
    if (lastDateRaw is String) {
      final parsed = DateTime.tryParse(lastDateRaw);
      if (parsed != null) {
        _lastPracticeDate = DateTime(parsed.year, parsed.month, parsed.day);
      }
    }

    final dateKeys = json['practicedDateKeys'];
    if (dateKeys is List) {
      _practicedDateKeys
        ..clear()
        ..addAll(dateKeys.whereType<String>());
    }

    final completionsRaw = json['completions'];
    if (completionsRaw is List) {
      _completions.clear();
      for (final item in completionsRaw) {
        if (item is! Map) continue;
        final lessonId = item['lessonId'];
        if (lessonId is! String || lessonId.isEmpty) continue;
        final bestAcc = (item['bestAccuracy'] is num)
            ? (item['bestAccuracy'] as num).toDouble()
            : 0.0;
        final attempts = (item['attempts'] is num)
            ? (item['attempts'] as num).toInt()
            : 0;
        final passed = item['passed'] == true;
        final playedRaw = item['lastPlayedAt'];
        final playedAt = (playedRaw is String
                ? DateTime.tryParse(playedRaw)
                : null) ??
            DateTime.now();
        _completions[lessonId] = LessonCompletionRecord(
          lessonId: lessonId,
          bestAccuracy: bestAcc,
          attempts: attempts,
          passed: passed,
          lastPlayedAt: playedAt,
        );
      }
    }

    final missionsRaw = json['missions'];
    if (missionsRaw is List) {
      final byId = <String, Map>{
        for (final item in missionsRaw)
          if (item is Map && item['id'] is String)
            item['id'] as String: item,
      };
      for (var i = 0; i < _missions.length; i++) {
        final saved = byId[_missions[i].id];
        if (saved == null) continue;
        final progress = (saved['progress'] is num)
            ? (saved['progress'] as num).toInt().clamp(0, _missions[i].target)
            : _missions[i].progress;
        final claimed = saved['claimed'] == true;
        _missions[i] = _missions[i].copyWith(
          progress: progress,
          claimed: claimed,
        );
      }
    }

    notifyListeners();
  }

  Future<void> loadSavedProgress() async {
    final s = storage;
    if (s == null) return;
    try {
      final data = await s.loadSnapshot();
      if (data != null) {
        restoreFromJson(data);
      }
    } catch (_) {
      // Safe fallback to fresh in-memory state if storage read fails.
    }
  }
}
