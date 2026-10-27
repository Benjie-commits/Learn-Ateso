import 'package:flutter/material.dart';

import '../../routing/route_args.dart';
import 'widgets/audio_play_button.dart';

/// Separate, unscored flashcard-practice mode (product spec section 8).
/// Deliberately has no quiz/scoring UI at all — flipping cards never writes
/// anything to a repository.
class FlashcardPracticeScreen extends StatefulWidget {
  const FlashcardPracticeScreen({super.key, required this.args});

  final FlashcardPracticeArgs args;

  @override
  State<FlashcardPracticeScreen> createState() => _FlashcardPracticeScreenState();
}

class _FlashcardPracticeScreenState extends State<FlashcardPracticeScreen> {
  int _index = 0;
  bool _revealed = false;

  @override
  Widget build(BuildContext context) {
    final vocabulary = widget.args.vocabulary;
    final item = vocabulary[_index];
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text('Flashcards: ${widget.args.lessonTitle}')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Card ${_index + 1} of ${vocabulary.length} · unscored',
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ),
            Expanded(
              child: Center(
                child: GestureDetector(
                  onTap: () => setState(() => _revealed = !_revealed),
                  child: Container(
                    width: 280,
                    height: 180,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: colorScheme.primary.withValues(alpha: 0.4)),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _revealed ? item.translation : item.word,
                          style: Theme.of(context).textTheme.headlineSmall,
                          textAlign: TextAlign.center,
                        ),
                        if (!_revealed) ...[
                          const SizedBox(height: 16),
                          Text(
                            'Tap to reveal',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurface.withValues(alpha: 0.6),
                                ),
                          ),
                        ] else
                          AudioPlayButton(audioRef: item.audioRef),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _index == 0
                          ? null
                          : () => setState(() {
                                _index--;
                                _revealed = false;
                              }),
                      child: const Text('Previous'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _index == vocabulary.length - 1
                          ? () => Navigator.of(context).pop()
                          : () => setState(() {
                                _index++;
                                _revealed = false;
                              }),
                      child: Text(_index == vocabulary.length - 1 ? 'Done' : 'Next'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
