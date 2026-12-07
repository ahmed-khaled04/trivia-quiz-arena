import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme_context.dart';
import '../../../core/widgets/info_pill.dart';
import '../view_models/game_view_model.dart';

/// Close button, "Question 3 of 10" with a progress bar, in pass-and-play
/// the current player's name, and a pause / resume button.
class GameTopBar extends StatelessWidget {
  const GameTopBar({super.key, required this.onClose, this.trailing});

  /// Called by the close (X) button; should confirm before quitting.
  final VoidCallback onClose;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final (number, total, player, isPaused, canPause) = context.select(
      (GameViewModel vm) => (
        vm.questionNumber,
        vm.totalQuestions,
        vm.isPassAndPlay ? vm.currentPlayerName : null,
        vm.isPaused,
        vm.canPause,
      ),
    );
    final vm = context.read<GameViewModel>();
    final colors = context.colors;
    final spacing = context.spacing;
    final textTheme = context.textTheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        spacing.sm,
        spacing.sm,
        spacing.sm,
        spacing.xs,
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onClose,
            tooltip: 'Quit game',
            icon: const Icon(Icons.close_rounded),
          ),
          SizedBox(width: spacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Question $number of $total',
                  style: textTheme.titleSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: spacing.xs),
                ClipRRect(
                  borderRadius: BorderRadius.circular(spacing.radiusSm),
                  child: LinearProgressIndicator(
                    value: total == 0 ? 0 : number / total,
                    minHeight: spacing.sm,
                    semanticsLabel: 'Question $number of $total',
                  ),
                ),
              ],
            ),
          ),
          if (player != null) ...[
            SizedBox(width: spacing.smMd),
            // Long names ellipsize instead of squeezing the progress bar.
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: spacing.xl * 4),
              child: InfoPill(
                icon: Icons.person_rounded,
                label: player,
                color: colors.primary,
                labelColor: colors.onSurface,
                semanticsLabel: "$player's turn",
              ),
            ),
          ],
          SizedBox(width: spacing.xs),
          // Disabled while the answer feedback is showing.
          IconButton(
            onPressed: isPaused ? vm.resume : (canPause ? vm.pause : null),
            tooltip: isPaused ? 'Resume' : 'Pause',
            icon: Icon(
              isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
