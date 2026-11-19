import '../../data/fake/unit_mapping.dart';
import '../../data/repositories/content_repository.dart';
import '../../models/quiz_question.dart';

/// Caps how many questions one unit review can hold, in case a unit ever
/// has many lessons — keeps the review a reasonable length rather than
/// unbounded.
const int unitReviewMaxQuestions = 12;

/// How many questions to pull from each lesson's own quiz.
const int _questionsPerLesson = 2;

/// Assembles a unit review from the quiz questions that already exist in
/// that unit's own lessons — no new content is authored or invented. This
/// deliberately isn't a `ContentRepository` method: it's a pure
/// transformation over data the repository already serves
/// (`getLessonContent`), identical across both backends without needing a
/// new Firestore collection or fake-seed entry for "review content."
Future<List<QuizQuestion>> buildUnitReviewQuestions(
  ContentRepository contentRepository,
  String unitId,
) async {
  final lessonIds = kUnitLessonIds[unitId] ?? const [];
  final questions = <QuizQuestion>[];
  for (final lessonId in lessonIds) {
    final content = await contentRepository.getLessonContent(lessonId);
    questions.addAll(content.quiz.take(_questionsPerLesson));
    if (questions.length >= unitReviewMaxQuestions) break;
  }
  return questions.take(unitReviewMaxQuestions).toList();
}
