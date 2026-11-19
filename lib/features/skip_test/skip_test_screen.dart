import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/routes.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/report_issue_button.dart';
import '../../data/local/local_attempt_draft_repository.dart';
import '../../data/repositories/content_repository.dart';
import '../../data/repositories/progress_repository.dart';
import '../../models/aptitude_test.dart';
import '../../providers/auth_provider.dart';
import '../../routing/route_args.dart';
import '../quiz/widgets/quiz_option_tile.dart';

const _draftKind = 'skip_test';

class SkipTestScreen extends StatefulWidget {
  const SkipTestScreen({super.key, required this.args});

  final SkipTestArgs args;

  @override
  State<SkipTestScreen> createState() => _SkipTestScreenState();
}

class _SkipTestScreenState extends State<SkipTestScreen> {
  AptitudeTest? _test;
  int _questionIndex = 0;
  final Map<int, int> _answers = {};
  bool _isSubmitting = false;
  bool _submitFailed = false;
  final _attemptId = const Uuid().v4();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final drafts = context.read<LocalAttemptDraftRepository>();
    final userId = context.read<AuthProvider>().user!.id;
    final test = await context.read<ContentRepository>().getAptitudeTest(widget.args.levelId);
    final draft = await drafts.loadDraft(
          kind: _draftKind,
          subjectId: widget.args.levelId,
          userId: userId,
        );
    if (!mounted) return;
    setState(() {
      _test = test;
      if (draft != null) {
        _answers.addAll(draft.answers);
        _questionIndex = draft.questionIndex.clamp(0, test.questions.length - 1);
      }
    });
  }

  Future<void> _saveDraft() async {
    final userId = context.read<AuthProvider>().user!.id;
    await context.read<LocalAttemptDraftRepository>().saveDraft(
          kind: _draftKind,
          subjectId: widget.args.levelId,
          userId: userId,
          answers: _answers,
          questionIndex: _questionIndex,
        );
  }

  Future<void> _finish() async {
    setState(() {
      _isSubmitting = true;
      _submitFailed = false;
    });
    final test = _test!;
    var correct = 0;
    for (var i = 0; i < test.questions.length; i++) {
      if (_answers[i] == test.questions[i].correctOptionIndex) correct++;
    }
    final userId = context.read<AuthProvider>().user!.id;
    final drafts = context.read<LocalAttemptDraftRepository>();
    try {
      final updated = await context.read<ProgressRepository>().recordAptitudeTestResult(
            userId: userId,
            levelId: widget.args.levelId,
            correctCount: correct,
            totalCount: test.questions.length,
            transactionId: _attemptId,
          );
      await drafts.clearDraft(
            kind: _draftKind,
            subjectId: widget.args.levelId,
            userId: userId,
          );
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(
        Routes.skipTestResult,
        arguments: SkipTestResultArgs(
          levelId: widget.args.levelId,
          levelName: widget.args.levelName,
          passed: updated.unlocked,
          correctCount: correct,
          totalCount: test.questions.length,
        ),
      );
    } catch (_) {
      // The draft is left in place on failure so a retry doesn't lose the
      // learner's answers.
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _submitFailed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final test = _test;
    if (test == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final question = test.questions[_questionIndex];
    final selected = _answers[_questionIndex];
    final isLast = _questionIndex == test.questions.length - 1;

    return Scaffold(
      appBar: AppBar(
        title: Text('Skip test: ${widget.args.levelName}'),
        actions: [
          ReportIssueButton(contentId: '${widget.args.levelId}_skiptest_q$_questionIndex'),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Question ${_questionIndex + 1}/${test.questions.length}',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Text(question.prompt, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              Expanded(
                child: ListView(
                  children: [
                    for (var i = 0; i < question.options.length; i++)
                      QuizOptionTile(
                        label: question.options[i],
                        selected: selected == i,
                        // A skip/aptitude test is graded as pass/fail at the
                        // end (see _finish) - showing right/wrong per
                        // question here would let the test be gamed.
                        isCorrectAnswer: i == question.correctOptionIndex,
                        revealResult: false,
                        onTap: () {
                          setState(() => _answers[_questionIndex] = i);
                          _saveDraft();
                        },
                      ),
                  ],
                ),
              ),
              if (_submitFailed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Could not save your result. Check your connection and try '
                    'again — your answers are still here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              PrimaryButton(
                label: isLast ? 'Submit' : 'Next question',
                isLoading: _isSubmitting,
                onPressed: selected == null
                    ? null
                    : () {
                        if (isLast) {
                          _finish();
                        } else {
                          setState(() => _questionIndex++);
                          _saveDraft();
                        }
                      },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
