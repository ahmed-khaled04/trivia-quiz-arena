import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';
import '../../../core/widgets/tinted_icon_badge.dart';

/// Centred, scrollable message card used for the non-question states of
/// the game screen: no game, pass the phone, game over.
class GameMessageView extends StatelessWidget {
  const GameMessageView({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.actionIcon,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final IconData actionIcon;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final spacing = context.spacing;
    final textTheme = context.textTheme;

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(spacing.lg),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: spacing.maxContentWidth / 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: TintedIconBadge(
                  icon: icon,
                  color: colors.primary,
                  iconSize: spacing.xl * 1.5,
                ),
              ),
              SizedBox(height: spacing.mdLg),
              Text(
                title,
                textAlign: TextAlign.center,
                style: textTheme.headlineSmall,
              ),
              SizedBox(height: spacing.sm),
              Text(
                message,
                textAlign: TextAlign.center,
                style: textTheme.bodyLarge?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              SizedBox(height: spacing.lg),
              FilledButton.icon(
                onPressed: onAction,
                icon: Icon(actionIcon),
                label: Text(actionLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shown when /game opens without a running game (deep link, app restart).
class NoGameView extends StatelessWidget {
  const NoGameView({super.key, required this.onHome});

  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    return GameMessageView(
      icon: Icons.sports_esports_rounded,
      title: 'No game in progress',
      message: 'Start a new game from the home screen to play.',
      actionLabel: 'Back to home',
      actionIcon: Icons.home_rounded,
      onAction: onHome,
    );
  }
}

/// Pass-and-play hand-over between two turns.
class PassThePhoneView extends StatelessWidget {
  const PassThePhoneView({
    super.key,
    required this.nextPlayerName,
    required this.previousPlayerName,
    required this.previousScore,
    required this.onReady,
  });

  final String nextPlayerName;
  final String previousPlayerName;
  final int previousScore;
  final VoidCallback onReady;

  @override
  Widget build(BuildContext context) {
    return GameMessageView(
      icon: Icons.swap_horiz_rounded,
      title: 'Pass the phone to $nextPlayerName',
      message:
          '$previousPlayerName scored $previousScore points. '
          "$nextPlayerName, the clock starts when you're ready.",
      actionLabel: "I'm ready",
      actionIcon: Icons.play_arrow_rounded,
      onAction: onReady,
    );
  }
}

/// Fallback when the finished game is shown (normally the screen has
/// already moved on to the results).
class GameFinishedView extends StatelessWidget {
  const GameFinishedView({super.key, required this.onSeeResults});

  final VoidCallback onSeeResults;

  @override
  Widget build(BuildContext context) {
    return GameMessageView(
      icon: Icons.emoji_events_rounded,
      title: 'Game over!',
      message: 'All questions are done.',
      actionLabel: 'See results',
      actionIcon: Icons.leaderboard_rounded,
      onAction: onSeeResults,
    );
  }
}
