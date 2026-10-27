import 'package:flutter/material.dart';

import '../../core/widgets/primary_button.dart';
import '../../routing/route_args.dart';
import 'widgets/quiz_option_tile.dart';

/// Unscored practice over the questions a learner missed on their original,
/// already-recorded lesson attempt (product spec section 10: "Practise
/// missed questions"). Answering here never changes the original score,
/// never earns points, and never affects unlocks — this screen talks to no
/// repository at all, it only re-presents questions already in memory.
class MissedQuestionsPracticeScreen extends StatefulWidget {
  const MissedQuestionsPracticeScreen({super.key, required this.args});

  final MissedQuestionsPracticeArgs args;

  @override
  State<MissedQuestionsPracticeScreen> createState() => _MissedQuestionsPracticeScreenState();
}

class _MissedQuestionsPracticeScreenState extends State<MissedQuestionsPracticeScreen> {
  int _index = 0;
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final questions = widget.args.questions;
    final question = questions[_index];
    final isLast = _index == questions.length - 1;

    return Scaffold(
      appBar: AppBar(title: Text('Practice: ${widget.args.lessonTitle}')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Unscored practice · ${_index + 1}/${questions.length}',
                style: Theme.of(context).textTheme.labelMedium,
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
                        selected: _selected == i,
                        isCorrectAnswer: i == question.correctOptionIndex,
                        revealResult: _selected != null,
                        onTap: _selected != null ? () {} : () => setState(() => _selected = i),
                      ),
                  ],
                ),
              ),
              PrimaryButton(
                label: isLast ? 'Done' : 'Next',
                onPressed: _selected == null
                    ? null
                    : () {
                        if (isLast) {
                          Navigator.of(context).pop();
                        } else {
                          setState(() {
                            _index++;
                            _selected = null;
                          });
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
