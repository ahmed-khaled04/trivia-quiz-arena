import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme_context.dart';
import '../../../core/widgets/info_pill.dart';
import '../view_models/results_view_model.dart';
import 'stat_tile.dart';

/// Final score of the selected player, the game's category, difficulty and
/// mode, and a 2x2 grid of stats (correct, accuracy, best streak, time).
class ResultsSummaryCard extends StatelessWidget {
  const ResultsSummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    // Rebuilds only when another player is selected.
    context.select<ResultsViewModel, int>((vm) => vm.selectedIndex);
    final vm = context.read<ResultsViewModel>();
    final player = vm.selected;
    if (player == null) return const SizedBox.shrink();

    final config = vm.config;
    final colors = context.colors;
    final quizColors = context.quizColors;
    final spacing = context.spacing;
    final textTheme = context.textTheme;
    final gap = SizedBox(width: spacing.smMd, height: spacing.smMd);

    return Card(
      child: Padding(
        padding: EdgeInsets.all(spacing.mdLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              vm.hasStandings ? "${player.name}'s score" : 'Final score',
              textAlign: TextAlign.center,
              style: textTheme.titleMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            Semantics(
              label: '${player.score} points',
              excludeSemantics: true,
              child: Text(
                '${player.score}',
                key: const ValueKey('results-score'),
                textAlign: TextAlign.center,
                style: textTheme.displayMedium?.copyWith(color: colors.primary),
              ),
            ),
            Text(
              'points',
              textAlign: TextAlign.center,
              style: textTheme.labelLarge?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            SizedBox(height: spacing.md),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: spacing.sm,
              runSpacing: spacing.sm,
              children: [
                InfoPill(
                  icon: Icons.category_rounded,
                  label: config.categoryName,
                  color: colors.primary,
                  labelColor: colors.onSurface,
                ),
                InfoPill(
                  icon: Icons.speed_rounded,
                  label: config.difficulty.label,
                  color: colors.secondary,
                  labelColor: colors.onSurface,
                ),
                InfoPill(
                  icon: Icons.sports_esports_rounded,
                  label: config.mode.label,
                  color: colors.onSurfaceVariant,
                  labelColor: colors.onSurface,
                ),
              ],
            ),
            SizedBox(height: spacing.mdLg),
            Row(
              children: [
                Expanded(
                  child: StatTile(
                    icon: Icons.check_circle_rounded,
                    value: '${player.correctCount}/${player.totalQuestions}',
                    label: 'Correct',
                    color: quizColors.correct,
                  ),
                ),
                gap,
                Expanded(
                  child: StatTile(
                    icon: Icons.track_changes_rounded,
                    value: '${player.accuracyPercent}%',
                    label: 'Accuracy',
                    color: colors.primary,
                  ),
                ),
              ],
            ),
            gap,
            Row(
              children: [
                Expanded(
                  child: StatTile(
                    icon: Icons.local_fire_department_rounded,
                    value: '${player.bestStreak}',
                    label: 'Best streak',
                    color: colors.secondary,
                  ),
                ),
                gap,
                Expanded(
                  child: StatTile(
                    icon: Icons.timer_rounded,
                    value: ResultsViewModel.formatDuration(player.totalTime),
                    label: 'Total time',
                    color: quizColors.timerWarning,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
