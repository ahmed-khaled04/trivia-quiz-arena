import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';
import '../../../data/models/challenge.dart';
import 'challenge_tile.dart';

/// The player's friend challenges in two lists: received (first, since
/// those may need the player to play) and sent.
class ChallengesSection extends StatelessWidget {
  const ChallengesSection({
    super.key,
    required this.received,
    required this.sent,
    this.now,
  });

  final List<Challenge> received;
  final List<Challenge> sent;

  /// The current time, for "2 days ago". Tests pass a fixed value.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ChallengeList(
          title: 'Received',
          challenges: received,
          emptyText: 'No challenges from friends yet.',
          now: now,
        ),
        SizedBox(height: spacing.md),
        _ChallengeList(
          title: 'Sent',
          challenges: sent,
          emptyText: "You haven't challenged anyone yet.",
          now: now,
        ),
      ],
    );
  }
}

class _ChallengeList extends StatelessWidget {
  const _ChallengeList({
    required this.title,
    required this.challenges,
    required this.emptyText,
    required this.now,
  });

  final String title;
  final List<Challenge> challenges;
  final String emptyText;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final colors = context.colors;
    final textTheme = context.textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '$title (${challenges.length})',
          style: textTheme.labelLarge?.copyWith(color: colors.onSurfaceVariant),
        ),
        SizedBox(height: spacing.sm),
        if (challenges.isEmpty)
          Text(
            emptyText,
            style: textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          )
        else
          for (final (i, challenge) in challenges.indexed) ...[
            if (i > 0) SizedBox(height: spacing.sm),
            ChallengeTile(challenge: challenge, now: now),
          ],
      ],
    );
  }
}
