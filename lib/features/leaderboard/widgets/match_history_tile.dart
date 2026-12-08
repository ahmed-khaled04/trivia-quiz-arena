import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';
import '../../../core/widgets/tinted_icon_badge.dart';
import '../../../data/models/game_mode.dart';
import '../../../data/models/match_result.dart';
import 'time_ago.dart';

/// One finished match: the mode icon, the category, mode / difficulty /
/// date, the score and how many answers were right.
///
/// Tappable only when [onTap] is set.
class MatchHistoryTile extends StatelessWidget {
  const MatchHistoryTile({
    super.key,
    required this.match,
    this.onTap,
    this.now,
  });

  final MatchResult match;
  final VoidCallback? onTap;

  /// The current time, for "2 days ago". Tests pass a fixed value.
  final DateTime? now;

  /// Same icons as the game mode tiles on Home.
  static IconData iconFor(GameMode mode) => switch (mode) {
    GameMode.solo => Icons.person_rounded,
    GameMode.passAndPlay => Icons.groups_rounded,
    GameMode.challenge => Icons.sports_kabaddi_rounded,
    GameMode.customPack => Icons.collections_bookmark_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final colors = context.colors;
    final textTheme = context.textTheme;
    final accents = context.quizColors.categoryAccents;
    final m = match;
    // Home colours mode i with accent i, so the same mode looks the same here.
    final accent = accents[m.mode.index % accents.length];
    final players = m.playerScores.length;
    final details = [
      m.mode.label,
      m.difficulty.label,
      if (players > 1) '$players players',
      timeAgo(m.playedAt, now ?? DateTime.now()),
    ].join(' · ');
    final correct = '${m.correctCount}/${m.answers.length} correct';
    final radius = BorderRadius.circular(spacing.radiusMd);

    return Semantics(
      label: '${m.category}. $details. ${m.totalScore} points, $correct.',
      button: onTap != null,
      // excludeSemantics also drops the InkWell's tap action, so it is
      // given to screen readers here.
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: colors.outlineVariant),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: EdgeInsets.all(spacing.smMd),
            child: Row(
              children: [
                TintedIconBadge(
                  icon: iconFor(m.mode),
                  color: accent,
                  iconSize: spacing.mdLg,
                ),
                SizedBox(width: spacing.smMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m.category,
                        style: textTheme.titleSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: spacing.xs),
                      Text(
                        details,
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                SizedBox(width: spacing.sm),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${m.totalScore} pts',
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.primary,
                      ),
                    ),
                    Text(
                      correct,
                      style: textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                if (onTap != null) ...[
                  SizedBox(width: spacing.xs),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: colors.onSurfaceVariant,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
