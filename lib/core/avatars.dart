import 'package:flutter/material.dart';

import 'theme/app_theme.dart';

/// Preset learner avatars (product spec section 12: "gallery of original
/// illustrated preset avatars", no photo upload in the first release).
/// No illustrated artwork exists in this project yet — these are simple,
/// accessible, visually distinguishable icon+color combinations built from
/// the approved palette, not a claim that they're the final illustrated
/// set. Swap `icon` for real artwork per ID once it exists; IDs are stable
/// so stored selections won't break.
class AvatarOption {
  const AvatarOption({required this.id, required this.icon, required this.color, required this.label});

  final String id;
  final IconData icon;
  final Color color;
  final String label;
}

const List<AvatarOption> kAvatarOptions = [
  AvatarOption(id: 'sun', icon: Icons.wb_sunny, color: AppPalette.sunshineGold, label: 'Sun'),
  AvatarOption(id: 'leaf', icon: Icons.eco, color: AppPalette.forestGreen, label: 'Leaf'),
  AvatarOption(id: 'path', icon: Icons.terrain, color: AppPalette.terracotta, label: 'Path'),
  AvatarOption(id: 'star', icon: Icons.star, color: AppPalette.sunshineGold, label: 'Star'),
  AvatarOption(id: 'hut', icon: Icons.cottage, color: AppPalette.forestGreen, label: 'Hut'),
  AvatarOption(id: 'drum', icon: Icons.album, color: AppPalette.terracotta, label: 'Drum'),
  AvatarOption(id: 'bird', icon: Icons.flutter_dash, color: AppPalette.forestGreen, label: 'Bird'),
  AvatarOption(id: 'water', icon: Icons.water_drop, color: AppPalette.terracotta, label: 'Water'),
];

AvatarOption avatarById(String id) =>
    kAvatarOptions.firstWhere((a) => a.id == id, orElse: () => kAvatarOptions.first);
