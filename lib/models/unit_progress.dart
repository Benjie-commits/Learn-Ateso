import 'last_attempt.dart';

/// Per-user progress against one curriculum Unit (Stage 3 of the redesign
/// roadmap — see the note in unit.dart). A unit review passes once the
/// learner scores >= `passingScoreRatio` on a review assembled from that
/// unit's own lessons; a later lower-scoring retake never revokes an
/// earlier pass, mirroring LevelProgress's completedLessonIds rule.
class UnitProgress {
  const UnitProgress({
    required this.unitId,
    required this.reviewPassed,
    this.bestScorePercent = 0,
    this.lastAttempt,
  });

  final String unitId;
  final bool reviewPassed;
  final int bestScorePercent;
  final LastAttempt? lastAttempt;

  static UnitProgress empty(String unitId) {
    return UnitProgress(unitId: unitId, reviewPassed: false);
  }

  UnitProgress copyWith({
    bool? reviewPassed,
    int? bestScorePercent,
    LastAttempt? lastAttempt,
  }) {
    return UnitProgress(
      unitId: unitId,
      reviewPassed: reviewPassed ?? this.reviewPassed,
      bestScorePercent: bestScorePercent ?? this.bestScorePercent,
      lastAttempt: lastAttempt ?? this.lastAttempt,
    );
  }

  factory UnitProgress.fromMap(String unitId, Map<String, dynamic> map) {
    return UnitProgress(
      unitId: unitId,
      reviewPassed: map['reviewPassed'] as bool? ?? false,
      bestScorePercent: map['bestScorePercent'] as int? ?? 0,
      lastAttempt: map['lastAttempt'] != null
          ? LastAttempt.fromMap(Map<String, dynamic>.from(map['lastAttempt'] as Map))
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'reviewPassed': reviewPassed,
      'bestScorePercent': bestScorePercent,
      if (lastAttempt != null) 'lastAttempt': lastAttempt!.toMap(),
    };
  }
}
