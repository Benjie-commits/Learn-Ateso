import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/username_validation.dart';
import '../../../providers/auth_provider.dart';

/// Opens a dialog to change the learner's username (product spec section
/// 12: "changing a username updates the visible name across Profile and the
/// leaderboard without changing the account ID"). Guests have no username to
/// change (they're shown as "Guest"), so this is only wired up for signed-in,
/// non-guest users.
Future<void> showUsernameEditor(BuildContext context, String currentUsername) {
  return showDialog(
    context: context,
    builder: (_) => _UsernameEditorDialog(currentUsername: currentUsername),
  );
}

class _UsernameEditorDialog extends StatefulWidget {
  const _UsernameEditorDialog({required this.currentUsername});

  final String currentUsername;

  @override
  State<_UsernameEditorDialog> createState() => _UsernameEditorDialogState();
}

class _UsernameEditorDialogState extends State<_UsernameEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _controller = TextEditingController(text: widget.currentUsername);
  String? _submitError;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return AlertDialog(
      title: const Text('Change username'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Username',
            helperText: '3-20 characters: letters, numbers, underscores',
          ),
          validator: (v) => validateUsernameShape(v ?? ''),
        ),
      ),
      actions: [
        if (_submitError != null)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Text(
              _submitError!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: auth.isLoading
              ? null
              : () async {
                  if (!_formKey.currentState!.validate()) return;
                  final newName = _controller.text.trim();
                  if (newName == widget.currentUsername) {
                    Navigator.of(context).pop();
                    return;
                  }
                  final success = await context.read<AuthProvider>().changeUsername(newName);
                  if (!context.mounted) return;
                  if (success) {
                    Navigator.of(context).pop();
                  } else {
                    setState(() {
                      _submitError = context.read<AuthProvider>().errorMessage ?? 'Could not change username';
                    });
                  }
                },
          child: auth.isLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Save'),
        ),
      ],
    );
  }
}
