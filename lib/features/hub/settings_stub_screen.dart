import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/routes.dart';
import '../../data/firebase/firestore_seeder.dart';
import '../../providers/appearance_provider.dart';
import '../../providers/auth_provider.dart';

/// Was a guest-gated "coming soon" stub. Appearance preferences (theme,
/// font, font size) are a learner-controlled, account-independent setting
/// per spec section 14 — guests get full access to them, same as everyone
/// else. Account-related settings, reminders, and Help & Support are not
/// part of this stage (see the redesign roadmap) and aren't shown yet.
class SettingsStubScreen extends StatefulWidget {
  const SettingsStubScreen({super.key});

  @override
  State<SettingsStubScreen> createState() => _SettingsStubScreenState();
}

class _SettingsStubScreenState extends State<SettingsStubScreen> {
  bool _isSeeding = false;

  Future<void> _seedContent() async {
    setState(() => _isSeeding = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await FirestoreSeeder().run();
      messenger.showSnackBar(
        const SnackBar(content: Text('Placeholder content seeded to Firestore.')),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Seeding failed: $e')));
    } finally {
      if (mounted) setState(() => _isSeeding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isGuest = context.watch<AuthProvider>().isGuest;
    final appearance = context.watch<AppearanceProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Appearance', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          _ThemeModeSelector(appearance: appearance),
          const SizedBox(height: 24),
          Text('Font', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          _FontSelector(appearance: appearance),
          const SizedBox(height: 24),
          Text('Text size', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          _FontScaleSelector(appearance: appearance),
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 16),
          Text(
            'Preview',
            style: Theme.of(context).textTheme.labelMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Yoga! Welcome back to Learn Ateso.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.help_outline),
            title: const Text('Help & Support'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).pushNamed(Routes.helpSupport),
          ),
          const SizedBox(height: 24),
          if (isGuest)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Create an account to access reminders and account settings '
                  'in a future update. Appearance settings above work for '
                  'guests too.',
                ),
              ),
            ),
          // Firestore rules only let non-anonymous accounts write content
          // (see firestore.rules), so guests can't seed even in debug mode.
          if (kDebugMode && !isGuest)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: OutlinedButton(
                onPressed: _isSeeding ? null : _seedContent,
                child: Text(_isSeeding ? 'Seeding...' : 'Debug: Seed placeholder content'),
              ),
            ),
        ],
      ),
    );
  }
}

class _ThemeModeSelector extends StatelessWidget {
  const _ThemeModeSelector({required this.appearance});

  final AppearanceProvider appearance;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<ThemeMode>(
      segments: const [
        ButtonSegment(value: ThemeMode.light, label: Text('Light'), icon: Icon(Icons.light_mode_outlined)),
        ButtonSegment(value: ThemeMode.dark, label: Text('Dark'), icon: Icon(Icons.dark_mode_outlined)),
        ButtonSegment(value: ThemeMode.system, label: Text('System'), icon: Icon(Icons.brightness_auto_outlined)),
      ],
      selected: {appearance.themeMode},
      onSelectionChanged: (selection) => appearance.setThemeMode(selection.first),
    );
  }
}

class _FontSelector extends StatelessWidget {
  const _FontSelector({required this.appearance});

  final AppearanceProvider appearance;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final font in AppFont.values)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              font == appearance.font ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              color: font == appearance.font ? Theme.of(context).colorScheme.primary : null,
            ),
            title: Text(font.label),
            subtitle: Text(font.description),
            onTap: () => appearance.setFont(font),
          ),
      ],
    );
  }
}

class _FontScaleSelector extends StatelessWidget {
  const _FontScaleSelector({required this.appearance});

  final AppearanceProvider appearance;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<AppFontScale>(
      segments: [
        for (final scale in AppFontScale.values)
          ButtonSegment(value: scale, label: Text(scale.label)),
      ],
      selected: {appearance.fontScale},
      onSelectionChanged: (selection) => appearance.setFontScale(selection.first),
    );
  }
}
