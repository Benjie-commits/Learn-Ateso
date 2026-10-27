import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/routes.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/puzzle_image_reveal.dart';
import '../../data/repositories/content_repository.dart';
import '../../data/repositories/progress_repository.dart';
import '../../models/lesson_completion_result.dart';
import '../../providers/auth_provider.dart';
import '../../providers/lesson_session_provider.dart';
import '../../routing/route_args.dart';
import '../village/village_theme.dart';

class LessonCompleteScreen extends StatefulWidget {
  const LessonCompleteScreen({super.key, required this.args});

  final LessonFlowArgs args;

  @override
  State<LessonCompleteScreen> createState() => _LessonCompleteScreenState();
}

class _LessonCompleteScreenState extends State<LessonCompleteScreen> {
  LessonCompletionResult? _result;
  int _totalPieces = 0;
  int _levelOrder = 1;
  bool _isSaving = true;
  bool _saveFailed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _complete());
  }

  Future<void> _complete() async {
    setState(() {
      _isSaving = true;
      _saveFailed = false;
    });

    final session = context.read<LessonSessionProvider>();
    final user = context.read<AuthProvider>().user!;
    final contentRepository = context.read<ContentRepository>();
    final progressRepository = context.read<ProgressRepository>();

    try {
      final levels = await contentRepository.getLevels();
      final level = levels.firstWhere((l) => l.id == widget.args.levelId);

      // transactionId is stable per attempt (LessonSessionProvider.attemptId),
      // so retrying this exact call after a failure is safe and won't
      // double-award anything once it does succeed.
      final result = await progressRepository.recordLessonCompletion(
        userId: user.id,
        userName: user.name,
        lessonId: widget.args.lessonId,
        levelId: widget.args.levelId,
        correctCount: session.quizScore,
        totalCount: session.quizTotal,
        transactionId: session.attemptId!,
      );

      if (!mounted) return;
      setState(() {
        _result = result;
        _totalPieces = level.puzzle.totalPieces;
        _levelOrder = level.order;
        _isSaving = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveFailed = true;
      });
    }
  }

  void _backToLessons() {
    context.read<LessonSessionProvider>().reset();
    // Not popUntil: an instant (unanimated) multi-route pop back through the
    // lesson pipeline's 5-6 stacked routes reliably freezes the screen solid
    // on this project's Android emulator (reproduced with both the Impeller
    // and Skia renderers - a known class of Flutter engine bug around
    // instant multi-pops, not specific to this app's code). Pushing a fresh
    // Home with a normal animated transition and clearing the stack below
    // it avoids the same trigger.
    Navigator.of(context).pushNamedAndRemoveUntil(Routes.home, (route) => false);
  }

  void _retryLesson() {
    final args = widget.args;
    context.read<LessonSessionProvider>().reset();
    // Same engine-freeze avoidance as _backToLessons: go home first (clean,
    // animated stack reset) then push straight back into the same lesson,
    // rather than an instant multi-pop.
    Navigator.of(context).pushNamedAndRemoveUntil(Routes.home, (route) => false);
    Navigator.of(context).pushNamed(Routes.lessonDetail, arguments: args);
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    final colorScheme = Theme.of(context).colorScheme;

    if (_isSaving) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_saveFailed) {
      return Scaffold(
        appBar: AppBar(title: const Text('Lesson results')),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.cloud_off_outlined, size: 72, color: colorScheme.error),
                const SizedBox(height: 16),
                Text('Could not save your result', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                const Text(
                  'Check your connection and try again. Nothing has been lost — '
                  'your answers are still here.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                PrimaryButton(label: 'Try again', onPressed: _complete),
                const SizedBox(height: 12),
                TextButton(onPressed: _backToLessons, child: const Text('Back to lessons')),
              ],
            ),
          ),
        ),
      );
    }

    if (result == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (!result.passed) {
      return Scaffold(
        appBar: AppBar(title: const Text('Lesson results')),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.refresh, size: 72, color: colorScheme.tertiary),
                const SizedBox(height: 16),
                Text('Not quite — try again', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text('Score: ${result.correctCount}/${result.totalCount} (${result.scorePercent}%)'),
                const SizedBox(height: 4),
                const Text(
                  'You need 80% to pass. Your progress and streak are safe — '
                  'try the lesson again whenever you\'re ready.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                PrimaryButton(label: 'Try again', onPressed: _retryLesson),
                const SizedBox(height: 12),
                TextButton(onPressed: _backToLessons, child: const Text('Back to lessons')),
              ],
            ),
          ),
        ),
      );
    }

    final levelProgress = result.levelProgress;
    final isLevelComplete = levelProgress.revealedPuzzlePositions.length >= _totalPieces;
    final theme = themeForLevelOrder(_levelOrder);
    final session = context.read<LessonSessionProvider>();
    final missed = session.missedQuestionIndices;
    final quiz = session.content?.quiz ?? const [];

    return Scaffold(
      appBar: AppBar(title: const Text('Lesson complete')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.celebration, size: 72, color: colorScheme.secondary),
              const SizedBox(height: 16),
              Text('Great job!', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 4),
              if (result.totalCount > 0)
                Text('Score: ${result.correctCount}/${result.totalCount} (${result.scorePercent}%)'),
              const SizedBox(height: 24),
              PuzzleImageReveal(
                totalPieces: _totalPieces,
                revealedPositions: levelProgress.revealedPuzzlePositions,
                icon: theme.puzzleIcon,
                color: theme.color,
                size: 160,
              ),
              const SizedBox(height: 8),
              Text('${levelProgress.revealedPuzzlePositions.length}/$_totalPieces puzzle pieces'),
              if (isLevelComplete) ...[
                const SizedBox(height: 16),
                Icon(theme.structureIcon, size: 48, color: theme.color),
                const SizedBox(height: 8),
                Text(
                  'Level complete! A ${theme.structureLabel.toLowerCase()} was added to '
                  'your village, and the next level is now unlocked.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).pushNamed(Routes.village),
                  child: const Text('View your village'),
                ),
              ],
              const SizedBox(height: 32),
              if (missed.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pushNamed(
                      Routes.missedQuestionsPractice,
                      arguments: MissedQuestionsPracticeArgs(
                        questions: [for (final i in missed) quiz[i]],
                        lessonTitle: widget.args.lessonTitle,
                      ),
                    ),
                    child: Text('Practise ${missed.length} missed question${missed.length == 1 ? '' : 's'}'),
                  ),
                ),
              PrimaryButton(label: 'Back to lessons', onPressed: _backToLessons),
            ],
          ),
        ),
      ),
    );
  }
}
