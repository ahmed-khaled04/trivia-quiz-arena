import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme_context.dart';
import '../view_models/game_view_model.dart';

/// Circular countdown with the seconds left in the middle. Turns
/// `quizColors.timerWarning` in the last few seconds.
///
/// It is the only part of the screen that rebuilds on every timer tick.
class CountdownRing extends StatelessWidget {
  const CountdownRing({super.key});

  @override
  Widget build(BuildContext context) {
    final (fraction, seconds, warning) = context.select(
      (GameViewModel vm) =>
          (vm.timeLeftFraction, vm.secondsLeft, vm.isTimeRunningOut),
    );
    final colors = context.colors;
    final spacing = context.spacing;
    final color = warning ? context.quizColors.timerWarning : colors.primary;
    final size = spacing.xl * 2;

    return Semantics(
      label: '$seconds seconds left',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CircularProgressIndicator(
              value: fraction,
              strokeWidth: spacing.sm,
              strokeCap: StrokeCap.round,
              color: color,
              backgroundColor: colors.surfaceContainerHigh,
            ),
            Center(
              child: Text(
                '$seconds',
                key: const ValueKey('countdown-seconds'),
                style: context.textTheme.titleLarge?.copyWith(
                  color: warning ? color : colors.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
