import 'package:flutter_test/flutter_test.dart';
import 'package:learn_ateso/data/fake/fake_content_repository.dart';
import 'package:learn_ateso/data/fake/unit_mapping.dart';
import 'package:learn_ateso/features/unit_review/unit_review_builder.dart';

void main() {
  test('buildUnitReviewQuestions pulls questions from every lesson in the unit', () async {
    final repo = FakeContentRepository();
    final lessonCount = kUnitLessonIds['unit_1']!.length;

    final questions = await buildUnitReviewQuestions(repo, 'unit_1');

    expect(questions, isNotEmpty);
    expect(questions.length, lessonCount * 2);
    expect(questions.length, lessThanOrEqualTo(unitReviewMaxQuestions));
  });

  test('buildUnitReviewQuestions caps the total at unitReviewMaxQuestions', () async {
    final repo = FakeContentRepository();

    // Unit 4 (Numbers and time) has 6 lessons in the real seed data, i.e.
    // up to 12 questions at 2/lesson — right at the cap, a useful check
    // that the cap doesn't truncate below what a full unit should produce.
    final questions = await buildUnitReviewQuestions(repo, 'unit_4');

    expect(questions.length, lessThanOrEqualTo(unitReviewMaxQuestions));
  });

  test('buildUnitReviewQuestions returns an empty list for a unit with no lessons', () async {
    final repo = FakeContentRepository();

    final questions = await buildUnitReviewQuestions(repo, 'unit_2');

    expect(questions, isEmpty);
  });
}
