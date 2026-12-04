import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme_context.dart';
import '../../game/view_models/game_view_model.dart';
import '../view_models/game_setup_view_model.dart';

/// Sticky "Start game" button. Disabled (with the reason shown above it)
/// while the setup is invalid; shows a spinner while the game loads.
class StartGameBar extends StatelessWidget {
  const StartGameBar({super.key, required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final error = context.select<GameSetupViewModel, String?>(
      (vm) => vm.validationError,
    );
    final isLoading = context.select<GameViewModel, bool>((g) => g.isLoading);
    final colors = context.colors;
    final spacing = context.spacing;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        spacing.mdLg,
        spacing.sm,
        spacing.mdLg,
        spacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (error != null) ...[
            Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: spacing.mdLg,
                  color: colors.onSurfaceVariant,
                ),
                SizedBox(width: spacing.sm),
                Expanded(
                  child: Text(
                    error,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: spacing.sm),
          ],
          FilledButton.icon(
            onPressed: error == null && !isLoading ? onStart : null,
            style: isLoading
                // Keep the brand colours so the spinner stays visible.
                ? FilledButton.styleFrom(
                    disabledBackgroundColor: colors.primary,
                    disabledForegroundColor: colors.onPrimary,
                  )
                : null,
            icon: isLoading
                ? SizedBox.square(
                    dimension: spacing.lg,
                    child: CircularProgressIndicator(
                      color: colors.onPrimary,
                      strokeWidth: spacing.xs * 0.75,
                      semanticsLabel: 'Loading',
                    ),
                  )
                : const Icon(Icons.play_arrow_rounded),
            label: const Text('Start game'),
          ),
        ],
      ),
    );
  }
}
