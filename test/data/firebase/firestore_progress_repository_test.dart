import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learn_ateso/data/firebase/firestore_content_repository.dart';
import 'package:learn_ateso/data/firebase/firestore_progress_repository.dart';
import 'package:learn_ateso/data/firebase/firestore_paths.dart';
import 'package:learn_ateso/data/repositories/progress_repository.dart';
import 'package:learn_ateso/features/quests/quest_templates.dart';
import 'package:learn_ateso/models/weekly_quest.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late FirestoreContentRepository contentRepo;
  late FirestoreProgressRepository progressRepo;
  const userId = 'user-1';

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    contentRepo = FirestoreContentRepository(firestore: firestore);
    progressRepo = FirestoreProgressRepository(contentRepo, firestore: firestore);

    await firestore.collection(FirestorePaths.levels).doc('level_1').set({
      'name': 'Level 1',
      'order': 1,
      'puzzle': {'totalPieces': 2},
    });
    await firestore.collection(FirestorePaths.levels).doc('level_2').set({
      'name': 'Level 2',
      'order': 2,
      'puzzle': {'totalPieces': 2},
    });
    await firestore
        .collection(FirestorePaths.lessonsForLevel('level_1'))
        .doc('lesson_1_1')
        .set({'title': 'Lesson 1', 'order': 1});
    await firestore
        .collection(FirestorePaths.lessonsForLevel('level_1'))
        .doc('lesson_1_2')
        .set({'title': 'Lesson 2', 'order': 2});
  });

  group('FirestoreProgressRepository', () {
    test('level_1 defaults unlocked, level_2 does not', () async {
      final level1 = await progressRepo.watchLevelProgress(userId, 'level_1').first;
      final level2 = await progressRepo.watchLevelProgress(userId, 'level_2').first;

      expect(level1.unlocked, isTrue);
      expect(level2.unlocked, isFalse);
    });

    test('a passing attempt reveals a puzzle piece and awards points', () async {
      final result = await progressRepo.recordLessonCompletion(
        userId: userId,
        userName: 'Ann',
        lessonId: 'lesson_1_1',
        levelId: 'level_1',
        correctCount: 2,
        totalCount: 2,
        transactionId: 't1',
      );

      expect(result.passed, isTrue);
      expect(result.levelProgress.completedLessonIds, contains('lesson_1_1'));
      expect(result.levelProgress.revealedPuzzlePositions, isNotEmpty);

      final progress = await progressRepo.watchProgress(userId).first;
      expect(progress.points, greaterThan(0));
    });

    test('a failing attempt (<80%) does not complete the lesson or award points', () async {
      final result = await progressRepo.recordLessonCompletion(
        userId: userId,
        userName: 'Ann',
        lessonId: 'lesson_1_1',
        levelId: 'level_1',
        correctCount: 1,
        totalCount: 2,
        transactionId: 't1',
      );

      expect(result.passed, isFalse);
      expect(result.pointsAwarded, 0);
      expect(result.levelProgress.completedLessonIds, isNot(contains('lesson_1_1')));

      final progress = await progressRepo.watchProgress(userId).first;
      expect(progress.points, 0);
    });

    test('calling recordLessonCompletion again with the same transactionId is a no-op retry', () async {
      final first = await progressRepo.recordLessonCompletion(
        userId: userId,
        userName: 'Ann',
        lessonId: 'lesson_1_1',
        levelId: 'level_1',
        correctCount: 2,
        totalCount: 2,
        transactionId: 'retry-me',
      );
      final retried = await progressRepo.recordLessonCompletion(
        userId: userId,
        userName: 'Ann',
        lessonId: 'lesson_1_1',
        levelId: 'level_1',
        correctCount: 2,
        totalCount: 2,
        transactionId: 'retry-me',
      );

      expect(retried.pointsAwarded, first.pointsAwarded);
      final progress = await progressRepo.watchProgress(userId).first;
      expect(progress.points, lessonPassPoints);
    });

    test('completing every lesson in a level auto-unlocks the next level', () async {
      await progressRepo.recordLessonCompletion(
        userId: userId,
        userName: 'Ann',
        lessonId: 'lesson_1_1',
        levelId: 'level_1',
        correctCount: 2,
        totalCount: 2,
        transactionId: 't1',
      );
      await progressRepo.recordLessonCompletion(
        userId: userId,
        userName: 'Ann',
        lessonId: 'lesson_1_2',
        levelId: 'level_1',
        correctCount: 2,
        totalCount: 2,
        transactionId: 't2',
      );

      final level2 = await progressRepo.watchLevelProgress(userId, 'level_2').first;
      expect(level2.unlocked, isTrue);
    });

    test('recordLessonCompletion writes a leaderboard entry queryable by points', () async {
      await progressRepo.recordLessonCompletion(
        userId: 'user-1',
        userName: 'Ann',
        lessonId: 'lesson_1_1',
        levelId: 'level_1',
        correctCount: 1,
        totalCount: 1,
        transactionId: 'u1-t1',
      );
      await progressRepo.recordLessonCompletion(
        userId: 'user-2',
        userName: 'Ben',
        lessonId: 'lesson_1_1',
        levelId: 'level_1',
        correctCount: 1,
        totalCount: 1,
        transactionId: 'u2-t1',
      );
      await progressRepo.recordLessonCompletion(
        userId: 'user-2',
        userName: 'Ben',
        lessonId: 'lesson_1_2',
        levelId: 'level_1',
        correctCount: 1,
        totalCount: 1,
        transactionId: 'u2-t2',
      );

      final leaderboard = await progressRepo.watchLeaderboard().first;

      expect(leaderboard.first.name, 'Ben');
      expect(leaderboard.first.points, greaterThan(leaderboard.last.points));
    });

    test('watchQuests generates 3 active quests for a brand-new user', () async {
      final quests = await progressRepo.watchQuests(userId).first;

      expect(quests.length, 3);
      expect(quests.every((q) => !q.completed && q.progressValue == 0), isTrue);
    });

    test('completing lessons increments the lessonsCompleted quest and awards a bonus on completion', () async {
      final quests = await progressRepo.watchQuests(userId).first;
      final lessonsQuest = quests.firstWhere((q) => q.type == QuestType.lessonsCompleted);

      for (var i = 0; i < lessonsQuest.targetValue; i++) {
        await progressRepo.recordLessonCompletion(
          userId: userId,
          userName: 'Ann',
          lessonId: 'quest_test_lesson_$i',
          levelId: 'level_1',
          correctCount: 1,
          totalCount: 1,
          transactionId: 'quest-$i',
        );
      }

      final updatedQuests = await progressRepo.watchQuests(userId).first;
      final updatedLessonsQuest = updatedQuests.firstWhere((q) => q.id == lessonsQuest.id);
      expect(updatedLessonsQuest.completed, isTrue);
      expect(updatedLessonsQuest.progressValue, lessonsQuest.targetValue);

      final progress = await progressRepo.watchProgress(userId).first;
      final lessonPointsOnly = lessonsQuest.targetValue * lessonPassPoints;
      expect(progress.points, greaterThanOrEqualTo(lessonPointsOnly + questCompletionBonus));
    });

    test('passing the aptitude test unlocks the level directly', () async {
      final result = await progressRepo.recordAptitudeTestResult(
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
      final result = await progressRepo.recordAptitudeTestResult(
        userId: userId,
        levelId: 'level_2',
        correctCount: 3,
        totalCount: 10,
        transactionId: 't1',
      );

      expect(result.unlocked, isFalse);
    });

    test('recordAptitudeTestResult is idempotent for a repeated transactionId', () async {
      final first = await progressRepo.recordAptitudeTestResult(
        userId: userId,
        levelId: 'level_2',
        correctCount: 8,
        totalCount: 10,
        transactionId: 't1',
      );
      final second = await progressRepo.recordAptitudeTestResult(
        userId: userId,
        levelId: 'level_2',
        correctCount: 0,
        totalCount: 10,
        transactionId: 't1',
      );

      expect(second.unlocked, first.unlocked);
      expect(second.lastAttempt!.correctCount, 8);
    });

    test('recordUnitReviewResult passes/fails against passingScoreRatio and is idempotent',
        () async {
      final result = await progressRepo.recordUnitReviewResult(
        userId: userId,
        unitId: 'unit_1',
        correctCount: 9,
        totalCount: 10,
        transactionId: 'u1',
      );
      expect(result.reviewPassed, isTrue);
      expect(result.bestScorePercent, 90);

      final retried = await progressRepo.recordUnitReviewResult(
        userId: userId,
        unitId: 'unit_1',
        correctCount: 0,
        totalCount: 10,
        transactionId: 'u1',
      );
      expect(retried.bestScorePercent, 90);
    });

    test('a later lower-scoring unit review retake never revokes an earlier pass', () async {
      await progressRepo.recordUnitReviewResult(
        userId: userId,
        unitId: 'unit_1',
        correctCount: 9,
        totalCount: 10,
        transactionId: 'u1',
      );
      final retake = await progressRepo.recordUnitReviewResult(
        userId: userId,
        unitId: 'unit_1',
        correctCount: 2,
        totalCount: 10,
        transactionId: 'u2',
      );

      expect(retake.reviewPassed, isTrue);
      expect(retake.bestScorePercent, 90);
    });
  });
}
