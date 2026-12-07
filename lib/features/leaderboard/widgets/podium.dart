import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';
import '../../../data/models/leaderboard_entry.dart';
import 'player_avatar.dart';

/// The top 3 players on pedestals, in the classic order 2nd, 1st, 3rd.
/// Higher places stand on taller pedestals in gold, silver and bronze.
class Podium extends StatelessWidget {
  const Podium({super.key, required this.entries});

  /// Best players first; only the first 3 are shown.
  final List<LeaderboardEntry> entries;

  /// Left-to-right order of the places (0 = 1st place).
  static const _order = [1, 0, 2];

  @override
  Widget build(BuildContext context) {
    final top = entries.take(3).toList();
    if (top.isEmpty) return const SizedBox.shrink();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final place in _order)
          Expanded(
            // An empty slot keeps 1st place in the middle with fewer
            // than 3 players.
            child: place < top.length
                ? _PodiumPlace(entry: top[place], place: place)
                : const SizedBox.shrink(),
          ),
      ],
    );
  }
}

/// One player on the podium: avatar, nickname, score and pedestal.
class _PodiumPlace extends StatelessWidget {
  const _PodiumPlace({required this.entry, required this.place});

  final LeaderboardEntry entry;

  /// 0 for 1st place, 1 for 2nd, 2 for 3rd.
  final int place;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final spacing = context.spacing;
    final textTheme = context.textTheme;
    final medal = context.quizColors.medals[place];
    final isMe = entry.isCurrentPlayer;

    // 1st place is the tallest and has the biggest avatar.
    final pedestalHeight = [spacing.xl * 3, spacing.xl * 2, spacing.xl * 1.5];
    final avatarRadius = place == 0 ? spacing.xl : spacing.lg;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: spacing.xs),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PlayerAvatar(
            nickname: entry.nickname,
            color: medal,
            radius: avatarRadius,
          ),
          SizedBox(height: spacing.sm),
          Text(
            entry.nickname,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: textTheme.titleSmall?.copyWith(
              color: isMe ? colors.primary : colors.onSurface,
            ),
          ),
          if (isMe)
            Text(
              'You',
              style: textTheme.labelSmall?.copyWith(color: colors.primary),
            ),
          Text(
            '${entry.score}',
            style: textTheme.labelLarge?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          SizedBox(height: spacing.sm),
          Container(
            key: ValueKey('podium-pedestal-$place'),
            height: pedestalHeight[place],
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: medal.withValues(alpha: 0.25),
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(spacing.radiusMd),
              ),
              border: isMe ? Border.all(color: colors.primary, width: 2) : null,
            ),
            child: Text('${entry.rank}', style: textTheme.headlineMedium),
          ),
        ],
      ),
    );
  }
}
