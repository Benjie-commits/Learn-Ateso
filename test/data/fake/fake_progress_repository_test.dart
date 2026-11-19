import 'package:flutter_test/flutter_test.dart';
import 'package:learn_ateso/data/fake/seed_data.dart';
import 'package:learn_ateso/data/fake/fake_progress_repository.dart';
import 'package:learn_ateso/data/repositories/progress_repository.dart';
import 'package:learn_ateso/features/quests/quest_templates.dart';
import 'package:learn_ateso/models/weekly_quest.dart';

void main() {
  group('FakeProgressRepository', () {
    const userId = 'user-1';

    test('level_1 is unlocked by default, level_2 is not', () async {
      final repo = FakeProgressRepository();
      final level1 = await repo.watchLevelProgress(userId, 'level_1').first;
      final level2 = await repo.watchLevelProgress(userId, 'level_2').first;

      expect(level1.unlocked, isTrue);
      expect(level2.unlocked, isFalse);
    });

    test('a passing attempt reveals a puzzle piece and awards points', () async {
      final repo = FakeProgressRepository();

      final result = await repo.recordLessonCompletion(
        userId: userId,
        userName: 'Ann',
        lessonId: 'lesson_1_1',
        levelId: 'level_1',
        correctCount: 2,
        totalCount: 2,
        transactionId: 't1',
      );

      expect(result.passed, isTrue);
      expect(result.scorePercent, 100);
      expect(result.pointsAwarded, lessonPassPoints);
      expect(result.levelProgress.completedLessonIds, contains('lesson_1_1'));
      expect(result.levelProgress.revealedPuzzlePositions, isNotEmpty);

      final progress = await repo.watchProgress(userId).first;
      expect(progress.points, greaterThan(0));
    });

    test('a failing attempt (<80%) does not complete the lesson or award points', () async {
      final repo = FakeProgressRepository();

      final result = await repo.recordLessonCompletion(
        userId: userId,
        userName: 'Ann',
        lessonId: 'lesson_1_1',
        levelId: 'level_1',
        correctCount: 1,
        totalCount: 2,
        transactionId: 't1',
      );

      expect(result.passed, isFalse);
      expect(result.scorePercent, 50);
      expect(result.pointsAwarded, 0);
      expect(result.levelProgress.completedLessonIds, isNot(contains('lesson_1_1')));
      expect(result.levelProgress.revealedPuzzlePositions, isEmpty);

      final progress = await repo.watchProgress(userId).first;
      expect(progress.points, 0);
    });

    test('a failing attempt still advances the streak (attempting qualifies the day)', () async {
      final repo = FakeProgressRepository();

      await repo.recordLessonCompletion(
        userId: userId,
        userName: 'Ann',
        lessonId: 'lesson_1_1',
        levelId: 'level_1',
        correctCount: 0,
        totalCount: 2,
        transactionId: 't1',
      );

      final progress = await repo.watchProgress(userId).first;
      expect(progress.streakDays, 1);
    });

    test('a later lower-scoring replay never revokes an earlier pass', () async {
      final repo = FakeProgressRepository();

      await repo.recordLessonCompletion(
        userId: userId,
        userName: 'Ann',
        lessonId: 'lesson_1_1',
        levelId: 'level_1',
        correctCount: 2,
        totalCount: 2,
        transactionId: 't1',
      );
      final replay = await repo.recordLessonCompletion(
        userId: userId,
        userName: 'Ann',
        lessonId: 'lesson_1_1',
        levelId: 'level_1',
        correctCount: 0,
        totalCount: 2,
        transactionId: 't2',
      );

      expect(replay.passed, isFalse);
      expect(replay.levelProgress.completedLessonIds, contains('lesson_1_1'));
      // A passing replay still earns the fixed reward even though it's not
      // the first pass (spec: "every genuine passing attempt earns a fixed
      // reward, including passing replays").
      final secondPass = await repo.recordLessonCompletion(
        userId: userId,
        userName: 'Ann',
        lessonId: 'lesson_1_1',
        levelId: 'level_1',
        correctCount: 2,
        totalCount: 2,
        transactionId: 't3',
      );
      expect(secondPass.pointsAwarded, lessonPassPoints);
    });

    test('best score per lesson is kept even when a later attempt scores lower', () async {
      final repo = FakeProgressRepository();

      await repo.recordLessonCompletion(
        userId: userId,
        userName: 'Ann',
        lessonId: 'lesson_1_1',
        levelId: 'level_1',
        correctCount: 2,
        totalCount: 2,
        transactionId: 't1',
      );
      final result = await repo.recordLessonCompletion(
        userId: userId,
        userName: 'Ann',
        lessonId: 'lesson_1_1',
        levelId: 'level_1',
        correctCount: 0,
        totalCount: 2,
        transactionId: 't2',
      );

      expect(result.levelProgress.bestScorePercentByLesson['lesson_1_1'], 100);
    });

    test('calling recordLessonCompletion again with the same transactionId is a no-op retry', () async {
      final repo = FakeProgressRepository();

      final first = await repo.recordLessonCompletion(
        userId: userId,
        userName: 'Ann',
        lessonId: 'lesson_1_1',
        levelId: 'level_1',
        correctCount: 2,
        totalCount: 2,
        transactionId: 'retry-me',
      );
      final progressAfterFirst = await repo.watchProgress(userId).first;

      // Same transactionId, as if the client retried a call it thought had
      // failed. This must not award points (or anything else) a second time.
      final retried = await repo.recordLessonCompletion(
        userId: userId,
        userName: 'Ann',
        lessonId: 'lesson_1_1',
        levelId: 'level_1',
        correctCount: 2,
        totalCount: 2,
        transactionId: 'retry-me',
      );
      final progressAfterRetry = await repo.watchProgress(userId).first;

      expect(retried.pointsAwarded, first.pointsAwarded);
      expect(progressAfterRetry.points, progressAfterFirst.points);
    });

    test('completing every lesson in a level auto-unlocks the next level', () async {
      final repo = FakeProgressRepository();

      for (final lesson in SeedData.lessonsByLevel['level_1']!) {
        await repo.recordLessonCompletion(
          userId: userId,
          userName: 'Ann',
          lessonId: lesson.id,
          levelId: 'level_1',
          correctCount: 2,
          totalCount: 2,
          transactionId: 'unlock-${lesson.id}',
        );
      }

      final level2 = await repo.watchLevelProgress(userId, 'level_2').first;
      expect(level2.unlocked, isTrue);
    });

    test('recording completions for two users ranks the leaderboard by points descending', () async {
      final repo = FakeProgressRepository();

      await repo.recordLessonCompletion(
        userId: 'user-1',
        userName: 'Ann',
        lessonId: 'lesson_1_1',
        levelId: 'level_1',
        correctCount: 1,
        totalCount: 1,
        transactionId: 'u1-t1',
      );
      await repo.recordLessonCompletion(
        userId: 'user-2',
        userName: 'Ben',
        lessonId: 'lesson_1_1',
        levelId: 'level_1',
        correctCount: 1,
        totalCount: 1,
        transactionId: 'u2-t1',
      );
      await repo.recordLessonCompletion(
        userId: 'user-2',
        userName: 'Ben',
        lessonId: 'lesson_1_2',
        levelId: 'level_1',
        correctCount: 1,
        totalCount: 1,
        transactionId: 'u2-t2',
      );

      final leaderboard = await repo.watchLeaderboard().first;

      expect(leaderboard.first.name, 'Ben');
      expect(leaderboard.first.points, greaterThan(leaderboard.last.points));
    });

    test('a user who has only had progress initialized does not appear on the leaderboard', () async {
      final repo = FakeProgressRepository();

      // watchProgress/watchLevelProgress lazily create a zero-point
      // UserProgress for any signed-in user; the leaderboard must not
      // surface that until they actually complete a lesson.
      await repo.watchProgress(userId).first;
      await repo.watchLevelProgress(userId, 'level_1').first;

      final leaderboard = await repo.watchLeaderboard().first;

      expect(leaderboard, isEmpty);
    });

    test('watchQuests generates 3 active quests for a brand-new user', () async {
      final repo = FakeProgressRepository();
      final quests = await repo.watchQuests(userId).first;

      expect(quests.length, 3);
      expect(quests.every((q) => !q.completed && q.progressValue == 0), isTrue);
    });

    test('completing lessons increments the lessonsCompleted quest and awards a bonus on completion', () async {
      final repo = FakeProgressRepository();
      final quests = await repo.watchQuests(userId).first;
      final lessonsQuest = quests.firstWhere((q) => q.type == QuestType.lessonsCompleted);

      const lessonIds = ['lesson_1_1', 'lesson_1_2', 'lesson_2_1', 'lesson_2_2', 'lesson_3_1'];
      const levelIds = ['level_1', 'level_1', 'level_2', 'level_2', 'level_3'];

      for (var i = 0; i < lessonsQuest.targetValue; i++) {
        await repo.recordLessonCompletion(
          userId: userId,
          userName: 'Ann',
          lessonId: lessonIds[i],
          levelId: levelIds[i],
          correctCount: 1,
          totalCount: 1,
          transactionId: 'quest-$i',
        );
      }

      final updatedQuests = await repo.watchQuests(userId).first;
      final updatedLessonsQuest = updatedQuests.firstWhere((q) => q.id == lessonsQuest.id);
      expect(updatedLessonsQuest.completed, isTrue);
      expect(updatedLessonsQuest.progressValue, lessonsQuest.targetValue);

      final progress = await repo.watchProgress(userId).first;
      final lessonPointsOnly = lessonsQuest.targetValue * lessonPassPoints;
      expect(progress.points, greaterThanOrEqualTo(lessonPointsOnly + questCompletionBonus));
    });

    test('a failed attempt does not progress the lessonsCompleted quest', () async {
      final repo = FakeProgressRepository();
      final quests = await repo.watchQuests(userId).first;
      final lessonsQuest = quests.firstWhere((q) => q.type == QuestType.lessonsCompleted);

      await repo.recordLessonCompletion(
        userId: userId,
        userName: 'Ann',
        lessonId: 'lesson_1_1',
        levelId: 'level_1',
        correctCount: 0,
        totalCount: 1,
        transactionId: 't1',
      );

      final updatedQuests = await repo.watchQuests(userId).first;
      final updatedLessonsQuest = updatedQuests.firstWhere((q) => q.id == lessonsQuest.id);
      expect(updatedLessonsQuest.progressValue, 0);
    });

    test('passing the aptitude test unlocks the level directly', () async {
      final repo = FakeProgressRepository();

      final result = await repo.recordAptitudeTestResult(
        userId: userId,
        levelId: 'level_2',
        correctCount: 8,
        totalCount: 10,
        transactionId: 't1',
      );

      expect(result.unlocked, isTrue);
      expect(result.completedLessonIds, isEmpty);
    });

    test('failing the aptitude test keeps the level locked', () async {
      final repo = FakeProgressRepository();

      final result = await repo.recordAptitudeTestResult(
        userId: userId,
        levelId: 'level_2',
        correctCount: 3,
        totalCount: 10,
        transactionId: 't1',
      );

      expect(result.unlocked, isFalse);
    });

    test('recordAptitudeTestResult is idempotent for a repeated transactionId', () async {
      final repo = FakeProgressRepository();

      final first = await repo.recordAptitudeTestResult(
        userId: userId,
        levelId: 'level_2',
        correctCount: 8,
        totalCount: 10,
        transactionId: 't1',
      );
      final second = await repo.recordAptitudeTestResult(
        userId: userId,
        levelId: 'level_2',
        correctCount: 0,
        totalCount: 10,
        transactionId: 't1',
      );

      expect(second.unlocked, first.unlocked);
      expect(second.lastAttempt!.correctCount, 8);
    });

    test('watchUnitProgress starts unreviewed', () async {
      final repo = FakeProgressRepository();
      final progress = await repo.watchUnitProgress(userId, 'unit_1').first;

      expect(progress.reviewPassed, isFalse);
      expect(progress.bestScorePercent, 0);
    });

    test('recordUnitReviewResult passes/fails against passingScoreRatio and is idempotent',
        () async {
      final repo = FakeProgressRepository();

      final result = await repo.recordUnitReviewResult(
        userId: userId,
        unitId: 'unit_1',
        correctCount: 9,
        totalCount: 10,
        transactionId: 'u1',
      );
      expect(result.reviewPassed, isTrue);
      expect(result.bestScorePercent, 90);

      final retried = await repo.recordUnitReviewResult(
        userId: userId,
        unitId: 'unit_1',
        correctCount: 0,
        totalCount: 10,
        transactionId: 'u1',
      );
      expect(retried.bestScorePercent, 90);
    });

    test('a later lower-scoring unit review retake never revokes an earlier pass', () async {
      final repo = FakeProgressRepository();
      await repo.recordUnitReviewResult(
        userId: userId,
        unitId: 'unit_1',
        correctCount: 9,
        totalCount: 10,
        transactionId: 'u1',
      );

      final retake = await repo.recordUnitReviewResult(
        userId: userId,
        unitId: 'unit_1',
        correctCount: 2,
        totalCount: 10,
        transactionId: 'u2',
      );

      expect(retake.reviewPassed, isTrue);
      expect(retake.bestScorePercent, 90);
    });

    test('recordMiniGameScore adds points and updates the leaderboard without touching streak',
        () async {
      final repo = FakeProgressRepository();
      await repo.watchProgress(userId).first; // lazily initialize

      await repo.recordMiniGameScore(
        userId: userId,
        userName: 'Ann',
        pointsEarned: 16,
        transactionId: 't1',
      );

      final progress = await repo.watchProgress(userId).first;
      expect(progress.points, 16);
      expect(progress.streakDays, 0);

      final leaderboard = await repo.watchLeaderboard().first;
      expect(leaderboard.single.name, 'Ann');
      expect(leaderboard.single.points, 16);
    });

    test('recordMiniGameScore increments a pointsEarned quest and awards the bonus on completion',
        () async {
      final repo = FakeProgressRepository();
      final quests = await repo.watchQuests(userId).first;
      final pointsQuests = quests.where((q) => q.type == QuestType.pointsEarned);
      if (pointsQuests.isEmpty) {
        // Unlike lessonsCompleted, a pointsEarned quest isn't guaranteed to be
        // one of this week's 3 active quests — the pool rotates by real
        // calendar week (see quest_templates.dart) and there's no injectable
        // clock to pin it in a test. Skip rather than flake.
        markTestSkipped('no pointsEarned quest active this week');
        return;
      }
      final pointsQuest = pointsQuests.first;

      await repo.recordMiniGameScore(
        userId: userId,
        userName: 'Ann',
        pointsEarned: pointsQuest.targetValue,
        transactionId: 't1',
      );

      final updatedQuests = await repo.watchQuests(userId).first;
      final updatedPointsQuest = updatedQuests.firstWhere((q) => q.id == pointsQuest.id);
      expect(updatedPointsQuest.completed, isTrue);
      expect(updatedPointsQuest.progressValue, pointsQuest.targetValue);

      // Other quest types must be untouched by a mini-game score.
      final otherQuests = updatedQuests.where((q) => q.type != QuestType.pointsEarned);
      expect(otherQuests.every((q) => q.progressValue == 0 && !q.completed), isTrue);

      final progress = await repo.watchProgress(userId).first;
      expect(progress.points, pointsQuest.targetValue + questCompletionBonus);
    });

    test('calling recordMiniGameScore again with the same transactionId does not double-award', () async {
      final repo = FakeProgressRepository();

      await repo.recordMiniGameScore(
        userId: userId,
        userName: 'Ann',
        pointsEarned: 10,
        transactionId: 'retry-me',
      );
      await repo.recordMiniGameScore(
        userId: userId,
        userName: 'Ann',
        pointsEarned: 10,
        transactionId: 'retry-me',
      );

      final progress = await repo.watchProgress(userId).first;
      expect(progress.points, 10);
    });
  });
}
