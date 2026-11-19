import 'dart:async';

import '../../features/quests/quest_templates.dart';
import '../../models/last_attempt.dart';
import '../../models/leaderboard_entry.dart';
import '../../models/lesson.dart';
import '../../models/lesson_completion_result.dart';
import '../../models/level_progress.dart';
import '../../models/unit_progress.dart';
import '../../models/user_progress.dart';
import '../../models/weekly_quest.dart';
import '../repositories/progress_repository.dart';
import 'seed_data.dart';

class FakeProgressRepository implements ProgressRepository {
  final Map<String, UserProgress> _progress = {};
  final Map<String, LeaderboardEntry> _leaderboardEntries = {};
  final Map<String, List<WeeklyQuest>> _quests = {};
  final Map<String, Map<String, LevelProgress>> _levelProgress = {};
  final Map<String, Map<String, UnitProgress>> _unitProgress = {};
  final Map<String, LessonCompletionResult> _lessonTransactions = {};
  final Map<String, LevelProgress> _aptitudeTransactions = {};
  final Map<String, UnitProgress> _unitReviewTransactions = {};
  final Set<String> _miniGameTransactions = {};
  final Map<String, StreamController<UserProgress>> _progressControllers = {};
  final Map<String, StreamController<LevelProgress>> _levelControllers = {};
  final Map<String, StreamController<UnitProgress>> _unitControllers = {};
  final Map<String, StreamController<List<WeeklyQuest>>> _questControllers = {};
  StreamController<List<LeaderboardEntry>>? _leaderboardController;
  int _leaderboardLimit = 20;

  String _levelKey(String userId, String levelId) => '$userId:$levelId';
  String _unitKey(String userId, String unitId) => '$userId:$unitId';

  UnitProgress _getOrInitUnitProgress(String userId, String unitId) {
    final byUnit = _unitProgress.putIfAbsent(userId, () => {});
    return byUnit.putIfAbsent(unitId, () => UnitProgress.empty(unitId));
  }

  void _emitUnitProgress(String userId, UnitProgress progress) {
    _unitProgress.putIfAbsent(userId, () => {})[progress.unitId] = progress;
    _unitControllers[_unitKey(userId, progress.unitId)]?.add(progress);
  }

  UserProgress _getOrInitProgress(String userId) {
    return _progress.putIfAbsent(userId, UserProgress.empty);
  }

  LevelProgress _getOrInitLevelProgress(String userId, String levelId) {
    final byLevel = _levelProgress.putIfAbsent(userId, () => {});
    return byLevel.putIfAbsent(levelId, () {
      final level = SeedData.levels.firstWhere((l) => l.id == levelId);
      return LevelProgress.empty(levelId, unlocked: level.order == 1);
    });
  }

  void _emitProgress(String userId, UserProgress progress) {
    _progress[userId] = progress;
    _progressControllers[userId]?.add(progress);
  }

  void _emitLevelProgress(String userId, LevelProgress progress) {
    _levelProgress.putIfAbsent(userId, () => {})[progress.levelId] = progress;
    _levelControllers[_levelKey(userId, progress.levelId)]?.add(progress);
  }

  List<LeaderboardEntry> _computeLeaderboard() {
    final entries = _leaderboardEntries.values.toList()
      ..sort((a, b) => b.points.compareTo(a.points));
    return entries.take(_leaderboardLimit).toList();
  }

  void _emitLeaderboard() {
    _leaderboardController?.add(_computeLeaderboard());
  }

  @override
  Stream<List<LeaderboardEntry>> watchLeaderboard({int limit = 20}) {
    _leaderboardLimit = limit;
    final controller = _leaderboardController ??=
        StreamController<List<LeaderboardEntry>>.broadcast();
    Future.microtask(() => controller.add(_computeLeaderboard()));
    return controller.stream;
  }

  List<WeeklyQuest> _getOrRegenerateQuests(String userId) {
    final weekStart = weekStartFor(DateTime.now());
    final existing = _quests[userId];
    if (existing != null && existing.isNotEmpty && existing.first.weekStart == weekStart) {
      return existing;
    }
    final fresh = generateWeeklyQuests(weekStart);
    _quests[userId] = fresh;
    return fresh;
  }

  void _emitQuests(String userId, List<WeeklyQuest> quests) {
    _quests[userId] = quests;
    _questControllers[userId]?.add(quests);
  }

  @override
  Stream<List<WeeklyQuest>> watchQuests(String userId) {
    final controller = _questControllers.putIfAbsent(
      userId,
      () => StreamController<List<WeeklyQuest>>.broadcast(),
    );
    Future.microtask(() => controller.add(_getOrRegenerateQuests(userId)));
    return controller.stream;
  }

  @override
  Stream<UserProgress> watchProgress(String userId) {
    final controller = _progressControllers.putIfAbsent(
      userId,
      () => StreamController<UserProgress>.broadcast(
        onListen: () {},
      ),
    );
    // Seed the new listener with the current value.
    Future.microtask(() => controller.add(_getOrInitProgress(userId)));
    return controller.stream;
  }

  @override
  Stream<LevelProgress> watchLevelProgress(String userId, String levelId) {
    final key = _levelKey(userId, levelId);
    final controller = _levelControllers.putIfAbsent(
      key,
      () => StreamController<LevelProgress>.broadcast(),
    );
    Future.microtask(
      () => controller.add(_getOrInitLevelProgress(userId, levelId)),
    );
    return controller.stream;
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
    final existing = _lessonTransactions[transactionId];
    if (existing != null) return existing;

    final lessons = SeedData.lessonsByLevel[levelId] ?? const <Lesson>[];
    final lessonIndex = lessons.indexWhere((l) => l.id == lessonId);
    final passed = totalCount == 0 || (correctCount / totalCount) >= passingScoreRatio;
    final scorePercent = totalCount == 0 ? 100 : ((correctCount * 100) / totalCount).round();

    var levelProgress = _getOrInitLevelProgress(userId, levelId);
    final updatedBestScores = {...levelProgress.bestScorePercentByLesson};
    final existingBest = updatedBestScores[lessonId] ?? 0;
    if (scorePercent > existingBest) updatedBestScores[lessonId] = scorePercent;

    final alreadyPassed = levelProgress.completedLessonIds.contains(lessonId);
    final updatedCompleted = passed
        ? {...levelProgress.completedLessonIds, lessonId}
        : levelProgress.completedLessonIds;
    final updatedPieces = passed
        ? {...levelProgress.revealedPuzzlePositions, if (lessonIndex >= 0) lessonIndex}
        : levelProgress.revealedPuzzlePositions;
    levelProgress = levelProgress.copyWith(
      completedLessonIds: updatedCompleted,
      revealedPuzzlePositions: updatedPieces,
      bestScorePercentByLesson: updatedBestScores,
    );
    _emitLevelProgress(userId, levelProgress);

    // Auto-unlock the next level once every lesson in this one is passed.
    if (passed && updatedCompleted.length >= lessons.length) {
      final levels = [...SeedData.levels]..sort((a, b) => a.order.compareTo(b.order));
      final currentIndex = levels.indexWhere((l) => l.id == levelId);
      if (currentIndex >= 0 && currentIndex + 1 < levels.length) {
        final nextLevel = levels[currentIndex + 1];
        final nextProgress = _getOrInitLevelProgress(userId, nextLevel.id);
        if (!nextProgress.unlocked) {
          _emitLevelProgress(userId, nextProgress.copyWith(unlocked: true));
        }
      }
    }

    // Streak: attempting a lesson qualifies the day, pass or fail. A user
    // with no prior recorded progress is always a new day — UserProgress.empty()
    // defaults lastActive to "now" (so the Village decay view reads as
    // freshly-active before any real activity exists), which would
    // otherwise make a diff-from-lastActive check read ~0h and silently
    // skip crediting the very first day.
    final hadPriorProgress = _progress.containsKey(userId);
    final current = _getOrInitProgress(userId);
    final lastActive = current.lastActive;
    final now = DateTime.now();
    final isNewDay = !hadPriorProgress || now.difference(lastActive).inHours >= 20;
    final streak = isNewDay ? current.streakDays + 1 : current.streakDays;

    // Points, puzzle/level unlocks, and quest progress only happen on a
    // pass, and only once per lesson (a repeat pass still earns points per
    // spec, but shouldn't double-count lessonsCompleted-quest progress).
    final lessonPoints = passed ? lessonPassPoints : 0;
    final quests = _getOrRegenerateQuests(userId);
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
    _emitQuests(userId, updatedQuests);

    final points = current.points + lessonPoints + bonusPoints;
    _emitProgress(
      userId,
      current.copyWith(points: points, streakDays: streak, lastActive: now),
    );
    _leaderboardEntries[userId] =
        LeaderboardEntry(userId: userId, name: userName, points: points);
    _emitLeaderboard();

    final result = LessonCompletionResult(
      levelProgress: levelProgress,
      passed: passed,
      correctCount: correctCount,
      totalCount: totalCount,
      pointsAwarded: lessonPoints,
    );
    _lessonTransactions[transactionId] = result;
    return result;
  }

  @override
  Stream<UnitProgress> watchUnitProgress(String userId, String unitId) {
    final key = _unitKey(userId, unitId);
    final controller = _unitControllers.putIfAbsent(
      key,
      () => StreamController<UnitProgress>.broadcast(),
    );
    Future.microtask(() => controller.add(_getOrInitUnitProgress(userId, unitId)));
    return controller.stream;
  }

  @override
  Future<LevelProgress> recordAptitudeTestResult({
    required String userId,
    required String levelId,
    required int correctCount,
    required int totalCount,
    required String transactionId,
  }) async {
    final existing = _aptitudeTransactions[transactionId];
    if (existing != null) return existing;

    final passed = totalCount == 0 || (correctCount / totalCount) >= passingScoreRatio;
    final levelProgress = _getOrInitLevelProgress(userId, levelId);
    final updated = levelProgress.copyWith(
      unlocked: passed,
      lastAttempt: LastAttempt(
        correctCount: correctCount,
        totalCount: totalCount,
        passed: passed,
        submittedAt: DateTime.now(),
      ),
    );
    _emitLevelProgress(userId, updated);
    _aptitudeTransactions[transactionId] = updated;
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
    final existing = _unitReviewTransactions[transactionId];
    if (existing != null) return existing;

    final passed = totalCount == 0 || (correctCount / totalCount) >= passingScoreRatio;
    final scorePercent = totalCount == 0 ? 100 : ((correctCount * 100) / totalCount).round();
    final unitProgress = _getOrInitUnitProgress(userId, unitId);
    final updated = unitProgress.copyWith(
      reviewPassed: unitProgress.reviewPassed || passed,
      bestScorePercent:
          scorePercent > unitProgress.bestScorePercent ? scorePercent : unitProgress.bestScorePercent,
      lastAttempt: LastAttempt(
        correctCount: correctCount,
        totalCount: totalCount,
        passed: passed,
        submittedAt: DateTime.now(),
      ),
    );
    _emitUnitProgress(userId, updated);
    _unitReviewTransactions[transactionId] = updated;
    return updated;
  }

  @override
  Future<void> recordMiniGameScore({
    required String userId,
    required String userName,
    required int pointsEarned,
    required String transactionId,
  }) async {
    if (!_miniGameTransactions.add(transactionId)) return;

    final quests = _getOrRegenerateQuests(userId);
    var bonusPoints = 0;
    final updatedQuests = quests.map((quest) {
      if (quest.completed || quest.type != QuestType.pointsEarned) return quest;
      final newProgress = quest.progressValue + pointsEarned;
      final justCompleted = newProgress >= quest.targetValue;
      if (justCompleted) bonusPoints += questCompletionBonus;
      return quest.copyWith(progressValue: newProgress, completed: justCompleted);
    }).toList();
    _emitQuests(userId, updatedQuests);

    final current = _getOrInitProgress(userId);
    final points = current.points + pointsEarned + bonusPoints;
    _emitProgress(userId, current.copyWith(points: points));
    _leaderboardEntries[userId] =
        LeaderboardEntry(userId: userId, name: userName, points: points);
    _emitLeaderboard();
  }
}
