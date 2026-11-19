import 'package:cloud_firestore/cloud_firestore.dart';

import '../../features/quests/quest_templates.dart';
import '../../models/last_attempt.dart';
import '../../models/leaderboard_entry.dart';
import '../../models/lesson_completion_result.dart';
import '../../models/level_progress.dart';
import '../../models/unit_progress.dart';
import '../../models/user_progress.dart';
import '../../models/weekly_quest.dart';
import '../repositories/content_repository.dart';
import '../repositories/progress_repository.dart';
import 'firestore_paths.dart';

class FirestoreProgressRepository implements ProgressRepository {
  FirestoreProgressRepository(this._contentRepository, {FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final ContentRepository _contentRepository;
  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _progressDoc(String userId) =>
      _firestore.doc(FirestorePaths.progressSummary(userId));

  DocumentReference<Map<String, dynamic>> _levelProgressDoc(String userId, String levelId) =>
      _firestore.collection(FirestorePaths.levelProgress(userId)).doc(levelId);

  DocumentReference<Map<String, dynamic>> _unitProgressDoc(String userId, String unitId) =>
      _firestore.collection(FirestorePaths.unitProgress(userId)).doc(unitId);

  CollectionReference<Map<String, dynamic>> _questsCollection(String userId) =>
      _firestore.collection(FirestorePaths.quests(userId));

  DocumentReference<Map<String, dynamic>> _transactionDoc(String userId, String transactionId) =>
      _firestore.collection(FirestorePaths.rewardTransactions(userId)).doc(transactionId);

  @override
  Stream<UserProgress> watchProgress(String userId) {
    return _progressDoc(userId).snapshots().map((snapshot) {
      final data = snapshot.data();
      if (data == null) return UserProgress.empty();
      return UserProgress.fromMap(data);
    });
  }

  @override
  Stream<List<LeaderboardEntry>> watchLeaderboard({int limit = 20}) {
    return _firestore
        .collection(FirestorePaths.leaderboard)
        .orderBy('points', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => LeaderboardEntry.fromMap(doc.id, doc.data()))
            .toList());
  }

  Future<List<WeeklyQuest>> _getOrRegenerateQuests(String userId) async {
    final weekStart = weekStartFor(DateTime.now());
    final snapshot = await _questsCollection(userId).get();
    final existing = snapshot.docs.map((doc) => WeeklyQuest.fromMap(doc.id, doc.data())).toList();
    if (existing.isNotEmpty && existing.first.weekStart == weekStart) {
      return existing;
    }
    final fresh = generateWeeklyQuests(weekStart);
    final batch = _firestore.batch();
    for (final quest in fresh) {
      batch.set(_questsCollection(userId).doc(quest.id), quest.toMap());
    }
    await batch.commit();
    return fresh;
  }

  @override
  Stream<List<WeeklyQuest>> watchQuests(String userId) {
    return _questsCollection(userId).snapshots().asyncMap((snapshot) async {
      final weekStart = weekStartFor(DateTime.now());
      final existing = snapshot.docs.map((doc) => WeeklyQuest.fromMap(doc.id, doc.data())).toList();
      if (existing.isNotEmpty && existing.first.weekStart == weekStart) {
        return existing;
      }
      return _getOrRegenerateQuests(userId);
    });
  }

  @override
  Stream<LevelProgress> watchLevelProgress(String userId, String levelId) {
    return _levelProgressDoc(userId, levelId).snapshots().asyncMap((snapshot) async {
      final data = snapshot.data();
      if (data != null) return LevelProgress.fromMap(levelId, data);
      final levels = await _contentRepository.getLevels();
      final level = levels.firstWhere((l) => l.id == levelId);
      return LevelProgress.empty(levelId, unlocked: level.order == 1);
    });
  }

  @override
  Stream<UnitProgress> watchUnitProgress(String userId, String unitId) {
    return _unitProgressDoc(userId, unitId).snapshots().map((snapshot) {
      final data = snapshot.data();
      if (data == null) return UnitProgress.empty(unitId);
      return UnitProgress.fromMap(unitId, data);
    });
  }

  @override
  Future<LessonCompletionResult> recordLessonCompletion({
    required String userId,
    required String userName,
    required String lessonId,
    required String levelId,
    required int correctCount,
    required int totalCount,
    required String transactionId,
  }) async {
    // Idempotency guard (spec section 10): a retried call with the same
    // transactionId must not re-apply points/streak/quest progress a
    // second time. This is a practical check-then-act guard (read the
    // marker, and only write it after the mutation below succeeds) rather
    // than a single atomic Firestore transaction spanning every document
    // touched here (level progress, next level, user progress, quests,
    // leaderboard) — safe for this app's actual retry pattern (one client
    // retrying its own failed call sequentially), not for concurrent
    // parallel retries of the same transactionId.
    final transactionDoc = _transactionDoc(userId, transactionId);
    final existingTransaction = await transactionDoc.get();
    if (existingTransaction.data() != null) {
      final data = existingTransaction.data()!;
      final levelSnapshot = await _levelProgressDoc(userId, levelId).get();
      final levelProgress = levelSnapshot.data() != null
          ? LevelProgress.fromMap(levelId, levelSnapshot.data()!)
          : LevelProgress.empty(levelId);
      return LessonCompletionResult(
        levelProgress: levelProgress,
        passed: data['passed'] as bool,
        correctCount: data['correctCount'] as int,
        totalCount: data['totalCount'] as int,
        pointsAwarded: data['pointsAwarded'] as int,
      );
    }

    final passed = totalCount == 0 || (correctCount / totalCount) >= passingScoreRatio;
    final scorePercent = totalCount == 0 ? 100 : ((correctCount * 100) / totalCount).round();

    final lessons = await _contentRepository.getLessonsForLevel(levelId);
    final lessonIndex = lessons.indexWhere((l) => l.id == lessonId);

    final levelDoc = _levelProgressDoc(userId, levelId);
    final existingSnapshot = await levelDoc.get();
    final existing = existingSnapshot.data() != null
        ? LevelProgress.fromMap(levelId, existingSnapshot.data()!)
        : LevelProgress.empty(levelId, unlocked: true);

    final updatedBestScores = {...existing.bestScorePercentByLesson};
    final existingBest = updatedBestScores[lessonId] ?? 0;
    if (scorePercent > existingBest) updatedBestScores[lessonId] = scorePercent;

    final alreadyPassed = existing.completedLessonIds.contains(lessonId);
    final updatedCompleted =
        passed ? {...existing.completedLessonIds, lessonId} : existing.completedLessonIds;
    final updatedPieces = passed
        ? {...existing.revealedPuzzlePositions, if (lessonIndex >= 0) lessonIndex}
        : existing.revealedPuzzlePositions;
    final updated = existing.copyWith(
      unlocked: true,
      completedLessonIds: updatedCompleted,
      revealedPuzzlePositions: updatedPieces,
      bestScorePercentByLesson: updatedBestScores,
    );
    await levelDoc.set(updated.toMap());

    if (passed && updatedCompleted.length >= lessons.length) {
      final levels = await _contentRepository.getLevels();
      final currentIndex = levels.indexWhere((l) => l.id == levelId);
      if (currentIndex >= 0 && currentIndex + 1 < levels.length) {
        final nextLevel = levels[currentIndex + 1];
        final nextDoc = _levelProgressDoc(userId, nextLevel.id);
        final nextSnapshot = await nextDoc.get();
        final nextUnlocked = nextSnapshot.data()?['unlocked'] as bool? ?? false;
        if (!nextUnlocked) {
          final nextExisting = nextSnapshot.data() != null
              ? LevelProgress.fromMap(nextLevel.id, nextSnapshot.data()!)
              : LevelProgress.empty(nextLevel.id);
          await nextDoc.set(nextExisting.copyWith(unlocked: true).toMap());
        }
      }
    }

    final progressDoc = _progressDoc(userId);
    final progressSnapshot = await progressDoc.get();
    final hadPriorProgress = progressSnapshot.data() != null;
    final current =
        hadPriorProgress ? UserProgress.fromMap(progressSnapshot.data()!) : UserProgress.empty();
    final now = DateTime.now();
    // A user with no prior recorded progress is always a new day — see the
    // matching note in FakeProgressRepository for why this can't just be a
    // diff-from-lastActive check.
    final isNewDay = !hadPriorProgress || now.difference(current.lastActive).inHours >= 20;
    final streak = isNewDay ? current.streakDays + 1 : current.streakDays;
    final lessonPoints = passed ? lessonPassPoints : 0;

    final quests = await _getOrRegenerateQuests(userId);
    var bonusPoints = 0;
    final updatedQuests = quests.map((quest) {
      if (quest.completed) return quest;
      final newProgress = switch (quest.type) {
        QuestType.lessonsCompleted =>
          quest.progressValue + (passed && !alreadyPassed ? 1 : 0),
        QuestType.pointsEarned => quest.progressValue + lessonPoints,
        QuestType.streakMaintained => streak,
      };
      final justCompleted = newProgress >= quest.targetValue;
      if (justCompleted) bonusPoints += questCompletionBonus;
      return quest.copyWith(progressValue: newProgress, completed: justCompleted);
    }).toList();
    final questBatch = _firestore.batch();
    for (final quest in updatedQuests) {
      questBatch.set(_questsCollection(userId).doc(quest.id), quest.toMap());
    }
    await questBatch.commit();

    final newPoints = current.points + lessonPoints + bonusPoints;
    await progressDoc.set(
      current
          .copyWith(
            points: newPoints,
            streakDays: streak,
            lastActive: now,
          )
          .toMap(),
    );
    await _firestore
        .collection(FirestorePaths.leaderboard)
        .doc(userId)
        .set(LeaderboardEntry(userId: userId, name: userName, points: newPoints).toMap());

    await transactionDoc.set({
      'passed': passed,
      'correctCount': correctCount,
      'totalCount': totalCount,
      'pointsAwarded': lessonPoints,
      'lessonId': lessonId,
      'levelId': levelId,
      'appliedAt': FieldValue.serverTimestamp(),
    });

    return LessonCompletionResult(
      levelProgress: updated,
      passed: passed,
      correctCount: correctCount,
      totalCount: totalCount,
      pointsAwarded: lessonPoints,
    );
  }

  @override
  Future<LevelProgress> recordAptitudeTestResult({
    required String userId,
    required String levelId,
    required int correctCount,
    required int totalCount,
    required String transactionId,
  }) async {
    final transactionDoc = _transactionDoc(userId, transactionId);
    final existingTransaction = await transactionDoc.get();
    if (existingTransaction.data() != null) {
      final snapshot = await _levelProgressDoc(userId, levelId).get();
      return snapshot.data() != null
          ? LevelProgress.fromMap(levelId, snapshot.data()!)
          : LevelProgress.empty(levelId);
    }

    final passed = totalCount == 0 || (correctCount / totalCount) >= passingScoreRatio;
    final levelDoc = _levelProgressDoc(userId, levelId);
    final snapshot = await levelDoc.get();
    final existing = snapshot.data() != null
        ? LevelProgress.fromMap(levelId, snapshot.data()!)
        : LevelProgress.empty(levelId);
    final updated = existing.copyWith(
      unlocked: passed,
      lastAttempt: LastAttempt(
        correctCount: correctCount,
        totalCount: totalCount,
        passed: passed,
        submittedAt: DateTime.now(),
      ),
    );
    await levelDoc.set(updated.toMap());
    await transactionDoc.set({
      'passed': passed,
      'correctCount': correctCount,
      'totalCount': totalCount,
      'levelId': levelId,
      'appliedAt': FieldValue.serverTimestamp(),
    });
    return updated;
  }

  @override
  Future<UnitProgress> recordUnitReviewResult({
    required String userId,
    required String unitId,
    required int correctCount,
    required int totalCount,
    required String transactionId,
  }) async {
    final transactionDoc = _transactionDoc(userId, transactionId);
    final existingTransaction = await transactionDoc.get();
    if (existingTransaction.data() != null) {
      final snapshot = await _unitProgressDoc(userId, unitId).get();
      return snapshot.data() != null
          ? UnitProgress.fromMap(unitId, snapshot.data()!)
          : UnitProgress.empty(unitId);
    }

    final passed = totalCount == 0 || (correctCount / totalCount) >= passingScoreRatio;
    final scorePercent = totalCount == 0 ? 100 : ((correctCount * 100) / totalCount).round();
    final unitDoc = _unitProgressDoc(userId, unitId);
    final snapshot = await unitDoc.get();
    final existing = snapshot.data() != null
        ? UnitProgress.fromMap(unitId, snapshot.data()!)
        : UnitProgress.empty(unitId);
    final updated = existing.copyWith(
      reviewPassed: existing.reviewPassed || passed,
      bestScorePercent: scorePercent > existing.bestScorePercent ? scorePercent : existing.bestScorePercent,
      lastAttempt: LastAttempt(
        correctCount: correctCount,
        totalCount: totalCount,
        passed: passed,
        submittedAt: DateTime.now(),
      ),
    );
    await unitDoc.set(updated.toMap());
    await transactionDoc.set({
      'passed': passed,
      'correctCount': correctCount,
      'totalCount': totalCount,
      'unitId': unitId,
      'appliedAt': FieldValue.serverTimestamp(),
    });
    return updated;
  }

  @override
  Future<void> recordMiniGameScore({
    required String userId,
    required String userName,
    required int pointsEarned,
    required String transactionId,
  }) async {
    final transactionDoc = _transactionDoc(userId, transactionId);
    if ((await transactionDoc.get()).data() != null) return;

    final quests = await _getOrRegenerateQuests(userId);
    var bonusPoints = 0;
    final updatedQuests = quests.map((quest) {
      if (quest.completed || quest.type != QuestType.pointsEarned) return quest;
      final newProgress = quest.progressValue + pointsEarned;
      final justCompleted = newProgress >= quest.targetValue;
      if (justCompleted) bonusPoints += questCompletionBonus;
      return quest.copyWith(progressValue: newProgress, completed: justCompleted);
    }).toList();
    final questBatch = _firestore.batch();
    for (final quest in updatedQuests) {
      questBatch.set(_questsCollection(userId).doc(quest.id), quest.toMap());
    }
    await questBatch.commit();

    final progressDoc = _progressDoc(userId);
    final progressSnapshot = await progressDoc.get();
    final current = progressSnapshot.data() != null
        ? UserProgress.fromMap(progressSnapshot.data()!)
        : UserProgress.empty();
    final newPoints = current.points + pointsEarned + bonusPoints;
    await progressDoc.set(current.copyWith(points: newPoints).toMap());
    await _firestore
        .collection(FirestorePaths.leaderboard)
        .doc(userId)
        .set(LeaderboardEntry(userId: userId, name: userName, points: newPoints).toMap());

    await transactionDoc.set({
      'pointsEarned': pointsEarned,
      'appliedAt': FieldValue.serverTimestamp(),
    });
  }
}
