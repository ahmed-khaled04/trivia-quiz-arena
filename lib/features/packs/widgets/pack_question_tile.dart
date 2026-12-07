import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';
import '../../../data/models/question_pack.dart';

/// One question of a pack: its number, text and correct answer, with an
/// optional delete button.
class PackQuestionTile extends StatelessWidget {
  const PackQuestionTile({
    super.key,
    required this.number,
    required this.question,
    this.onDelete,
    this.onTap,
  });

  /// 1-based position shown in the badge.
  final int number;
  final PackQuestion question;

  /// Removes the question; null hides the delete button (read-only list).
  final VoidCallback? onDelete;

  /// Called when the tile is tapped (to edit the question); may be null.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final spacing = context.spacing;
    final textTheme = context.textTheme;

    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(spacing.radiusMd),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(spacing.smMd),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: spacing.md,
                backgroundColor: colors.primaryContainer,
                child: Text(
                  '$number',
                  style: textTheme.labelLarge?.copyWith(
                    color: colors.onPrimaryContainer,
                  ),
                ),
              ),
              SizedBox(width: spacing.smMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(question.text, style: textTheme.titleSmall),
                    SizedBox(height: spacing.xs),
                    Row(
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          size: spacing.md,
                          color: context.quizColors.correct,
                        ),
                        SizedBox(width: spacing.xs),
                        Expanded(
                          child: Text(
                            question.correctAnswer,
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (onDelete != null)
                IconButton(
                  tooltip: 'Remove question',
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
