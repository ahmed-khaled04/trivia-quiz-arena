import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';
import '../../../core/widgets/tinted_icon_badge.dart';

/// Card with the current daily streak, the best streak and a motivating line.
class StreakCard extends StatelessWidget {
  const StreakCard({
    super.key,
    required this.currentDays,
    required this.bestDays,
    required this.message,
  });

  final int currentDays;
  final int bestDays;
  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final spacing = context.spacing;
    final textTheme = context.textTheme;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(spacing.md),
        child: Row(
          children: [
            TintedIconBadge(
              icon: Icons.local_fire_department_rounded,
              color: colors.secondary,
              tintColor: context.quizColors.timerWarning,
              iconSize: spacing.xl,
            ),
            SizedBox(width: spacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$currentDays-day streak', style: textTheme.titleLarge),
                  Text(
                    'Best: $bestDays ${bestDays == 1 ? 'day' : 'days'}',
                    style: textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  SizedBox(height: spacing.xs),
                  Text(
                    message,
                    style: textTheme.titleSmall?.copyWith(
                      color: colors.secondary,
                    ),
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
