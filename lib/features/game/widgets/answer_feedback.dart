import 'package:flutter/material.dart';

import '../../../core/game/game_engine.dart';
import '../../../core/theme/theme_context.dart';

/// Result banner shown after a question is resolved ("Correct! +179",
/// "Wrong", "Time's up", "Skipped" plus the right answer) and the button
/// that moves on.
class AnswerFeedback extends StatelessWidget {
  const AnswerFeedback({
    super.key,
    required this.outcome,
    required this.nextLabel,
    required this.onNext,
    this.showCorrectAnswer = true,
  });

  final AnswerOutcome outcome;

  /// False hides the right answer after a miss (Gameplay Preferences).
  final bool showCorrectAnswer;

  /// "Next", "Finish turn" or "See results".
  final String nextLabel;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final quiz = context.quizColors;
    final spacing = context.spacing;
    final textTheme = context.textTheme;

    final (IconData icon, Color color, String title) = switch (outcome) {
      AnswerOutcome(isCorrect: true) => (
        Icons.celebration_rounded,
        quiz.correct,
        'Correct! +${outcome.points}',
      ),
      AnswerOutcome(skipped: true) => (
        Icons.skip_next_rounded,
        colors.secondary,
        'Skipped',
      ),
      AnswerOutcome(timedOut: true) => (
        Icons.timer_off_rounded,
        quiz.wrong,
        "Time's up!",
      ),
      _ => (Icons.cancel_rounded, quiz.wrong, 'Wrong!'),
    };
    final subtitle = outcome.isCorrect
        ? (outcome.streakAfter >= 2
              ? '${outcome.streakAfter} in a row, keep it up!'
              : 'Nice one!')
        : showCorrectAnswer
        ? 'Answer: ${outcome.correctAnswer}'
        : 'Keep going!';

    return Column(
      key: const ValueKey('answer-feedback'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(spacing.radiusMd),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: spacing.md,
                vertical: spacing.smMd,
              ),
              child: Row(
                children: [
                  Icon(icon, color: color, size: spacing.xl),
                  SizedBox(width: spacing.smMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: textTheme.titleMedium?.copyWith(color: color),
                        ),
                        // Capped so the pinned area stays short on small
                        // landscape screens; the option itself is also green.
                        Text(
                          subtitle,
                          style: textTheme.bodyMedium?.copyWith(
                            color: colors.onSurface,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(height: spacing.smMd),
        FilledButton.icon(
          key: const ValueKey('next-button'),
          onPressed: onNext,
          icon: const Icon(Icons.arrow_forward_rounded),
          label: Text(nextLabel),
        ),
      ],
    );
  }
}
