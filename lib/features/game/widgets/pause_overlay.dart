import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme_context.dart';
import '../view_models/game_view_model.dart';

/// Shown instead of the question while the game is paused, so the player
/// cannot read the question with the timer stopped.
class PauseOverlay extends StatelessWidget {
  const PauseOverlay({super.key, required this.onQuit});

  /// Quit button: should confirm before quitting.
  final VoidCallback onQuit;

  @override
  Widget build(BuildContext context) {
    final secondsLeft = context.select((GameViewModel vm) => vm.secondsLeft);
    final vm = context.read<GameViewModel>();
    final spacing = context.spacing;
    final colors = context.colors;
    final textTheme = context.textTheme;

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(spacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: spacing.xl * 1.5,
              backgroundColor: colors.primaryContainer,
              child: Icon(
                Icons.pause_rounded,
                size: spacing.xl * 1.5,
                color: colors.onPrimaryContainer,
              ),
            ),
            SizedBox(height: spacing.lg),
            Text('Game paused', style: textTheme.headlineSmall),
            SizedBox(height: spacing.sm),
            Text(
              '$secondsLeft ${secondsLeft == 1 ? 'second' : 'seconds'} left '
              'on this question.',
              style: textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: spacing.xl),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: spacing.xl * 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton.icon(
                    onPressed: vm.resume,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Resume'),
                  ),
                  SizedBox(height: spacing.sm),
                  OutlinedButton.icon(
                    onPressed: onQuit,
                    icon: const Icon(Icons.close_rounded),
                    label: const Text('Quit game'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
