import '../../models/leaderboard_entry.dart';
import '../../models/lesson_completion_result.dart';
import '../../models/level_progress.dart';
import '../../models/user_progress.dart';
import '../../models/weekly_quest.dart';

/// Passing threshold for lessons, unit reviews, and placement tests alike
/// (product spec section 8).
const double passingScoreRatio = 0.8;

/// Fixed reward for a passing lesson attempt, replay or not — "a higher
/// score does not earn a higher reward" (spec section 10). The exact amount
/// is explicitly undecided pending full gamification design; this is a
/// reasonable placeholder, not a final balance decision.
const int lessonPassPoints = 15;

abstract class ProgressRepository {
  Stream<UserProgress> watchProgress(String userId);

  Stream<LevelProgress> watchLevelProgress(String userId, String levelId);

  /// Top [limit] users by points, descending. Backed by a denormalized
  /// public record (see LeaderboardEntry) kept in sync by
  /// [recordLessonCompletion], not by reading every user's private progress.
  Stream<List<LeaderboardEntry>> watchLeaderboard({int limit = 20});

  /// This user's active weekly quests, regenerating a fresh set (see
  /// quest_templates.dart) whenever the stored set belongs to a prior week.
  /// Progress toward each quest is kept in sync by [recordLessonCompletion].
  Stream<List<WeeklyQuest>> watchQuests(String userId);

  /// Records one attempt at a lesson's quiz for [userId]. Streak always
  /// advances (attempting a lesson qualifies the day, pass or fail — spec
  /// section 10) and the best score is always recorded, but a lesson only
  /// becomes "complete" (added to `completedLessonIds`, puzzle piece
  /// revealed, points awarded, next lesson/level unlocked) when
  /// [correctCount]/[totalCount] reaches [passingScoreRatio]. A later
  /// lower-scoring replay never revokes an earlier pass. [userName] is
  /// denormalized onto the user's leaderboard entry.
  ///
  /// [transactionId] must be a stable ID for this one attempt (see
  /// `LessonSessionProvider.attemptId`) — calling this again with the same
  /// [transactionId] (e.g. a retried network call) returns the original
  /// result without re-applying points, streak, or quest progress a second
  /// time (spec section 10: reward transactions must be idempotent).
  Future<LessonCompletionResult> recordLessonCompletion({
    required String userId,
    required String userName,
    required String lessonId,
    required String levelId,
    required int correctCount,
    required int totalCount,
    required String transactionId,
  });

  /// Records the result of a level's aptitude/skip test. On pass, the level
  /// is fully unlocked; on fail, it stays locked.
  Future<LevelProgress> recordAptitudeTestResult({
    required String userId,
    required String levelId,
    required bool passed,
  });

  /// Records points earned from a standalone mini-game (e.g. Word Match).
  /// Unlike [recordLessonCompletion], this does not touch streak or
  /// level/lesson progress — it only updates [UserProgress.points], any
  /// active `pointsEarned`-type weekly quest, and the public leaderboard
  /// entry. [userName] is denormalized onto the leaderboard entry, same as
  /// [recordLessonCompletion]. [transactionId] gives the same idempotency
  /// guarantee as [recordLessonCompletion]'s.
  Future<void> recordMiniGameScore({
    required String userId,
    required String userName,
    required int pointsEarned,
    required String transactionId,
  });
}
