import 'package:flutter_test/flutter_test.dart';
import 'package:learn_ateso/data/fake/fake_content_report_repository.dart';
import 'package:learn_ateso/models/content_report.dart';

void main() {
  test('submit records the report for inspection, with no name/email required', () async {
    final repo = FakeContentReportRepository();

    await repo.submit(ContentReport(
      contentId: 'lesson_1_1_q0',
      contentVersion: 'unversioned',
      reason: ContentReportReason.incorrectAnswer,
      note: null,
      reporterId: null,
      submittedAt: DateTime(2026, 1, 1),
    ));

    expect(repo.submitted, hasLength(1));
    expect(repo.submitted.single.contentId, 'lesson_1_1_q0');
    expect(repo.submitted.single.reporterId, isNull);
  });
}
