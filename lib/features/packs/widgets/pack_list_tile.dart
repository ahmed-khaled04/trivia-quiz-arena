import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';
import '../../../core/widgets/info_pill.dart';
import '../../../core/widgets/tinted_icon_badge.dart';
import '../../../data/models/question_pack.dart';

/// One row in the packs list: icon, title, description, author and
/// question count.
class PackListTile extends StatelessWidget {
  const PackListTile({
    super.key,
    required this.pack,
    required this.accent,
    this.onTap,
    this.onShare,
    this.onDelete,
    this.selected = false,
  });

  final QuestionPack pack;

  /// Highlights the tile (the pack shown in the details panel).
  final bool selected;

  /// Badge colour, from `quizColors.categoryAccents`.
  final Color accent;

  /// Called when the tile is tapped; null makes the tile read-only.
  final VoidCallback? onTap;

  /// Share and delete actions, shown in a menu on the player's own packs.
  /// Leave both null to hide the menu.
  final VoidCallback? onShare;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final spacing = context.spacing;
    final textTheme = context.textTheme;
    final count = pack.questions.length;

    return Material(
      color: selected ? colors.primaryContainer : colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(spacing.radiusLg),
        side: BorderSide(
          color: selected ? colors.primary : colors.outlineVariant,
        ),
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
                    if (pack.description.isNotEmpty) ...[
                      SizedBox(height: spacing.xs),
                      Text(
                        pack.description,
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    SizedBox(height: spacing.sm),
                    Wrap(
                      spacing: spacing.sm,
                      runSpacing: spacing.xs,
                      children: [
                        InfoPill(
                          icon: Icons.help_outline_rounded,
                          label:
                              '$count ${count == 1 ? 'question' : 'questions'}',
                          color: accent,
                        ),
                        InfoPill(
                          icon: Icons.person_rounded,
                          label: pack.authorName,
                          color: colors.onSurfaceVariant,
                        ),
                        if (pack.isShared)
                          InfoPill(
                            icon: Icons.public_rounded,
                            label: 'Shared',
                            color: colors.primary,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (onShare != null || onDelete != null)
                _PackMenu(
                  // A pack that is already shared can't be shared again.
                  onShare: pack.isShared ? null : onShare,
                  onDelete: onDelete,
                )
              else if (onTap != null) ...[
                SizedBox(width: spacing.sm),
                Icon(Icons.chevron_right_rounded, color: colors.outline),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

enum _PackAction { share, delete }

/// The "more" menu on one of the player's own packs.
class _PackMenu extends StatelessWidget {
  const _PackMenu({required this.onShare, required this.onDelete});

  final VoidCallback? onShare;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_PackAction>(
      tooltip: 'Pack options',
      onSelected: (action) => switch (action) {
        _PackAction.share => onShare?.call(),
        _PackAction.delete => onDelete?.call(),
      },
      itemBuilder: (context) => [
        if (onShare != null)
          const PopupMenuItem(
            value: _PackAction.share,
            child: ListTile(
              leading: Icon(Icons.share_rounded),
              title: Text('Share'),
            ),
          ),
        if (onDelete != null)
          PopupMenuItem(
            value: _PackAction.delete,
            child: ListTile(
              leading: Icon(
                Icons.delete_outline_rounded,
                color: context.colors.error,
              ),
              title: Text(
                'Delete',
                style: context.textTheme.bodyLarge?.copyWith(
                  color: context.colors.error,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
