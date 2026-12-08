import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';
import '../../../data/models/challenge.dart';

/// Both scores of a challenge from the current player's point of view.
extension ChallengeScores on Challenge {
  /// The player's score, or null if they have not played yet.
  int? get myScore => isSent ? senderScore : receiverScore;

  /// The opponent's score, or null if they have not played yet.
  int? get opponentScore => isSent ? receiverScore : senderScore;
}

/// Where a challenge stands for the current player.
enum ChallengeOutcome {
  /// Sent and the opponent has not played yet.
  waiting,

  /// Received and the player has not played yet.
  yourTurn,
  expired,
  won,
  lost,
  tied;

  static ChallengeOutcome of(Challenge c) {
    switch (c.status) {
      case ChallengeStatus.pending:
        return c.isSent ? waiting : yourTurn;
      case ChallengeStatus.expired:
        return expired;
      case ChallengeStatus.completed:
        final mine = c.myScore ?? 0;
        final theirs = c.opponentScore ?? 0;
        if (mine > theirs) return won;
        if (mine < theirs) return lost;
        return tied;
    }
  }
}

/// Label, icon and colour of a challenge's status, shared by the challenge
/// tile's chip and the Challenge Details banner.
class ChallengeStatusStyle {
  const ChallengeStatusStyle(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;

  static ChallengeStatusStyle of(BuildContext context, Challenge c) {
    final colors = context.colors;
    final quizColors = context.quizColors;

    return switch (ChallengeOutcome.of(c)) {
      ChallengeOutcome.waiting => ChallengeStatusStyle(
        'Waiting',
        Icons.hourglass_top_rounded,
        quizColors.timerWarning,
      ),
      ChallengeOutcome.yourTurn => ChallengeStatusStyle(
        'Your turn',
        Icons.play_arrow_rounded,
        colors.primary,
      ),
      ChallengeOutcome.expired => ChallengeStatusStyle(
        'Expired',
        Icons.timer_off_rounded,
        colors.onSurfaceVariant,
      ),
      ChallengeOutcome.won => ChallengeStatusStyle(
        'Won',
        Icons.emoji_events_rounded,
        quizColors.correct,
      ),
      ChallengeOutcome.lost => ChallengeStatusStyle(
        'Lost',
        Icons.close_rounded,
        quizColors.wrong,
      ),
      ChallengeOutcome.tied => ChallengeStatusStyle(
        'Tied',
        Icons.handshake_rounded,
        colors.secondary,
      ),
    };
  }
}
