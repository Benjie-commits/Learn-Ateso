import 'last_attempt.dart';

/// Per-user progress against one Level. This is where `unlocked` actually
/// lives — see the note in level.dart on why it isn't a Level field.
class LevelProgress {
  const LevelProgress({
    required this.levelId,
    required this.unlocked,
    required this.completedLessonIds,
    required this.revealedPuzzlePositions,
    this.bestScorePercentByLesson = const {},
    this.lastAttempt,
  });

  final String levelId;
  final bool unlocked;

  /// Snapshot of the most recent placement/skip test submission for this
  /// level, kept even though `unlocked` is the only thing that actually
  /// gates progression — "snapshot preservation" per the redesign spec.
  final LastAttempt? lastAttempt;

  /// A lesson ID only ever enters this set on a *passing* attempt (score
  /// >= 80%, see `ProgressRepository.recordLessonCompletion`), and is never
  /// removed by a later lower-scoring replay — "a replay with a lower score
  /// must never revoke an earlier pass" (product spec section 8).
  final Set<String> completedLessonIds;
  final Set<int> revealedPuzzlePositions;

  /// Best quiz score (0-100) achieved per lesson across every attempt,
  /// including failing ones — kept separate from `completedLessonIds` so a
  /// learner's best score is visible even before they've passed, and a
  /// later worse replay never lowers it.
  final Map<String, int> bestScorePercentByLesson;

  static LevelProgress empty(String levelId, {bool unlocked = false}) {
    return LevelProgress(
      levelId: levelId,
      unlocked: unlocked,
      completedLessonIds: const {},
      revealedPuzzlePositions: const {},
      bestScorePercentByLesson: const {},
    );
  }

  LevelProgress copyWith({
    bool? unlocked,
    Set<String>? completedLessonIds,
    Set<int>? revealedPuzzlePositions,
    Map<String, int>? bestScorePercentByLesson,
    LastAttempt? lastAttempt,
  }) {
    return LevelProgress(
      levelId: levelId,
      unlocked: unlocked ?? this.unlocked,
      completedLessonIds: completedLessonIds ?? this.completedLessonIds,
      revealedPuzzlePositions:
          revealedPuzzlePositions ?? this.revealedPuzzlePositions,
      bestScorePercentByLesson:
          bestScorePercentByLesson ?? this.bestScorePercentByLesson,
      lastAttempt: lastAttempt ?? this.lastAttempt,
    );
  }

  factory LevelProgress.fromMap(String levelId, Map<String, dynamic> map) {
    return LevelProgress(
      levelId: levelId,
      unlocked: map['unlocked'] as bool? ?? false,
      completedLessonIds:
          ((map['completedLessonIds'] as List?)?.cast<String>() ?? const [])
              .toSet(),
      revealedPuzzlePositions:
          ((map['revealedPuzzlePositions'] as List?)?.cast<int>() ?? const [])
              .toSet(),
      bestScorePercentByLesson:
          (map['bestScorePercentByLesson'] as Map?)?.map(
                (key, value) => MapEntry(key as String, value as int),
              ) ??
              const {},
      lastAttempt: map['lastAttempt'] != null
          ? LastAttempt.fromMap(Map<String, dynamic>.from(map['lastAttempt'] as Map))
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'unlocked': unlocked,
      'completedLessonIds': completedLessonIds.toList(),
      'revealedPuzzlePositions': revealedPuzzlePositions.toList(),
      'bestScorePercentByLesson': bestScorePercentByLesson,
      if (lastAttempt != null) 'lastAttempt': lastAttempt!.toMap(),
    };
  }
}
