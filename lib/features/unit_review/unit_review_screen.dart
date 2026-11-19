import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/routes.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/report_issue_button.dart';
import '../../data/local/local_attempt_draft_repository.dart';
import '../../data/repositories/content_repository.dart';
import '../../data/repositories/progress_repository.dart';
import '../../models/quiz_question.dart';
import '../../providers/auth_provider.dart';
import '../../routing/route_args.dart';
import '../quiz/widgets/quiz_option_tile.dart';
import 'unit_review_builder.dart';

const _draftKind = 'unit_review';

class UnitReviewScreen extends StatefulWidget {
  const UnitReviewScreen({super.key, required this.args});

  final UnitReviewArgs args;

  @override
  State<UnitReviewScreen> createState() => _UnitReviewScreenState();
}

class _UnitReviewScreenState extends State<UnitReviewScreen> {
  List<QuizQuestion>? _questions;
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
    final questions = await buildUnitReviewQuestions(
      context.read<ContentRepository>(),
      widget.args.unitId,
    );
    final draft = await drafts.loadDraft(
          kind: _draftKind,
          subjectId: widget.args.unitId,
          userId: userId,
        );
    if (!mounted) return;
    setState(() {
      _questions = questions;
      if (draft != null) {
        _answers.addAll(draft.answers);
        _questionIndex = draft.questionIndex.clamp(0, questions.length - 1);
      }
    });
  }

  Future<void> _saveDraft() async {
    final userId = context.read<AuthProvider>().user!.id;
    await context.read<LocalAttemptDraftRepository>().saveDraft(
          kind: _draftKind,
          subjectId: widget.args.unitId,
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
    final questions = _questions!;
    var correct = 0;
    for (var i = 0; i < questions.length; i++) {
      if (_answers[i] == questions[i].correctOptionIndex) correct++;
    }
    final userId = context.read<AuthProvider>().user!.id;
    final drafts = context.read<LocalAttemptDraftRepository>();
    try {
      await context.read<ProgressRepository>().recordUnitReviewResult(
            userId: userId,
            unitId: widget.args.unitId,
            correctCount: correct,
            totalCount: questions.length,
            transactionId: _attemptId,
          );
      await drafts.clearDraft(
            kind: _draftKind,
            subjectId: widget.args.unitId,
            userId: userId,
          );
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(
        Routes.unitReviewResult,
        arguments: UnitReviewResultArgs(
          unitId: widget.args.unitId,
          unitTitle: widget.args.unitTitle,
          passed: questions.isEmpty || (correct / questions.length) >= passingScoreRatio,
          correctCount: correct,
          totalCount: questions.length,
        ),
      );
    } catch (_) {
      // The draft is left in place on failure (see LocalAttemptDraftRepository
      // above) so a retry doesn't lose the learner's answers.
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _submitFailed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final questions = _questions;
    if (questions == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text('Unit review: ${widget.args.unitTitle}')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'This unit has no quiz questions to build a review from yet.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    final question = questions[_questionIndex];
    final selected = _answers[_questionIndex];
    final isLast = _questionIndex == questions.length - 1;

    return Scaffold(
      appBar: AppBar(
        title: Text('Unit review: ${widget.args.unitTitle}'),
        actions: [
          ReportIssueButton(contentId: '${widget.args.unitId}_unitreview_q$_questionIndex'),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Question ${_questionIndex + 1}/${questions.length}',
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
                        // Hidden-until-submit, same as the skip/placement
                        // test — showing right/wrong per question would let
                        // a unit review be gamed.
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
