import 'package:flutter_test/flutter_test.dart';
import 'package:learn_ateso/data/local/local_attempt_draft_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('loadDraft returns null when nothing has been saved', () async {
    final repo = LocalAttemptDraftRepository();

    final draft = await repo.loadDraft(kind: 'unit_review', subjectId: 'unit_1', userId: 'u1');

    expect(draft, isNull);
  });

  test('saveDraft then loadDraft round-trips answers and question index', () async {
    final repo = LocalAttemptDraftRepository();

    await repo.saveDraft(
      kind: 'unit_review',
      subjectId: 'unit_1',
      userId: 'u1',
      answers: {0: 2, 1: 0},
      questionIndex: 1,
    );
    final draft = await repo.loadDraft(kind: 'unit_review', subjectId: 'unit_1', userId: 'u1');

    expect(draft!.answers, {0: 2, 1: 0});
    expect(draft.questionIndex, 1);
  });

  test('clearDraft removes the saved draft', () async {
    final repo = LocalAttemptDraftRepository();
    await repo.saveDraft(
      kind: 'skip_test',
      subjectId: 'level_1',
      userId: 'u1',
      answers: {0: 1},
      questionIndex: 0,
    );

    await repo.clearDraft(kind: 'skip_test', subjectId: 'level_1', userId: 'u1');

    expect(
      await repo.loadDraft(kind: 'skip_test', subjectId: 'level_1', userId: 'u1'),
      isNull,
    );
  });

  test('drafts are isolated by kind, subjectId, and userId', () async {
    final repo = LocalAttemptDraftRepository();
    await repo.saveDraft(
      kind: 'unit_review',
      subjectId: 'unit_1',
      userId: 'u1',
      answers: {0: 1},
      questionIndex: 0,
    );

    expect(
      await repo.loadDraft(kind: 'skip_test', subjectId: 'unit_1', userId: 'u1'),
      isNull,
    );
    expect(
      await repo.loadDraft(kind: 'unit_review', subjectId: 'unit_2', userId: 'u1'),
      isNull,
    );
    expect(
      await repo.loadDraft(kind: 'unit_review', subjectId: 'unit_1', userId: 'u2'),
      isNull,
    );
  });
}
