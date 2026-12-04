import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';
import '../../../core/widgets/info_pill.dart';
import '../../../data/models/answer_record.dart';
import '../view_models/results_view_model.dart';

/// One reviewed question: its number and outcome, the question text, the
/// player's answer (green when right, red when wrong), the correct answer,
/// the time taken and the points earned.
class AnswerReviewTile extends StatelessWidget {
  const AnswerReviewTile({
    super.key,
    required this.number,
    required this.record,
  });

  /// 1-based question number.
  final int number;
  final AnswerRecord record;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final quizColors = context.quizColors;
    final spacing = context.spacing;
    final textTheme = context.textTheme;
    final status = ReviewStatus.of(record);

    final (statusLabel, statusIcon, statusColor) = switch (status) {
      ReviewStatus.correct => (
        'Correct',
        Icons.check_circle_rounded,
        quizColors.correct,
      ),
      ReviewStatus.wrong => ('Wrong', Icons.cancel_rounded, quizColors.wrong),
      ReviewStatus.skipped => (
        'Skipped',
        Icons.skip_next_rounded,
        colors.onSurfaceVariant,
      ),
      ReviewStatus.timedOut => (
        'Timed out',
        Icons.timer_off_rounded,
        quizColors.timerWarning,
      ),
    };
    final chosen = record.chosenAnswer;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(spacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  'Question $number',
                  style: textTheme.labelLarge?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const Spacer(),
                InfoPill(
                  icon: statusIcon,
                  label: statusLabel,
                  color: statusColor,
                  labelColor: colors.onSurface,
                ),
              ],
            ),
            SizedBox(height: spacing.sm),
            Text(record.question.text, style: textTheme.titleMedium),
            SizedBox(height: spacing.smMd),
            _AnswerLine(
              label: 'Your answer',
              answer: chosen ?? statusLabel,
              icon: chosen == null
                  ? statusIcon
                  : record.isCorrect
                  ? Icons.check_rounded
                  : Icons.close_rounded,
              color: chosen == null
                  ? colors.onSurfaceVariant
                  : record.isCorrect
                  ? quizColors.correct
                  : quizColors.wrong,
            ),
            if (!record.isCorrect) ...[
              SizedBox(height: spacing.xs),
              _AnswerLine(
                label: 'Correct answer',
                answer: record.question.correctAnswer,
                icon: Icons.check_rounded,
                color: quizColors.correct,
              ),
            ],
            SizedBox(height: spacing.smMd),
            Wrap(
              spacing: spacing.sm,
              runSpacing: spacing.sm,
              children: [
                InfoPill(
                  icon: Icons.timer_outlined,
                  label: ResultsViewModel.formatDuration(record.timeTaken),
                  color: colors.onSurfaceVariant,
                  semanticsLabel:
                      'Time ${ResultsViewModel.formatDuration(record.timeTaken)}',
                ),
                InfoPill(
                  icon: Icons.star_rounded,
                  label: '+${record.pointsEarned} pts',
                  color: colors.primary,
                  semanticsLabel: '${record.pointsEarned} points',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// "Label: answer" with a coloured icon and answer text.
class _AnswerLine extends StatelessWidget {
  const _AnswerLine({
    required this.label,
    required this.answer,
    required this.icon,
    required this.color,
  });

  final String label;
  final String answer;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final textTheme = context.textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: spacing.mdLg),
        SizedBox(width: spacing.sm),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$label: ',
                  style: textTheme.bodyMedium?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
                TextSpan(
                  text: answer,
                  // The icon carries the colour; the text stays readable on the card.
                  style: textTheme.titleSmall?.copyWith(
                    color: context.colors.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
