import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';
import '../../../core/widgets/info_pill.dart';
import '../../../data/models/question.dart';

/// Brand-coloured card with the category and difficulty pills and the
/// question text. Long questions wrap (the screen scrolls around it).
class QuestionCard extends StatelessWidget {
  const QuestionCard({super.key, required this.question});

  final Question question;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final spacing = context.spacing;
    final onPrimary = colors.onPrimary;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.primary,
        borderRadius: BorderRadius.circular(spacing.radiusLg),
      ),
      child: Padding(
        padding: EdgeInsets.all(spacing.mdLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: spacing.sm,
              runSpacing: spacing.sm,
              children: [
                InfoPill(
                  icon: Icons.category_rounded,
                  label: question.category,
                  color: onPrimary,
                ),
                InfoPill(
                  icon: Icons.speed_rounded,
                  label: question.difficulty.label,
                  color: onPrimary,
                ),
              ],
            ),
            SizedBox(height: spacing.md),
            Text(
              question.text,
              key: const ValueKey('question-text'),
              style: context.textTheme.titleLarge?.copyWith(color: onPrimary),
            ),
          ],
        ),
      ),
    );
  }
}
