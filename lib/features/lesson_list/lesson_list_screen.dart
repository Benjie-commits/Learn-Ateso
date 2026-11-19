import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/routes.dart';
import '../../core/widgets/puzzle_image_reveal.dart';
import '../../providers/auth_provider.dart';
import '../../providers/level_list_provider.dart';
import '../../providers/progress_provider.dart';
import '../../models/unit_progress.dart';
import '../../providers/quests_provider.dart';
import '../../routing/route_args.dart';
import '../village/village_theme.dart';
import 'unit_lesson_grouping.dart';
import 'widgets/lesson_trail.dart';

class LessonListScreen extends StatefulWidget {
  const LessonListScreen({super.key});

  @override
  State<LessonListScreen> createState() => _LessonListScreenState();
}

class _LessonListScreenState extends State<LessonListScreen> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Deferred to after this build completes: LevelListProvider.loadForUser
    // calls notifyListeners() synchronously on its first line, and calling
    // that while this element is still mounting trips Flutter's "setState()
    // called during build" assertion.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final userId = context.read<AuthProvider>().user?.id;
      if (userId != null) {
        context.read<LevelListProvider>().loadForUser(userId);
        context.read<ProgressProvider>().watchUser(userId);
        context.read<QuestsProvider>().watchUser(userId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final levelProvider = context.watch<LevelListProvider>();
    final progress = context.watch<ProgressProvider>().progress;

    final lockedLevels = levelProvider.levelViewModels.where((vm) => vm.locked).toList()
      ..sort((a, b) => a.level.order.compareTo(b.level.order));
    final unlockedLevels = levelProvider.levelViewModels.where((vm) => !vm.locked).toList()
      ..sort((a, b) => a.level.order.compareTo(b.level.order));

    final unitGroups = groupLessonsByUnit(
      levelViewModels: levelProvider.levelViewModels,
      lessonsByLevel: levelProvider.lessonsByLevel,
    );
    // The first unit with an unlocked, not-yet-completed lesson is where the
    // learner would naturally pick up — expand it by default so they land on
    // the trail they're actually working through, not a wall of collapsed
    // cards. Every other unit starts collapsed (spec: "compact, expandable
    // ... so learners can understand the course structure without
    // navigating an excessively long or confusing screen").
    final defaultOpenUnitId = unitGroups
        .firstWhere(
          (g) => g.rows.any((r) => !r.completed && !r.locked),
          orElse: () => unitGroups.first,
        )
        .unit
        .id;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Lessons'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              child: Row(
                children: [
                  Icon(Icons.local_fire_department, color: colorScheme.tertiary),
                  const SizedBox(width: 4),
                  Text('${progress.streakDays}'),
                  const SizedBox(width: 12),
                  Icon(Icons.star, color: colorScheme.secondary),
                  const SizedBox(width: 4),
                  Text('${progress.points}'),
                ],
              ),
            ),
          ),
        ],
      ),
      body: levelProvider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                if (lockedLevels.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.only(left: 4, right: 4, bottom: 8),
                    child: Text(
                      'Placement tests',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  for (final vm in lockedLevels)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          leading: const Icon(Icons.lock),
                          title: Text(vm.level.name),
                          subtitle: const Text('Locked — take the skip test to unlock'),
                          trailing: TextButton(
                            onPressed: () => Navigator.of(context).pushNamed(
                              Routes.skipTest,
                              arguments: SkipTestArgs(levelId: vm.level.id, levelName: vm.level.name),
                            ),
                            child: const Text('Skip test'),
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                ],
                if (unlockedLevels.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.only(left: 4, right: 4, bottom: 8),
                    child: Text(
                      'Level puzzles',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  SizedBox(
                    height: 92,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      itemCount: unlockedLevels.length,
                      separatorBuilder: (context, index) => const SizedBox(width: 12),
                      itemBuilder: (context, index) {
                        final vm = unlockedLevels[index];
                        final theme = themeForLevelOrder(vm.level.order);
                        return SizedBox(
                          width: 72,
                          child: Column(
                            children: [
                              PuzzleImageReveal(
                                totalPieces: vm.level.puzzle.totalPieces,
                                revealedPositions: vm.revealedPuzzlePositions,
                                icon: theme.puzzleIcon,
                                color: theme.color,
                                size: 48,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${vm.revealedPuzzlePieces}/${vm.level.puzzle.totalPieces}',
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      leading: const Icon(Icons.explore_outlined),
                      title: const Text('Pathways'),
                      subtitle: const Text('Everyday & Healthcare Ateso — unlocks after Unit 8'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).pushNamed(Routes.pathways),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 4, right: 4, bottom: 8),
                  child: Text(
                    'Beginner units',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                for (var i = 0; i < unitGroups.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _UnitCard(
                      group: unitGroups[i],
                      initiallyExpanded: unitGroups[i].unit.id == defaultOpenUnitId,
                      unitProgress: levelProvider.unitProgress(unitGroups[i].unit.id),
                      nextUnitLabel: i + 1 < unitGroups.length
                          ? 'Unit ${unitGroups[i + 1].unit.order} — ${unitGroups[i + 1].unit.title}'
                          : null,
                    ),
                  ),
                const SizedBox(height: 24),
              ],
            ),
    );
  }
}

class _UnitCard extends StatelessWidget {
  const _UnitCard({
    required this.group,
    required this.initiallyExpanded,
    required this.unitProgress,
    this.nextUnitLabel,
  });

  final UnitGroup group;
  final bool initiallyExpanded;
  final UnitProgress? unitProgress;
  final String? nextUnitLabel;

  @override
  Widget build(BuildContext context) {
    final completedCount = group.rows.where((r) => r.completed).length;
    final progressFraction = group.rows.isEmpty ? 0.0 : completedCount / group.rows.length;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        expansionAnimationStyle:
            MediaQuery.disableAnimationsOf(context) ? AnimationStyle.noAnimation : null,
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.3),
          child: Text('${group.unit.order}'),
        ),
        title: Text('Unit ${group.unit.order} — ${group.unit.title}'),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              group.rows.isEmpty
                  ? 'No lessons yet — content gap, not hidden on purpose.'
                  : '$completedCount of ${group.rows.length} lessons · ${group.unit.description}',
            ),
            if (group.rows.isNotEmpty) ...[
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progressFraction,
                  minHeight: 6,
                  semanticsLabel: 'Unit progress',
                  semanticsValue: '$completedCount of ${group.rows.length} lessons',
                ),
              ),
            ],
          ],
        ),
        children: [
          if (group.rows.isEmpty)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(
                'This unit has no dedicated lesson in the current content yet. '
                'Reported as a content gap rather than filled with invented material.',
              ),
            )
          else
            LessonTrail(
              rows: group.rows,
              unitId: group.unit.id,
              unitTitle: group.unit.title,
              reviewPassed: unitProgress?.reviewPassed ?? false,
              nextUnitLabel: nextUnitLabel,
            ),
        ],
      ),
    );
  }
}
