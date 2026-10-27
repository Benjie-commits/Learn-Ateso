import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/format_bytes.dart';
import '../../models/level.dart';
import '../../providers/downloads_provider.dart';
import '../../providers/level_list_provider.dart';

class DownloadsView extends StatefulWidget {
  const DownloadsView({super.key});

  @override
  State<DownloadsView> createState() => _DownloadsViewState();
}

class _DownloadsViewState extends State<DownloadsView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DownloadsProvider>().load();
    });
  }

  Future<void> _download(Level level) async {
    try {
      await context.read<DownloadsProvider>().downloadLevel(level);
      if (!mounted) return;
      final downloads = context.read<DownloadsProvider>();
      if (downloads.didFail(level.id)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${level.name} could not be verified. Try downloading again.')),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not download ${level.name}. Check your connection and try again.')),
      );
    }
  }

  Future<void> _confirmRemove(Level level, int? sizeBytes) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Remove ${level.name}?'),
        content: Text(
          'This only removes the downloaded copy${sizeBytes != null ? ' (${formatBytesFriendly(sizeBytes)})' : ''} '
          'from this device. Your progress, points, and streak are not affected, '
          'and you can download it again anytime.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await context.read<DownloadsProvider>().removeDownload(level.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final levels = context.watch<LevelListProvider>().levelViewModels.map((vm) => vm.level).toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    final downloads = context.watch<DownloadsProvider>();
    final colorScheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(Icons.sd_storage_outlined, color: colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        downloads.downloadedLevelIds.isEmpty
                            ? 'No downloads yet'
                            : 'Downloaded: ${formatBytesFriendly(downloads.totalSizeBytes)}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const Text('Estimated — based on this device\'s saved copies.'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Text('Download a level to access its lessons without an internet connection.'),
        ),
        for (final level in levels)
          Card(
            child: ListTile(
              leading: Icon(
                downloads.didFail(level.id)
                    ? Icons.error_outline
                    : downloads.downloadedLevelIds.contains(level.id)
                        ? Icons.offline_pin_outlined
                        : Icons.download_outlined,
                color: downloads.didFail(level.id) ? colorScheme.error : null,
              ),
              title: Text(level.name),
              subtitle: Text(
                downloads.didFail(level.id)
                    ? 'Needs repair — tap download to try again'
                    : downloads.downloadedLevelIds.contains(level.id)
                        ? 'Available offline'
                            '${downloads.sizeBytesFor(level.id) != null ? ' · ${formatBytesFriendly(downloads.sizeBytesFor(level.id)!)}' : ''}'
                        : 'Not downloaded',
              ),
              trailing: downloads.isDownloading(level.id)
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          tooltip: 'Cancel download',
                          onPressed: () => context.read<DownloadsProvider>().cancelDownload(level.id),
                        ),
                      ],
                    )
                  : downloads.downloadedLevelIds.contains(level.id)
                      ? IconButton(
                          icon: const Icon(Icons.delete_outline),
                          tooltip: 'Remove download',
                          onPressed: () => _confirmRemove(level, downloads.sizeBytesFor(level.id)),
                        )
                      : IconButton(
                          icon: const Icon(Icons.download_outlined),
                          tooltip: 'Download for offline use',
                          onPressed: () => _download(level),
                        ),
            ),
          ),
      ],
    );
  }
}
