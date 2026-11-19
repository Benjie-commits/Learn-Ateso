/// A snapshot of the most recent submitted attempt at a unit review or
/// placement/skip test — "snapshot preservation" so a learner (and support)
/// can see exactly what was submitted last, not just a derived pass/fail
/// flag. Shared between `LevelProgress` (placement tests) and `UnitProgress`
/// (unit reviews) rather than duplicated per model.
class LastAttempt {
  const LastAttempt({
    required this.correctCount,
    required this.totalCount,
    required this.passed,
    required this.submittedAt,
  });

  final int correctCount;
  final int totalCount;
  final bool passed;
  final DateTime submittedAt;

  factory LastAttempt.fromMap(Map<String, dynamic> map) {
    return LastAttempt(
      correctCount: map['correctCount'] as int,
      totalCount: map['totalCount'] as int,
      passed: map['passed'] as bool,
      submittedAt: DateTime.parse(map['submittedAt'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'correctCount': correctCount,
      'totalCount': totalCount,
      'passed': passed,
      'submittedAt': submittedAt.toIso8601String(),
    };
  }
}
