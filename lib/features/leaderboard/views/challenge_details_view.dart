import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/theme_context.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/info_pill.dart';
import '../../../core/widgets/tinted_icon_badge.dart';
import '../../../data/models/challenge.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../game/view_models/game_view_model.dart';
import '../view_models/challenge_details_view_model.dart';
import '../widgets/challenge_status.dart';
import '../widgets/player_avatar.dart';
import '../widgets/time_ago.dart';

/// One friend challenge in full: who won and by how much, both players'
/// scores side by side, and what was played.
///
/// Opened from a challenge tile on the Profile tab. A challenge the player
/// received and has not played yet gets a Play button.
class ChallengeDetailsView extends StatelessWidget {
  const ChallengeDetailsView({super.key, required this.challenge, this.now});

  /// The challenge, or null when it was not passed to the route.
  final Challenge? challenge;

  /// The current time, for "Sent 2 days ago". Tests pass a fixed value.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final challenge = this.challenge;

    return Scaffold(
      appBar: AppBar(title: const Text('Challenge')),
      bottomNavigationBar:
          challenge != null && ChallengeDetailsViewModel.isPlayable(challenge)
          ? _PlayBar(challenge: challenge)
          : null,
      body: challenge == null
          ? const _NotAvailable()
          : _DetailsBody(challenge: challenge, now: now ?? DateTime.now()),
    );
  }
}

class _DetailsBody extends StatelessWidget {
  const _DetailsBody({required this.challenge, required this.now});

  final Challenge challenge;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final colors = context.colors;
    final c = challenge;
    final when = timeAgo(c.createdAt, now).toLowerCase();

    return Align(
      alignment: Alignment.topCenter,
      // Keeps the page readable on tablets and in landscape.
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: Responsive.wideBreakpoint),
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            spacing.md,
            spacing.md,
            spacing.md,
            spacing.lg + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            _OutcomeBanner(challenge: c),
            SizedBox(height: spacing.lg),
            _ScoreComparison(challenge: c),
            SizedBox(height: spacing.lg),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: spacing.sm,
              runSpacing: spacing.sm,
              children: [
                InfoPill(
                  icon: Icons.category_rounded,
                  label: c.category,
                  color: colors.primary,
                  labelColor: colors.onSurface,
                ),
                InfoPill(
                  icon: Icons.speed_rounded,
                  label: c.difficulty.label,
                  color: colors.secondary,
                  labelColor: colors.onSurface,
                ),
                InfoPill(
                  icon: Icons.help_outline_rounded,
                  label: '${c.questionCount} questions',
                  color: colors.onSurfaceVariant,
                  labelColor: colors.onSurface,
                ),
                InfoPill(
                  icon: Icons.schedule_rounded,
                  label: '${c.isSent ? 'Sent' : 'Received'} $when',
                  color: colors.onSurfaceVariant,
                  labelColor: colors.onSurface,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The Play button, pinned under the page. Only built for playable
/// challenges, so the other ones need no providers.
class _PlayBar extends StatelessWidget {
  const _PlayBar({required this.challenge});

  final Challenge challenge;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => ChallengeDetailsViewModel(
        challenge: challenge,
        challengeRepository: context.read(),
        gameplayPrefs: context.read<SettingsRepository>().loadGameplayPrefs(),
      ),
      child: const _PlayButton(),
    );
  }
}

class _PlayButton extends StatelessWidget {
  const _PlayButton();

  /// Fetches the challenge's questions, starts the game and opens it.
  Future<void> _play(BuildContext context) async {
    final vm = context.read<ChallengeDetailsViewModel>();
    final game = context.read<GameViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    void showError(String message) =>
        messenger.showSnackBar(SnackBar(content: Text(message)));

    final questions = await vm.prepareQuestions();
    if (!context.mounted) return;
    if (questions == null) {
      showError(vm.errorMessage ?? ChallengeDetailsViewModel.loadError);
      return;
    }

    final ok = await game.startWithQuestions(vm.gameConfig, questions);
    if (!context.mounted) {
      // The player left meanwhile: don't keep a game nobody sees.
      if (ok) game.quit();
      return;
    }
    if (ok) {
      context.go(AppRoutes.game);
    } else {
      showError(
        game.errorMessage ?? "Couldn't start the game. Please try again.",
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPreparing = context.select<ChallengeDetailsViewModel, bool>(
      (vm) => vm.isPreparing,
    );
    final spacing = context.spacing;
    final colors = context.colors;

    return SafeArea(
      top: false,
      child: Align(
        heightFactor: 1,
        // As wide as the page content on tablets and in landscape.
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: Responsive.wideBreakpoint,
          ),
          child: Padding(
            padding: EdgeInsets.all(spacing.md),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: isPreparing ? null : () => _play(context),
                // Same look as Game Setup's Start button while loading.
                style: isPreparing
                    ? FilledButton.styleFrom(
                        disabledBackgroundColor: colors.primary,
                        disabledForegroundColor: colors.onPrimary,
                      )
                    : null,
                icon: isPreparing
                    ? SizedBox.square(
                        dimension: spacing.lg,
                        child: CircularProgressIndicator(
                          color: colors.onPrimary,
                          strokeWidth: spacing.xs * 0.75,
                          semanticsLabel: 'Loading',
                        ),
                      )
                    : const Icon(Icons.play_arrow_rounded),
                label: const Text('Play challenge'),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "You won!" / "Your turn" / ... with one line on the margin or what
/// happens next, on a tint of the status colour.
class _OutcomeBanner extends StatelessWidget {
  const _OutcomeBanner({required this.challenge});

  final Challenge challenge;

  static String _points(int n) => n == 1 ? '1 point' : '$n points';

  /// Title and message for [c], from the player's point of view.
  static (String, String) textOf(Challenge c) {
    final o = c.opponentNickname;
    final mine = c.myScore ?? 0;
    final theirs = c.opponentScore ?? 0;

    return switch (ChallengeOutcome.of(c)) {
      ChallengeOutcome.won => (
        'You won!',
        'You beat $o by ${_points(mine - theirs)}.',
      ),
      ChallengeOutcome.lost => (
        '$o won',
        '$o beat you by ${_points(theirs - mine)}.',
      ),
      ChallengeOutcome.tied => (
        "It's a tie",
        'You both scored ${_points(mine)}.',
      ),
      ChallengeOutcome.waiting => (
        'Waiting for $o',
        "$o hasn't played yet. Your ${_points(mine)} is the score to beat.",
      ),
      ChallengeOutcome.yourTurn => (
        'Your turn',
        "Beat $o's ${_points(theirs)} to win.",
      ),
      ChallengeOutcome.expired => (
        'Challenge expired',
        c.isSent ? "$o didn't play in time." : "You didn't play in time.",
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final textTheme = context.textTheme;
    final status = ChallengeStatusStyle.of(context, challenge);
    final (title, message) = textOf(challenge);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: status.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(spacing.radiusMd),
      ),
      child: Padding(
        padding: EdgeInsets.all(spacing.md),
        child: Row(
          children: [
            TintedIconBadge(icon: status.icon, color: status.color),
            SizedBox(width: spacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(title, style: textTheme.titleLarge),
                  ),
                  SizedBox(height: spacing.xs),
                  Text(
                    message,
                    style: textTheme.bodyMedium?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The player (left) and the opponent (right), each with their score;
/// the winner gets a trophy.
class _ScoreComparison extends StatelessWidget {
  const _ScoreComparison({required this.challenge});

  final Challenge challenge;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final c = challenge;
    final outcome = ChallengeOutcome.of(c);
    final me = c.isSent ? c.fromNickname : c.toNickname;
    final mine = c.myScore;
    final theirs = c.opponentScore;

    return Semantics(
      container: true,
      excludeSemantics: true,
      label:
          'Your score ${mine ?? 'not played yet'}. '
          "${c.opponentNickname}'s score ${theirs ?? 'not played yet'}.",
      child: Row(
        children: [
          Expanded(
            child: _PlayerScore(
              nickname: me,
              caption: 'You',
              score: mine,
              color: colors.primary,
              isWinner: outcome == ChallengeOutcome.won,
            ),
          ),
          Text(
            'VS',
            style: context.textTheme.titleMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          Expanded(
            child: _PlayerScore(
              nickname: c.opponentNickname,
              caption: 'Opponent',
              score: theirs,
              color: colors.secondary,
              isWinner: outcome == ChallengeOutcome.lost,
            ),
          ),
        ],
      ),
    );
  }
}

class _PlayerScore extends StatelessWidget {
  const _PlayerScore({
    required this.nickname,
    required this.caption,
    required this.score,
    required this.color,
    required this.isWinner,
  });

  final String nickname;
  final String caption;

  /// Null when this player has not played yet.
  final int? score;

  /// Avatar ring colour.
  final Color color;
  final bool isWinner;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final colors = context.colors;
    final textTheme = context.textTheme;
    final score = this.score;

    return Column(
      children: [
        // Same height with or without the trophy, so both avatars line up.
        SizedBox(
          height: spacing.lg,
          child: isWinner
              ? Icon(
                  Icons.emoji_events_rounded,
                  size: spacing.lg,
                  color: context.quizColors.medals.first,
                )
              : null,
        ),
        SizedBox(height: spacing.xs),
        PlayerAvatar(nickname: nickname, color: color, radius: spacing.xl),
        SizedBox(height: spacing.sm),
        Text(
          nickname,
          style: textTheme.titleSmall,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          caption,
          style: textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
        ),
        SizedBox(height: spacing.sm),
        Text(
          score?.toString() ?? '–',
          style: textTheme.headlineMedium?.copyWith(
            color: isWinner ? colors.primary : colors.onSurface,
          ),
        ),
        Text(
          score == null ? 'Not played yet' : 'points',
          style: textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// Shown when the route was opened without a challenge, e.g. after a web
/// refresh.
class _NotAvailable extends StatelessWidget {
  const _NotAvailable();

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final colors = context.colors;
    final textTheme = context.textTheme;

    return Center(
      child: Padding(
        padding: EdgeInsets.all(spacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: spacing.xl * 2,
              color: colors.onSurfaceVariant,
            ),
            SizedBox(height: spacing.md),
            Text(
              'Challenge not available',
              style: textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            SizedBox(height: spacing.xs),
            Text(
              'Go back and open the challenge again.',
              style: textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: spacing.lg),
            FilledButton.tonal(
              // After a web refresh there is nothing to go back to.
              onPressed: () => context.canPop()
                  ? context.pop()
                  : context.go(AppRoutes.profile),
              child: const Text('Go back'),
            ),
          ],
        ),
      ),
    );
  }
}
