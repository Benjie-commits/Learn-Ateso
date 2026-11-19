import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/pathway.dart';
import '../../providers/level_list_provider.dart';

/// Everyday/Healthcare pathway structure (product spec). Both pathways
/// unlock on passing Unit 8's review. Neither has lesson content yet — no
/// Everyday/Healthcare source material exists in this repo — so an
/// unlocked pathway shows an honest content-gap message instead of
/// inventing lessons, the same way an empty curriculum unit already does.
class PathwaysScreen extends StatelessWidget {
  const PathwaysScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final levelProvider = context.watch<LevelListProvider>();
    final unlocked = isPathwayUnlocked(levelProvider.unitProgress(kUnlockUnitId)?.reviewPassed);

    return Scaffold(
      appBar: AppBar(title: const Text('Pathways')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            unlocked
                ? 'Unit 8 review passed — pathways are unlocked.'
                : 'Pathways unlock once you pass the Unit 8 review.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          for (final pathway in kPathways)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  leading: Icon(unlocked ? Icons.lock_open : Icons.lock_outline),
                  title: Text(pathway.title),
                  subtitle: Text(
                    unlocked
                        ? 'No lessons yet for this pathway — content gap, not hidden on purpose.'
                        : pathway.description,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
