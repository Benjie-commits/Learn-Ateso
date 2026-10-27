import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/avatars.dart';
import '../../../providers/auth_provider.dart';

/// Opens the avatar gallery as a bottom sheet (product spec section 12:
/// "learners may change avatars at any time"). Picking an avatar submits
/// immediately — no separate confirm step, matching how other one-tap
/// preference pickers in this app behave (see Settings' theme/font
/// selectors).
Future<void> showAvatarPicker(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    builder: (_) => const _AvatarPickerSheet(),
  );
}

class _AvatarPickerSheet extends StatelessWidget {
  const _AvatarPickerSheet();

  @override
  Widget build(BuildContext context) {
    final current = context.watch<AuthProvider>().user?.avatarId;
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Choose an avatar', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              for (final avatar in kAvatarOptions)
                Semantics(
                  label: avatar.label,
                  selected: avatar.id == current,
                  button: true,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(40),
                    onTap: () {
                      context.read<AuthProvider>().changeAvatar(avatar.id);
                      Navigator.of(context).pop();
                    },
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: avatar.color.withValues(alpha: 0.18),
                        border: avatar.id == current
                            ? Border.all(color: colorScheme.primary, width: 3)
                            : null,
                      ),
                      child: Icon(avatar.icon, color: avatar.color, size: 30),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
