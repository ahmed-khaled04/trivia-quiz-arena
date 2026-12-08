import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';
import '../../../core/widgets/info_pill.dart';
import '../../../data/models/challenge.dart';
import 'player_avatar.dart';

/// One friend challenge: who it is with, what was played, when, a status
/// chip and both scores (the player's first).
class ChallengeTile extends StatelessWidget {
  const ChallengeTile({super.key, required this.challenge, this.now});

  final Challenge challenge;

  /// The current time, for "2 days ago". Tests pass a fixed value.
  final DateTime? now;

  /// The player's score, or null if they have not played yet.
  static int? myScoreOf(Challenge c) =>
      c.isSent ? c.senderScore : c.receiverScore;

  /// The opponent's score, or null if they have not played yet.
  static int? opponentScoreOf(Challenge c) =>
      c.isSent ? c.receiverScore : c.senderScore;

  /// "Today", "Yesterday" or "N days ago", counted in calendar days.
  static String timeAgo(DateTime then, DateTime now) {
    final hours = DateTime(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime(then.year, then.month, then.day)).inHours;
    // Rounding hours keeps a daylight-saving day (23 or 25 h) at one day.
    final d = (hours / 24).round();
    if (d <= 0) return 'Today';
    if (d == 1) return 'Yesterday';
    return '$d days ago';
  }

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final colors = context.colors;
    final textTheme = context.textTheme;
    final c = challenge;
    final status = _ChallengeStatusStyle.of(context, c);
    final mine = myScoreOf(c);
    final theirs = opponentScoreOf(c);
    final when = timeAgo(c.createdAt, now ?? DateTime.now());
    final details =
        '${c.category} · ${c.difficulty.label} · '
        '${c.questionCount} questions · $when';

    return Semantics(
      label:
          '${c.isSent ? 'Sent to' : 'Received from'} ${c.opponentNickname}. '
          '$details. ${status.label}. '
          'Your score ${mine ?? 'not played yet'}, '
          "${c.opponentNickname}'s score ${theirs ?? 'not played yet'}.",
      excludeSemantics: true,
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(spacing.radiusMd),
          side: BorderSide(color: colors.outlineVariant),
        ),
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
                    Text(
                      '${c.isSent ? 'To' : 'From'} ${c.opponentNickname}',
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
                  InfoPill(
                    icon: status.icon,
                    label: status.label,
                    color: status.color,
                    // Coloured text on its own pale tint is hard to read
                    // (amber especially), so only the icon and tint carry
                    // the colour.
                    labelColor: colors.onSurface,
                  ),
                  SizedBox(height: spacing.xs),
                  Text(
                    '${mine ?? '–'} : ${theirs ?? '–'}',
                    style: textTheme.titleMedium,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Label, icon and colour of a challenge's status chip, from the player's
/// point of view.
class _ChallengeStatusStyle {
  const _ChallengeStatusStyle(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;

  static _ChallengeStatusStyle of(BuildContext context, Challenge c) {
    final colors = context.colors;
    final quizColors = context.quizColors;

    switch (c.status) {
      case ChallengeStatus.pending:
        return c.isSent
            ? _ChallengeStatusStyle(
                'Waiting',
                Icons.hourglass_top_rounded,
                quizColors.timerWarning,
              )
            : _ChallengeStatusStyle(
                'Your turn',
                Icons.play_arrow_rounded,
                colors.primary,
              );
      case ChallengeStatus.expired:
        return _ChallengeStatusStyle(
          'Expired',
          Icons.timer_off_rounded,
          colors.onSurfaceVariant,
        );
      case ChallengeStatus.completed:
        final mine = ChallengeTile.myScoreOf(c) ?? 0;
        final theirs = ChallengeTile.opponentScoreOf(c) ?? 0;
        if (mine > theirs) {
          return _ChallengeStatusStyle(
            'Won',
            Icons.emoji_events_rounded,
            quizColors.correct,
          );
        }
        if (mine < theirs) {
          return _ChallengeStatusStyle(
            'Lost',
            Icons.close_rounded,
            quizColors.wrong,
          );
        }
        return _ChallengeStatusStyle(
          'Tied',
          Icons.handshake_rounded,
          colors.secondary,
        );
    }
  }
}
