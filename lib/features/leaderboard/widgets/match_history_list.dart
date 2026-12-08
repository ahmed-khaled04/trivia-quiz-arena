import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';
import '../../../data/models/match_result.dart';
import 'match_history_tile.dart';

/// The player's past matches, newest first, or a hint when there are none.
///
/// When [onMatchTap] is set, each tile opens that match.
class MatchHistoryList extends StatelessWidget {
  const MatchHistoryList({
    super.key,
    required this.matches,
    this.onMatchTap,
    this.now,
  });

  final List<MatchResult> matches;
  final ValueChanged<MatchResult>? onMatchTap;

  /// The current time, for "2 days ago". Tests pass a fixed value.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;

    if (matches.isEmpty) {
      return Text(
        'No matches yet. Finished games will show up here.',
        style: context.textTheme.bodyMedium?.copyWith(
          color: context.colors.onSurfaceVariant,
        ),
      );
    }

    final onTap = onMatchTap;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, match) in matches.indexed) ...[
          if (i > 0) SizedBox(height: spacing.sm),
          MatchHistoryTile(
            match: match,
            now: now,
            onTap: onTap == null ? null : () => onTap(match),
          ),
        ],
      ],
    );
  }
}
