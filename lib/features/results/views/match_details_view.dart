import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/theme_context.dart';
import '../../../core/utils/responsive.dart';
import '../../../data/models/match_result.dart';
import '../../leaderboard/widgets/time_ago.dart';
import '../view_models/match_details_view_model.dart';
import '../widgets/answer_review_sliver.dart';
import '../widgets/results_summary_card.dart';

/// One past game from the player's match history: the same summary and
/// answer review as the Results screen, for a saved match.
class MatchDetailsView extends StatelessWidget {
  const MatchDetailsView({super.key, required this.matchId, this.now});

  final String matchId;

  /// The current time, for "Played 2 days ago". Tests pass a fixed value.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => MatchDetailsViewModel(
        statsRepository: context.read(),
        matchId: matchId,
      )..load(),
      child: _MatchDetailsScreen(now: now),
    );
  }
}

class _MatchDetailsScreen extends StatelessWidget {
  const _MatchDetailsScreen({required this.now});

  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MatchDetailsViewModel>();
    final results = vm.results;
    final match = vm.match;

    final Widget body;
    if (results != null && match != null) {
      body = ChangeNotifierProvider.value(
        value: results,
        child: _MatchBody(
          match: match,
          standings: vm.standings,
          now: now ?? DateTime.now(),
        ),
      );
    } else if (vm.notFound) {
      body = _Message(
        icon: Icons.search_off_rounded,
        title: 'Match not found',
        message: 'It may have been removed from your history.',
        actionLabel: 'Go back',
        // After a web refresh there may be nothing to go back to.
        onAction: () =>
            context.canPop() ? context.pop() : context.go(AppRoutes.profile),
      );
    } else if (vm.errorMessage != null && !vm.isLoading) {
      body = _Message(
        icon: Icons.cloud_off_rounded,
        title: vm.errorMessage!,
        actionLabel: 'Try again',
        onAction: vm.load,
      );
    } else {
      body = const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Match details')),
      body: SafeArea(top: false, child: body),
    );
  }
}

/// Phone: one scrolling column (when, summary, players, answers). Wide: the
/// summary and players on the left; the answers scroll on their own on the
/// right, as on the Results screen.
class _MatchBody extends StatelessWidget {
  const _MatchBody({
    required this.match,
    required this.standings,
    required this.now,
  });

  final MatchResult match;
  final List<PlayerScore> standings;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final gap = SizedBox(height: spacing.mdLg);

    final summary = [
      _PlayedWhen(
        label: 'Played ${timeAgo(match.playedAt, now).toLowerCase()}',
      ),
      SizedBox(height: spacing.smMd),
      const ResultsSummaryCard(),
      if (standings.isNotEmpty) ...[gap, _PlayersCard(standings: standings)],
    ];
    final reviewSlivers = [
      SliverPadding(
        padding: EdgeInsets.fromLTRB(
          spacing.mdLg,
          spacing.mdLg,
          spacing.mdLg,
          spacing.smMd,
        ),
        sliver: const SliverToBoxAdapter(child: AnswerReviewHeader()),
      ),
      SliverPadding(
        padding: EdgeInsets.fromLTRB(
          spacing.mdLg,
          0,
          spacing.mdLg,
          spacing.mdLg,
        ),
        sliver: const AnswerReviewSliver(),
      ),
    ];

    final Widget body = context.isWideLayout
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(spacing.mdLg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: summary,
                  ),
                ),
              ),
              const VerticalDivider(),
              Expanded(child: CustomScrollView(slivers: reviewSlivers)),
            ],
          )
        : CustomScrollView(
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  spacing.mdLg,
                  spacing.mdLg,
                  spacing.mdLg,
                  0,
                ),
                sliver: SliverList.list(children: summary),
              ),
              ...reviewSlivers,
            ],
          );

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: spacing.maxContentWidth),
        child: body,
      ),
    );
  }
}

class _PlayedWhen extends StatelessWidget {
  const _PlayedWhen({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final spacing = context.spacing;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.schedule_rounded,
          size: spacing.mdLg,
          color: colors.onSurfaceVariant,
        ),
        SizedBox(width: spacing.xs),
        Text(
          label,
          style: context.textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// Everyone's final score in a pass-and-play match, highest first.
class _PlayersCard extends StatelessWidget {
  const _PlayersCard({required this.standings});

  final List<PlayerScore> standings;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final colors = context.colors;
    final textTheme = context.textTheme;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(spacing.mdLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text('Players', style: textTheme.titleMedium),
            ),
            for (final (i, player) in standings.indexed) ...[
              SizedBox(height: spacing.smMd),
              Row(
                children: [
                  SizedBox(
                    width: spacing.lg,
                    child: Text(
                      '${i + 1}.',
                      style: textTheme.titleSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      player.name,
                      style: textTheme.bodyLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '${player.score} pts',
                    style: textTheme.titleSmall?.copyWith(
                      color: i == 0 ? colors.primary : colors.onSurface,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Not found / failed to load: an icon, a title, an optional message and
/// one button.
class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final colors = context.colors;
    final textTheme = context.textTheme;
    final message = this.message;

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(spacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: spacing.xl * 2, color: colors.onSurfaceVariant),
            SizedBox(height: spacing.md),
            Text(
              title,
              style: textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            if (message != null) ...[
              SizedBox(height: spacing.xs),
              Text(
                message,
                style: textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            SizedBox(height: spacing.lg),
            FilledButton.tonal(onPressed: onAction, child: Text(actionLabel)),
          ],
        ),
      ),
    );
  }
}
