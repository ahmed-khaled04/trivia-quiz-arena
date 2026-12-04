import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';

/// "Home" and "Play again" buttons side by side.
class ResultsActions extends StatelessWidget {
  const ResultsActions({
    super.key,
    required this.onPlayAgain,
    required this.onHome,
  });

  final VoidCallback onPlayAgain;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;

    return Row(
      children: [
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
