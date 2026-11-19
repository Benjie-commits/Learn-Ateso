import '../models/quiz_question.dart';
import '../models/vocabulary_item.dart';

class LessonFlowArgs {
  const LessonFlowArgs({
    required this.lessonId,
    required this.levelId,
    required this.lessonTitle,
  });

  final String lessonId;
  final String levelId;
  final String lessonTitle;
}

class SkipTestArgs {
  const SkipTestArgs({required this.levelId, required this.levelName});

  final String levelId;
  final String levelName;
}

class SkipTestResultArgs {
  const SkipTestResultArgs({
    required this.levelId,
    required this.levelName,
    required this.passed,
    required this.correctCount,
    required this.totalCount,
  });

  final String levelId;
  final String levelName;
  final bool passed;
  final int correctCount;
  final int totalCount;
}

class UnitReviewArgs {
  const UnitReviewArgs({required this.unitId, required this.unitTitle});

  final String unitId;
  final String unitTitle;
}

class UnitReviewResultArgs {
  const UnitReviewResultArgs({
    required this.unitId,
    required this.unitTitle,
    required this.passed,
    required this.correctCount,
    required this.totalCount,
  });

  final String unitId;
  final String unitTitle;
  final bool passed;
  final int correctCount;
  final int totalCount;
}

/// Unscored practice (spec section 10: "Practise missed questions" and the
/// separate flashcard-only mode) — carries the questions/items directly
/// rather than IDs, since these are derived from an in-memory lesson
/// session, not independently fetchable by index.
class MissedQuestionsPracticeArgs {
  const MissedQuestionsPracticeArgs({required this.questions, required this.lessonTitle});

  final List<QuizQuestion> questions;
  final String lessonTitle;
}

class FlashcardPracticeArgs {
  const FlashcardPracticeArgs({required this.vocabulary, required this.lessonTitle});

  final List<VocabularyItem> vocabulary;
  final String lessonTitle;
}
