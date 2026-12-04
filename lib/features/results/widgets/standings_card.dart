import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme_context.dart';
import '../view_models/results_view_model.dart';

/// Pass-and-play standings: the headline ("Alex wins!") and one row per
/// player with rank, name and score. Winners get a trophy and a tint.
/// Tapping a row shows that player's summary and answers.
class StandingsCard extends StatelessWidget {
  const StandingsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final selectedIndex = context.select<ResultsViewModel, int>(
      (vm) => vm.selectedIndex,
    );
    final vm = context.read<ResultsViewModel>();
    final colors = context.colors;
    final spacing = context.spacing;
    final headline = vm.headline;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(spacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (headline != null)
              Padding(
                padding: EdgeInsets.only(bottom: spacing.smMd),
                child: Row(
                  children: [
                    Icon(
                      Icons.emoji_events_rounded,
                      color: colors.secondary,
                      size: spacing.xl,
                    ),
                    SizedBox(width: spacing.sm),
                    Expanded(
                      child: Text(
                        headline,
                        key: const ValueKey('results-headline'),
                        style: context.textTheme.titleLarge,
                      ),
                    ),
                  ],
                ),
              ),
            for (final player in vm.standings)
              Padding(
                padding: EdgeInsets.only(top: spacing.xs),
                child: _StandingRow(
                  player: player,
                  selected: player.index == selectedIndex,
                  onTap: () => vm.selectPlayer(player.index),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StandingRow extends StatelessWidget {
  const _StandingRow({
    required this.player,
    required this.selected,
    required this.onTap,
  });

  final PlayerSummary player;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final spacing = context.spacing;
    final textTheme = context.textTheme;
    final radius = BorderRadius.circular(spacing.radiusMd);
    final onTint = player.isWinner
        ? colors.onPrimaryContainer
        : colors.onSurface;

    return Semantics(
      selected: selected,
      label:
          'Rank ${player.rank}, ${player.name}, ${player.score} points'
          '${player.isWinner ? ', winner' : ''}',
      excludeSemantics: true,
      button: true,
      onTap: onTap,
      child: Material(
        color: player.isWinner
            ? colors.primaryContainer
            : colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: selected
              ? BorderSide(color: colors.primary, width: spacing.xs / 2)
              : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: spacing.smMd,
              vertical: spacing.sm,
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: spacing.md,
                  backgroundColor: player.isWinner
                      ? colors.primary
                      : colors.surfaceContainerHigh,
                  foregroundColor: player.isWinner
                      ? colors.onPrimary
                      : colors.onSurface,
                  child: Text(
                    '${player.rank}',
                    style: textTheme.titleSmall?.copyWith(
                      color: player.isWinner
                          ? colors.onPrimary
                          : colors.onSurface,
                    ),
                  ),
                ),
                SizedBox(width: spacing.smMd),
                Expanded(
                  child: Text(
                    player.name,
                    style: textTheme.titleMedium?.copyWith(color: onTint),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (player.isWinner) ...[
                  Icon(
                    Icons.emoji_events_rounded,
                    color: colors.secondary,
                    size: spacing.lg,
                  ),
                  SizedBox(width: spacing.sm),
                ],
                Text(
                  '${player.score} pts',
                  style: textTheme.titleMedium?.copyWith(color: onTint),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
