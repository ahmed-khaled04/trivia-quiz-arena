import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';
import '../../../core/widgets/info_pill.dart';
import '../../../data/models/challenge.dart';
import 'challenge_status.dart';
import 'player_avatar.dart';
import 'time_ago.dart';

/// One friend challenge: who it is with, what was played, when, a status
/// chip and both scores (the player's first).
///
/// Tappable only when [onTap] is set.
class ChallengeTile extends StatelessWidget {
  const ChallengeTile({
    super.key,
    required this.challenge,
    this.onTap,
    this.now,
  });

  final Challenge challenge;
  final VoidCallback? onTap;

  /// The current time, for "2 days ago". Tests pass a fixed value.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final colors = context.colors;
    final textTheme = context.textTheme;
    final c = challenge;
    final status = ChallengeStatusStyle.of(context, c);
    final mine = c.myScore;
    final theirs = c.opponentScore;
    final when = timeAgo(c.createdAt, now ?? DateTime.now());
    final details =
        '${c.category} · ${c.difficulty.label} · '
        '${c.questionCount} questions · $when';
    final radius = BorderRadius.circular(spacing.radiusMd);

    return Semantics(
      label:
          '${c.isSent ? 'Sent to' : 'Received from'} ${c.opponentNickname}. '
          '$details. ${status.label}. '
          'Your score ${mine ?? 'not played yet'}, '
          "${c.opponentNickname}'s score ${theirs ?? 'not played yet'}.",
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
                PlayerAvatar(
                  nickname: c.opponentNickname,
                  color: c.isSent ? colors.primary : colors.secondary,
                ),
                SizedBox(width: spacing.smMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // The score shares the name's line, so the details
                      // and status chip get the full width even on narrow
                      // columns (landscape phones).
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${c.isSent ? 'To' : 'From'} '
                              '${c.opponentNickname}',
                              style: textTheme.titleSmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          SizedBox(width: spacing.sm),
                          // Big scores shrink rather than hiding the name.
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: spacing.xl * 4,
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                '${mine ?? '–'} : ${theirs ?? '–'}',
                                style: textTheme.titleMedium,
                              ),
                            ),
                          ),
                        ],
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
                      SizedBox(height: spacing.sm),
                      InfoPill(
                        icon: status.icon,
                        label: status.label,
                        color: status.color,
                        // Coloured text on its own pale tint is hard to read
                        // (amber especially), so only the icon and tint
                        // carry the colour.
                        labelColor: colors.onSurface,
                      ),
                    ],
                  ),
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
