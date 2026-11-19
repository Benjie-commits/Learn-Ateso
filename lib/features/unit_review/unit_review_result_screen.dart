import 'package:flutter/material.dart';

import '../../core/constants/routes.dart';
import '../../core/widgets/primary_button.dart';
import '../../routing/route_args.dart';

class UnitReviewResultScreen extends StatelessWidget {
  const UnitReviewResultScreen({super.key, required this.args});

  final UnitReviewResultArgs args;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Unit review result')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                args.passed ? Icons.military_tech : Icons.refresh,
                size: 72,
                color: args.passed ? colorScheme.tertiary : colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                args.passed
                    ? '${args.unitTitle} review passed!'
                    : 'Not quite — try the ${args.unitTitle} review again',
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text('Score: ${args.correctCount}/${args.totalCount}'),
              const SizedBox(height: 32),
              PrimaryButton(
                label: 'Back to lessons',
                onPressed: () =>
                    Navigator.of(context).popUntil(ModalRoute.withName(Routes.home)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
