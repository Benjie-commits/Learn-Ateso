/// A learner-submitted flag on a piece of content (product spec section 9).
/// Collected with the minimum data needed to process it — no name or email
/// required, guest or signed-in. Never shown back to the submitter as a
/// status; there is deliberately no read path for this in the first release.
enum ContentReportReason {
  translationError('Translation error'),
  incorrectAnswer('Incorrect answer'),
  unclearExplanation('Unclear explanation');

  const ContentReportReason(this.label);
  final String label;
}

class ContentReport {
  const ContentReport({
    required this.contentId,
    required this.contentVersion,
    required this.reason,
    required this.note,
    required this.reporterId,
    required this.submittedAt,
  });

  /// Identifies the specific question/content item reported. Today's
  /// content model has no stable per-question ID (see QuizQuestion), so
  /// screens construct a composite id (e.g. `<lessonId>_q<index>`) — a
  /// content-model gap flagged for later rather than invented away here.
  final String contentId;

  /// Content-version placeholder: today's content has no version field
  /// either (see the redesign roadmap's persistence/versioning stage), so
  /// this is always `'unversioned'` for now. Kept as a real field so the
  /// reviewer tooling and the eventual version field don't need a reshape
  /// later.
  final String contentVersion;

  final ContentReportReason reason;
  final String? note;

  /// Null for a guest's local-only identity; a signed-in or anonymous-auth
  /// uid otherwise. Never required for submission.
  final String? reporterId;
  final DateTime submittedAt;

  Map<String, dynamic> toMap() {
    return {
      'contentId': contentId,
      'contentVersion': contentVersion,
      'reason': reason.name,
      'note': note,
      'reporterId': reporterId,
      'submittedAt': submittedAt.toIso8601String(),
    };
  }
}
