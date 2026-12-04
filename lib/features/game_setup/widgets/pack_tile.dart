import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';
import '../../../core/widgets/info_pill.dart';
import '../../../core/widgets/tinted_icon_badge.dart';
import '../../../data/models/question_pack.dart';

/// Selectable card for one question pack: title, author and question count.
class PackTile extends StatelessWidget {
  const PackTile({
    super.key,
    required this.pack,
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final QuestionPack pack;

  /// Badge colour, from `quizColors.categoryAccents`.
  final Color accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final spacing = context.spacing;
    final textTheme = context.textTheme;
    final count = pack.questions.length;
    final radius = BorderRadius.circular(spacing.radiusLg);

    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? colors.primaryContainer : colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: selected
              ? BorderSide(color: colors.primary, width: spacing.xs / 2)
              : BorderSide(color: colors.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(spacing.smMd),
            child: Row(
              children: [
                TintedIconBadge(
                  icon: Icons.collections_bookmark_rounded,
                  color: accent,
                ),
                SizedBox(width: spacing.smMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pack.title,
                        style: textTheme.titleMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: spacing.xs),
                      Wrap(
                        spacing: spacing.sm,
                        runSpacing: spacing.xs,
                        children: [
                          InfoPill(
                            icon: Icons.person_rounded,
                            label: pack.authorName,
                            color: colors.onSurfaceVariant,
                          ),
                          InfoPill(
                            icon: Icons.help_outline_rounded,
                            label:
                                '$count ${count == 1 ? 'question' : 'questions'}',
                            color: accent,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(width: spacing.sm),
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: selected ? colors.primary : colors.outline,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
