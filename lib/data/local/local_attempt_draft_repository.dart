import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// An in-progress, not-yet-submitted attempt at a unit review or
/// placement/skip test: the answers picked so far and which question the
/// learner was on. Saved locally so backing out mid-attempt and returning
/// resumes exactly where they left off, instead of losing everything.
class AttemptDraft {
  const AttemptDraft({required this.answers, required this.questionIndex});

  final Map<int, int> answers;
  final int questionIndex;
}

/// Local persistence for [AttemptDraft]s, keyed by attempt kind + subject +
/// user. Same SharedPreferences-backed style as `LocalDownloadRepository` —
/// there is no existing "draft" concept anywhere else in the app to reuse.
class LocalAttemptDraftRepository {
  String _key(String kind, String subjectId, String userId) =>
      'attempt_draft_${kind}_${subjectId}_$userId';

  Future<void> saveDraft({
    required String kind,
    required String subjectId,
    required String userId,
    required Map<int, int> answers,
    required int questionIndex,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final json = jsonEncode({
      'answers': answers.map((k, v) => MapEntry(k.toString(), v)),
      'questionIndex': questionIndex,
    });
    await prefs.setString(_key(kind, subjectId, userId), json);
  }

  Future<AttemptDraft?> loadDraft({
    required String kind,
    required String subjectId,
    required String userId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_key(kind, subjectId, userId));
    if (json == null) return null;
    final map = jsonDecode(json) as Map<String, dynamic>;
    final rawAnswers = map['answers'] as Map<String, dynamic>;
    return AttemptDraft(
      answers: rawAnswers.map((k, v) => MapEntry(int.parse(k), v as int)),
      questionIndex: map['questionIndex'] as int,
    );
  }

  Future<void> clearDraft({
    required String kind,
    required String subjectId,
    required String userId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key(kind, subjectId, userId));
  }
}
