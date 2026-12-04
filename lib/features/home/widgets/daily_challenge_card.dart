import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';
import '../../../core/widgets/info_pill.dart';
import '../../../data/models/daily_challenge.dart';

/// Eye-catching brand-coloured card for today's daily challenge.
///
/// Shows a "Play now" button, or a completed state once it has been played.
class DailyChallengeCard extends StatelessWidget {
  const DailyChallengeCard({
    super.key,
    required this.challenge,
    required this.onPlay,
  });

  final DailyChallenge challenge;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final spacing = context.spacing;
    final textTheme = context.textTheme;
    final onPrimary = colors.onPrimary;
    final radius = BorderRadius.circular(spacing.radiusLg);
    final done = challenge.isCompleted;

    return Material(
      color: colors.primary,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: done ? null : onPlay,
        child: Stack(
          children: [
            // Decorative trophy peeking out of the top-right corner.
            Positioned(
              top: -spacing.md,
              right: -spacing.md,
              child: ExcludeSemantics(
                child: Icon(
                  Icons.emoji_events_rounded,
                  size: spacing.xl * 4,
                  color: onPrimary.withValues(alpha: 0.12),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(spacing.mdLg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: InfoPill(
                      icon: Icons.bolt_rounded,
                      label: 'DAILY CHALLENGE',
                      color: onPrimary,
                    ),
                  ),
                  SizedBox(height: spacing.smMd),
                  Text(
                    challenge.category,
                    style: textTheme.headlineSmall?.copyWith(color: onPrimary),
                  ),
                  SizedBox(height: spacing.sm),
                  Wrap(
                    spacing: spacing.sm,
                    runSpacing: spacing.sm,
                    children: [
                      InfoPill(
                        icon: Icons.speed_rounded,
                        label: challenge.difficulty.label,
                        color: onPrimary,
                      ),
                      InfoPill(
                        icon: Icons.help_outline_rounded,
                        label: '${challenge.questionCount} questions',
                        color: onPrimary,
                      ),
                    ],
                  ),
                  SizedBox(height: spacing.mdLg),
                  if (done)
                    const _CompletedBanner()
                  else
                    FilledButton.icon(
                      onPressed: onPlay,
                      style: FilledButton.styleFrom(
                        backgroundColor: onPrimary,
                        foregroundColor: colors.primary,
                        // Sit flat on the card: drop the theme's glow.
                        elevation: 0,
                        shadowColor: colors.shadow.withValues(alpha: 0),
                      ),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Play now'),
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

/// Replaces the play button once today's challenge is done.
class _CompletedBanner extends StatelessWidget {
  const _CompletedBanner();

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final onPrimary = context.colors.onPrimary;

    return Row(
      children: [
        Icon(Icons.check_circle_rounded, color: context.quizColors.correct),
        SizedBox(width: spacing.sm),
        Expanded(
          child: Text(
            'Completed! Come back tomorrow for a new one.',
            style: context.textTheme.titleSmall?.copyWith(color: onPrimary),
          ),
        ),
      ],
    );
  }
}
