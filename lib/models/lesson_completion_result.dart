import 'level_progress.dart';

/// The outcome of one `recordLessonCompletion` call — lets the UI show
/// pass/fail, the score, and whether this attempt actually earned anything,
/// without re-deriving the 80% threshold rule client-side (product spec
/// section 8: "passing threshold: 80%").
class LessonCompletionResult {
  const LessonCompletionResult({
    required this.levelProgress,
    required this.passed,
    required this.correctCount,
    required this.totalCount,
    required this.pointsAwarded,
  });

  final LevelProgress levelProgress;
  final bool passed;
  final int correctCount;
  final int totalCount;

  /// 0 when the attempt failed — failed attempts earn no points (spec
  /// section 10).
  final int pointsAwarded;

  int get scorePercent => totalCount == 0 ? 100 : ((correctCount * 100) / totalCount).round();
}
