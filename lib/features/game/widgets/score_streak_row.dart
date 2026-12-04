import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme_context.dart';
import '../../../core/widgets/info_pill.dart';
import '../view_models/game_view_model.dart';
import 'countdown_ring.dart';

/// Current score and streak pills, with the [CountdownRing] on the right.
class ScoreStreakRow extends StatelessWidget {
  const ScoreStreakRow({super.key});

  /// Streak length from which the flame appears.
  static const flameStreak = 2;

  @override
  Widget build(BuildContext context) {
    final (score, streak) = context.select(
      (GameViewModel vm) => (vm.currentScore, vm.currentStreak),
    );
    final colors = context.colors;
    final spacing = context.spacing;
    final onFire = streak >= flameStreak;

    return Row(
      children: [
        Expanded(
          child: Wrap(
            spacing: spacing.sm,
            runSpacing: spacing.sm,
            children: [
              InfoPill(
                key: const ValueKey('score-pill'),
                icon: Icons.star_rounded,
                label: '$score pts',
                color: colors.primary,
                labelColor: colors.onSurface,
                textStyle: context.textTheme.titleSmall,
                semanticsLabel: 'Score $score points',
              ),
              InfoPill(
                icon: onFire
                    ? Icons.local_fire_department_rounded
                    : Icons.bolt_rounded,
                label: onFire ? '$streak streak' : 'Streak $streak',
                color: onFire ? colors.secondary : colors.onSurfaceVariant,
                textStyle: context.textTheme.titleSmall,
                semanticsLabel: 'Streak $streak',
              ),
            ],
          ),
        ),
        SizedBox(width: spacing.smMd),
        const CountdownRing(),
      ],
    );
  }
}
