import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/routes.dart';
import '../../models/weekly_quest.dart';
import '../../providers/quests_provider.dart';
import 'quest_templates.dart';

/// This is the former "Games" tab's replacement destination (nav rename,
/// see home_shell.dart) — a proper "daily quests + weekly cultural
/// challenge" redesign is a later stage (see the redesign roadmap plan).
/// For now, Word Match keeps the reachability it had as its own "Games" tab
/// via the mini-game card below, since nothing else links to it anymore.
class QuestsScreen extends StatelessWidget {
  const QuestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final quests = context.watch<QuestsProvider>().quests;

    return Scaffold(
      appBar: AppBar(title: const Text('Quests')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Weekly quests', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (quests.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            )
          else
            for (final quest in quests)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _QuestCard(quest: quest),
              ),
          const SizedBox(height: 16),
          Text('Mini-games', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.extension_outlined, size: 36),
              title: const Text('Word Match'),
              subtitle: const Text('Match Ateso words to their translations'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).pushNamed(Routes.wordMatchGame),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuestCard extends StatelessWidget {
  const _QuestCard({required this.quest});

  final WeeklyQuest quest;

  @override
  Widget build(BuildContext context) {
    final progress = (quest.progressValue / quest.targetValue).clamp(0.0, 1.0);
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  quest.completed ? Icons.check_circle : Icons.flag_outlined,
                  color: quest.completed ? colorScheme.primary : colorScheme.outline,
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(quest.description)),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                color: quest.completed ? colorScheme.primary : null,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              quest.completed
                  ? 'Completed! +$questCompletionBonus bonus points'
                  : '${quest.progressValue}/${quest.targetValue}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
