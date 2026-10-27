import 'package:flutter/material.dart';

import '../../core/widgets/report_issue_button.dart';

/// Help & Support (product spec section 14): explains app use and makes
/// content-issue reporting reachable from Settings too, not just from
/// inside a lesson — and works the same for guests as for signed-in
/// learners, matching `ReportIssueButton`'s own guest support.
class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Help & Support')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          _HelpSection(
            title: 'Lessons',
            body: 'Each unit groups a few related lessons. Tap a lesson on '
                'the trail to open it — you\'ll see its new vocabulary, an '
                'optional flashcard review, a short grammar note, a quiz, a '
                'sentence-building exercise, and a short conversation. '
                'Passing the quiz at 80% or higher completes the lesson and '
                'unlocks the next one. You can replay any lesson — including '
                'ones you\'ve already passed — as many times as you like.',
          ),
          _HelpSection(
            title: 'Placement tests',
            body: 'If a level is locked, you can take its skip test instead '
                'of working through every earlier lesson. Scoring 80% or '
                'higher unlocks that level directly. A failed attempt '
                'leaves the level locked — your existing progress is never '
                'affected.',
          ),
          _HelpSection(
            title: 'Downloads',
            body: 'Download a level from the Downloads tab to use its '
                'lessons without an internet connection. Removing a '
                'download only deletes the offline copy — your progress, '
                'points, and streak are never affected.',
          ),
          _HelpSection(
            title: 'Progress, points, and streaks',
            body: 'Passing a lesson or a weekly quest earns points, shown on '
                'the Lessons tab and your Profile. Completing at least one '
                'lesson each day keeps your streak going, whether you pass '
                'it or not. Your Profile shows your village, leaderboard '
                'position, and weekly quests.',
          ),
          _HelpSection(
            title: 'Settings',
            body: 'Choose a light, dark, or system theme, pick one of four '
                'fonts, and adjust text size — all of this works for guests '
                'too. These preferences are saved on this device.',
          ),
          _HelpSection(
            title: 'Content gaps',
            body: 'Learn Ateso only ever shows real, verified Ateso '
                'vocabulary and content. Where something hasn\'t been '
                'written or reviewed yet — a grammar note, a dialogue, a '
                'unit\'s lessons — the app says so plainly instead of '
                'guessing or inventing it.',
          ),
          SizedBox(height: 8),
          _ReportCard(),
        ],
      ),
    );
  }
}

class _HelpSection extends StatelessWidget {
  const _HelpSection({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(body),
        ],
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Found a problem?', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  const Text(
                    'Report a translation error, incorrect answer, or '
                    'unclear explanation — no account needed.',
                  ),
                ],
              ),
            ),
            const ReportIssueButton(contentId: 'help_support_general'),
          ],
        ),
      ),
    );
  }
}
