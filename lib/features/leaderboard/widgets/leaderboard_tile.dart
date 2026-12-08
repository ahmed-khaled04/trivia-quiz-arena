import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';
import '../../../data/models/leaderboard_entry.dart';
import 'player_avatar.dart';

/// One ranking row: rank, avatar, nickname and score. The signed-in
/// player's own row is highlighted.
class LeaderboardTile extends StatelessWidget {
  const LeaderboardTile({super.key, required this.entry});

  final LeaderboardEntry entry;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final spacing = context.spacing;
    final textTheme = context.textTheme;
    final isMe = entry.isCurrentPlayer;

    return Material(
      color: isMe ? colors.primaryContainer : colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(spacing.radiusLg),
        side: BorderSide(color: isMe ? colors.primary : colors.outlineVariant),
      ),
      child: Padding(
        padding: EdgeInsets.all(spacing.smMd),
        child: Row(
          children: [
            SizedBox(
              // Wide enough for "#100".
              width: spacing.xl + spacing.md,
              child: Text(
                '#${entry.rank}',
                textAlign: TextAlign.center,
                style: textTheme.titleMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
            SizedBox(width: spacing.sm),
            PlayerAvatar(
              nickname: entry.nickname,
              color: isMe ? colors.primary : colors.onSurfaceVariant,
            ),
            SizedBox(width: spacing.smMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.nickname,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium,
                  ),
                  if (isMe)
                    Text(
                      'You',
                      style: textTheme.labelSmall?.copyWith(
                        color: colors.primary,
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(width: spacing.sm),
            Text(
              '${entry.score}',
              style: textTheme.titleMedium?.copyWith(color: colors.primary),
            ),
          ],
        ),
      ),
    );
  }
}
