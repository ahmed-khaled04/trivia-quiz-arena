import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';

/// "Copy result", "Home" and "Play again" buttons side by side.
class ResultsActions extends StatelessWidget {
  const ResultsActions({
    super.key,
    required this.onPlayAgain,
    required this.onHome,
    required this.onCopy,
  });

  final VoidCallback onPlayAgain;
  final VoidCallback onHome;

  /// Copies a text summary of the result to the clipboard.
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;

    return Row(
      children: [
        IconButton.outlined(
          onPressed: onCopy,
          tooltip: 'Copy result',
          icon: const Icon(Icons.copy_rounded),
        ),
        SizedBox(width: spacing.smMd),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onHome,
            icon: const Icon(Icons.home_rounded),
            label: const Text('Home'),
          ),
        ),
        SizedBox(width: spacing.smMd),
        Expanded(
          child: FilledButton.icon(
            onPressed: onPlayAgain,
            icon: const Icon(Icons.replay_rounded),
            label: const Text('Play again'),
          ),
        ),
      ],
    );
  }
}
