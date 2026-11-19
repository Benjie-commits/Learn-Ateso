import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/avatars.dart';
import '../../core/constants/routes.dart';
import '../../models/app_user.dart';
import '../../models/leaderboard_entry.dart';
import '../../models/user_progress.dart';
import '../../providers/auth_provider.dart';
import '../../providers/leaderboard_provider.dart';
import '../../providers/level_list_provider.dart';
import '../../providers/progress_provider.dart';
import '../../providers/quests_provider.dart';
import 'village_theme.dart';
import 'widgets/avatar_picker.dart';
import 'widgets/username_editor.dart';

/// Decay is derived live from UserProgress.lastActive rather than stored as
/// its own Firestore field (a deliberate simplification vs. the domain
/// model's VILLAGE.decayState) — it needs no extra write path, and
/// "restoring as the user resumes activity" (SRS 3.3) falls out for free
/// the moment lastActive updates on their next lesson completion.
class _Decay {
  const _Decay(this.opacity, this.message, this.color, {this.overgrown = false});

  final double opacity;
  final String message;
  final Color color;
  final bool overgrown;
}

_Decay _decayFor(int daysSinceActive, ColorScheme colorScheme) {
  if (daysSinceActive >= 7) {
    return _Decay(
      0.35,
      'Your village has become overgrown from inactivity. Complete a lesson to restore it!',
      colorScheme.tertiary,
      overgrown: true,
    );
  }
  if (daysSinceActive >= 3) {
    return _Decay(
      0.65,
      'Your village is starting to fade — come back and keep learning!',
      colorScheme.secondary,
    );
  }
  return _Decay(1.0, 'Your village is thriving!', colorScheme.primary);
}

class VillageView extends StatelessWidget {
  const VillageView({super.key});

  @override
  Widget build(BuildContext context) {
    final levelProvider = context.watch<LevelListProvider>();
    final progress = context.watch<ProgressProvider>().progress;
    final leaderboard = context.watch<LeaderboardProvider>().entries;
    final user = context.watch<AuthProvider>().user;
    final currentUserId = user?.id;
    final quests = context.watch<QuestsProvider>().quests;
    final completedQuests = quests.where((q) => q.completed).length;

    final completedLevels = levelProvider.levelViewModels.where((vm) => vm.isComplete).toList()
      ..sort((a, b) => a.level.order.compareTo(b.level.order));

    final daysSinceActive = DateTime.now().difference(progress.lastActive).inDays;
    final decay = _decayFor(daysSinceActive, Theme.of(context).colorScheme);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (user != null) _IdentityHeader(user: user, progress: progress),
          const SizedBox(height: 24),
          Text('Your Village', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 4),
          Row(
            children: [
              if (decay.overgrown) Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Icon(Icons.eco, size: 18, color: decay.color),
              ),
              Expanded(
                child: Text(decay.message, style: TextStyle(color: decay.color)),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (completedLevels.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: Text(
                  'Complete a level to add your first structure!',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else
            Wrap(
              spacing: 20,
              runSpacing: 20,
              children: [
                for (final vm in completedLevels)
                  _StructureTile(levelOrder: vm.level.order, levelName: vm.level.name, opacity: decay.opacity),
              ],
            ),
          const SizedBox(height: 32),
          Card(
            child: ListTile(
              leading: const Icon(Icons.flag_outlined),
              title: const Text('Weekly Quests'),
              subtitle: Text(
                quests.isEmpty
                    ? 'Loading this week\'s challenges…'
                    : '$completedQuests/${quests.length} complete this week',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).pushNamed(Routes.quests),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.leaderboard_outlined, color: Theme.of(context).colorScheme.outline),
                      const SizedBox(width: 12),
                      Text('Leaderboard', style: Theme.of(context).textTheme.titleMedium),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (leaderboard.isEmpty)
                    const Text('Complete a lesson to join the leaderboard!')
                  else
                    for (var i = 0; i < leaderboard.length; i++)
                      _LeaderboardRow(
                        rank: i + 1,
                        entry: leaderboard[i],
                        isCurrentUser: leaderboard[i].userId == currentUserId,
                      ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  const _LeaderboardRow({
    required this.rank,
    required this.entry,
    required this.isCurrentUser,
  });

  final int rank;
  final LeaderboardEntry entry;
  final bool isCurrentUser;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontWeight: isCurrentUser ? FontWeight.bold : FontWeight.normal,
      color: isCurrentUser ? Theme.of(context).colorScheme.primary : null,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(width: 24, child: Text('$rank', style: style)),
          Expanded(
            child: Text(
              isCurrentUser ? '${entry.name} (You)' : entry.name,
              style: style,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text('${entry.points} pts', style: style),
        ],
      ),
    );
  }
}

class _IdentityHeader extends StatelessWidget {
  const _IdentityHeader({required this.user, required this.progress});

  final AppUser user;
  final UserProgress progress;

  @override
  Widget build(BuildContext context) {
    final avatar = avatarById(user.avatarId);
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        GestureDetector(
          onTap: () => showAvatarPicker(context),
          child: Stack(
            children: [
              CircleAvatar(
                radius: 34,
                backgroundColor: avatar.color.withValues(alpha: 0.18),
                child: Icon(avatar.icon, color: avatar.color, size: 32),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: colorScheme.secondary,
                    shape: BoxShape.circle,
                    border: Border.all(color: Theme.of(context).scaffoldBackgroundColor, width: 2),
                  ),
                  child: Icon(Icons.edit, size: 12, color: colorScheme.onSecondary),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (user.isGuest)
                Text('Guest', style: Theme.of(context).textTheme.titleLarge)
              else
                InkWell(
                  onTap: () => showUsernameEditor(context, user.name),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(user.name, style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(width: 6),
                      Icon(Icons.edit, size: 16, color: colorScheme.outline),
                    ],
                  ),
                ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.local_fire_department, size: 18, color: colorScheme.tertiary),
                  const SizedBox(width: 4),
                  Text('${progress.streakDays} day streak'),
                  const SizedBox(width: 16),
                  Icon(Icons.star, size: 18, color: colorScheme.secondary),
                  const SizedBox(width: 4),
                  Text('${progress.points} pts'),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StructureTile extends StatelessWidget {
  const _StructureTile({required this.levelOrder, required this.levelName, required this.opacity});

  final int levelOrder;
  final String levelName;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final theme = themeForLevelOrder(levelOrder);
    return SizedBox(
      width: 90,
      child: Opacity(
        opacity: opacity,
        child: Column(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: theme.color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(theme.structureIcon, size: 36, color: theme.color),
            ),
            const SizedBox(height: 6),
            Text(
              theme.structureLabel,
              style: Theme.of(context).textTheme.labelMedium,
              textAlign: TextAlign.center,
            ),
            Text(
              levelName,
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
