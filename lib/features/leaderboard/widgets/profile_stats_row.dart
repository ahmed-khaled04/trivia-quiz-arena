import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';
import '../../results/widgets/stat_tile.dart';

/// The player's lifetime stats in a 2x2 grid: games played, total score,
/// accuracy and best streak.
class ProfileStatsRow extends StatelessWidget {
  const ProfileStatsRow({
    super.key,
    required this.gamesPlayed,
    required this.totalScore,
    required this.accuracyPercent,
    required this.bestStreakDays,
  });

  final int gamesPlayed;
  final int totalScore;

  /// Whole percentage, e.g. 72.
  final int accuracyPercent;
  final int bestStreakDays;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final quizColors = context.quizColors;
    final gap = SizedBox(
      width: context.spacing.smMd,
      height: context.spacing.smMd,
    );

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: StatTile(
                icon: Icons.sports_esports_rounded,
                value: '$gamesPlayed',
                label: 'Games played',
                color: colors.primary,
              ),
            ),
            gap,
            Expanded(
              child: StatTile(
                icon: Icons.star_rounded,
                value: '$totalScore',
                label: 'Total score',
                color: colors.secondary,
              ),
            ),
          ],
        ),
        gap,
        Row(
          children: [
            Expanded(
              child: StatTile(
                icon: Icons.track_changes_rounded,
                value: '$accuracyPercent%',
                label: 'Accuracy',
                color: quizColors.correct,
              ),
            ),
            gap,
            Expanded(
              child: StatTile(
                icon: Icons.local_fire_department_rounded,
                value:
                    '$bestStreakDays ${bestStreakDays == 1 ? 'day' : 'days'}',
                label: 'Best streak',
                color: quizColors.timerWarning,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
