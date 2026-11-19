/// Centralizes Firestore collection/document paths so the schema is defined
/// in exactly one place. Mirrors the fake repositories' seeded structure
/// (see data/fake/seed_data.dart) so behavior stays identical across both
/// backends.
class FirestorePaths {
  FirestorePaths._();

  static const levels = 'levels';
  static String lessonsForLevel(String levelId) => 'levels/$levelId/lessons';
  static const lessonContent = 'content_lessons';
  static const aptitudeTests = 'aptitudeTests';
  static const users = 'users';
  static const leaderboard = 'leaderboard';
  static String progressSummary(String userId) => 'users/$userId/progress/summary';
  static String levelProgress(String userId) => 'users/$userId/levelProgress';

  /// Per-user Unit review progress (Stage 3 of the redesign roadmap).
  static String unitProgress(String userId) => 'users/$userId/unitProgress';
  static String quests(String userId) => 'users/$userId/quests';
  static const contentReports = 'contentReports';

  /// Idempotency markers for reward transactions (spec section 10). One doc
  /// per `transactionId`, written only after a transaction's mutation has
  /// been fully applied — its presence means "already applied, don't
  /// re-apply."
  static String rewardTransactions(String userId) => 'users/$userId/rewardTransactions';

  /// Case-insensitive username claims (spec section 12). Doc id is the
  /// lowercased username; `{uid}` is the holder. A top-level collection
  /// (not nested under /users) so a uniqueness check doesn't need to know
  /// who holds a name in advance.
  static const usernames = 'usernames';
}
