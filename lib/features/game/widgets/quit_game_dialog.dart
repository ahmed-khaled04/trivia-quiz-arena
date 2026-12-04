import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';

/// Asks "Quit game?"; resolves to true when the player confirms.
///
/// The countdown keeps running while the dialog is open (no free thinking
/// time).
Future<bool> showQuitGameDialog(BuildContext context) async {
  final quit = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Quit game?'),
      content: const Text(
        'Your progress in this game will be lost and it will not be saved.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Keep playing'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: TextButton.styleFrom(foregroundColor: context.colors.error),
          child: const Text('Quit'),
        ),
      ],
    ),
  );
  return quit ?? false;
}
