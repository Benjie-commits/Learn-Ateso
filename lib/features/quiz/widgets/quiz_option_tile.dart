import 'package:flutter/material.dart';

class QuizOptionTile extends StatelessWidget {
  const QuizOptionTile({
    super.key,
    required this.label,
    required this.selected,
    required this.isCorrectAnswer,
    required this.revealResult,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool isCorrectAnswer;
  final bool revealResult;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    Color? color;
    Widget? trailing;
    if (revealResult && isCorrectAnswer) {
      color = colorScheme.primary.withValues(alpha: 0.2);
      trailing = Icon(Icons.check_circle, color: colorScheme.primary);
    } else if (revealResult && selected) {
      color = colorScheme.error.withValues(alpha: 0.2);
      trailing = Icon(Icons.cancel, color: colorScheme.error);
    } else if (selected) {
      color = colorScheme.primaryContainer;
    }

    return Card(
      color: color,
      child: ListTile(
        title: Text(label),
        trailing: trailing,
        onTap: onTap,
      ),
    );
  }
}
