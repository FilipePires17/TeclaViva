import 'package:flutter_test/flutter_test.dart';
import 'package:tecla_viva/features/gamification/curriculum/initial_curriculum.dart';
import 'package:tecla_viva/features/gamification/engine/gamification_controller.dart';
import 'package:tecla_viva/features/gamification/models/gamification_models.dart';
import 'package:tecla_viva/features/gamification/storage/gamification_storage.dart';
import 'package:tecla_viva/features/practice/models/exercise_models.dart';

PracticeSummary _summary(
  String id, {
  double accuracy = 100,
  int perfect = 4,
  int good = 0,
  int miss = 0,
  bool waitMode = false,
  double speedFactor = 1.0,
}) {
  return PracticeSummary(
    exerciseId: id,
    totalNotes: perfect + good + miss,
    perfectCount: perfect,
    goodCount: good,
    missCount: miss,
    bestStreak: perfect,
    accuracyPercent: accuracy,
    waitMode: waitMode,
    speedFactor: speedFactor,
  );
}

void main() {
  group('Currículo DAG inicial', () {
    test('is acyclic and contains 3 tracks and 3 boss challenges', () {
      expect(validateDagAcyclic(kInitialSkillTree), isTrue);
      expect(kInitialSkillTree.length, 9);
      expect(
        kInitialSkillTree.where((n) => n.isBoss).length,
        3,
      );
      expect(
        kInitialSkillTree.map((n) => n.track).toSet(),
        {TrackId.postureAndNotes, TrackId.rightHand, TrackId.leftHand},
      );
    });
  });

  group('GamificationController', () {
    test('unlocks DAG nodes and gates tracks 2 & 3 behind Boss >= 80%', () {
      final emitted = <String>[];
      final ctrl = GamificationController(
        onEmitEvent: (type, _, _) => emitted.add(type),
      );

      expect(ctrl.statusForNode('t1-do-central'), SkillNodeStatus.available);
      expect(ctrl.statusForNode('t1-do-re-mi'), SkillNodeStatus.locked);
      expect(ctrl.statusForNode('t2-cinco-dedos'), SkillNodeStatus.locked);
      expect(ctrl.statusForNode('t3-baixos-do-sol'), SkillNodeStatus.locked);

      final day1 = DateTime(2026, 12, 20, 10);
      final o1 = ctrl.recordLessonCompletion(
        _summary('t1-do-central'),
        now: day1,
      );
      expect(o1.passed, isTrue);
      expect(o1.newlyUnlockedNodeIds, ['t1-do-re-mi']);
      expect(emitted, containsAll(['licao_concluida', 'exercicio_perfeito']));

      ctrl.recordLessonCompletion(
        _summary('t1-do-re-mi', accuracy: 90, perfect: 4, good: 1),
        now: day1,
      );
      expect(ctrl.statusForNode('t1-boss-brilha'), SkillNodeStatus.available);

      // Fail boss at 75% (< 80%) -> Tracks 2 & 3 remain locked.
      final bossFail = ctrl.recordLessonCompletion(
        _summary('t1-boss-brilha', accuracy: 75, perfect: 6, miss: 2),
        now: day1,
      );
      expect(bossFail.passed, isFalse);
      expect(ctrl.statusForNode('t2-cinco-dedos'), SkillNodeStatus.locked);
      expect(ctrl.statusForNode('t3-baixos-do-sol'), SkillNodeStatus.locked);

      // Pass boss on day 2 at 85% -> unlocks both Track 2 and Track 3!
      final day2 = DateTime(2026, 12, 21, 10);
      final bossPass = ctrl.recordLessonCompletion(
        _summary('t1-boss-brilha', accuracy: 85, perfect: 10, good: 2),
        now: day2,
      );
      expect(bossPass.passed, isTrue);
      expect(bossPass.streakDays, 2);
      expect(
        bossPass.newlyUnlockedNodeIds,
        containsAll(['t2-cinco-dedos', 't3-baixos-do-sol']),
      );
      expect(emitted, contains('chefao_derrotado'));
      expect(ctrl.level, greaterThanOrEqualTo(2));
    });

    test('computes higher XP without Wait Mode and at full speed', () {
      final node = findSkillNodeById('t1-do-central')!;
      final full = GamificationController.calculateXp(
        summary: _summary('t1-do-central', waitMode: false, speedFactor: 1.0),
        node: node,
        streakDays: 1,
        passed: true,
      );
      final assisted = GamificationController.calculateXp(
        summary: _summary('t1-do-central', waitMode: true, speedFactor: 0.5),
        node: node,
        streakDays: 1,
        passed: true,
      );
      expect(full.totalXp, greaterThan(assisted.totalXp));
      expect(full.perfectBonus, 20);
      expect(assisted.waitModeMultiplier, 0.75);
    });

    test('resets streak after a gap of more than 1 day', () {
      final ctrl = GamificationController();
      ctrl.recordLessonCompletion(
        _summary('t1-do-central'),
        now: DateTime(2026, 12, 10),
      );
      ctrl.recordLessonCompletion(
        _summary('t1-do-central'),
        now: DateTime(2026, 12, 11),
      );
      expect(ctrl.currentStreakDays, 2);

      ctrl.recordLessonCompletion(
        _summary('t1-do-central'),
        now: DateTime(2026, 12, 14),
      );
      expect(ctrl.currentStreakDays, 1);
      expect(ctrl.longestStreakDays, 2);
    });

    test('persists and restores complete skill tree state via storage',
        () async {
      final storage = InMemoryGamificationStorage();
      final ctrl1 = GamificationController(storage: storage);

      final day1 = DateTime(2026, 12, 20, 18);
      final day2 = DateTime(2026, 12, 21, 18);
      ctrl1.recordLessonCompletion(_summary('t1-do-central'), now: day1);
      ctrl1.recordLessonCompletion(
        _summary('t1-do-re-mi', accuracy: 95, perfect: 5),
        now: day1,
      );
      ctrl1.recordLessonCompletion(
        _summary('t1-boss-brilha', accuracy: 88, perfect: 10, good: 2),
        now: day2,
      );
      // Wait for async save microtasks.
      await Future<void>.delayed(Duration.zero);

      final ctrl2 = GamificationController(storage: storage);
      expect(ctrl2.totalXp, 0);
      await ctrl2.loadSavedProgress();

      expect(ctrl2.totalXp, ctrl1.totalXp);
      expect(ctrl2.level, ctrl1.level);
      expect(ctrl2.currentStreakDays, ctrl1.currentStreakDays);
      expect(ctrl2.longestStreakDays, ctrl1.longestStreakDays);
      expect(ctrl2.practicedDateKeys, ctrl1.practicedDateKeys);
      expect(ctrl2.statusForNode('t1-boss-brilha'), SkillNodeStatus.completed);
      expect(ctrl2.statusForNode('t2-cinco-dedos'), SkillNodeStatus.available);
      expect(
        ctrl2.statusForNode('t3-baixos-do-sol'),
        SkillNodeStatus.available,
      );
      expect(
        ctrl2.missions.where((m) => m.claimed).map((m) => m.id).toSet(),
        ctrl1.missions.where((m) => m.claimed).map((m) => m.id).toSet(),
      );
    });

    test('restoreFromJson ignores empty/partial payload safely', () {
      final ctrl = GamificationController();
      ctrl.restoreFromJson(const {});
      expect(ctrl.totalXp, 0);
      expect(ctrl.level, 1);
      expect(ctrl.statusForNode('t1-do-central'), SkillNodeStatus.available);
    });
  });
}
