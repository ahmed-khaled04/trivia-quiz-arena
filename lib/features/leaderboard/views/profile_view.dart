import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/theme_context.dart';
import '../../../core/utils/responsive.dart';
import '../../game/view_models/game_view_model.dart';
import '../view_models/profile_view_model.dart';
import '../widgets/accuracy_chart.dart';
import '../widgets/challenges_section.dart';
import '../widgets/match_history_list.dart';
import '../widgets/profile_header.dart';
import '../widgets/profile_stats_row.dart';

/// Profile tab: the player's nickname, lifetime stats, accuracy per
/// category, friend challenges and match history, with links to
/// Achievements and Settings.
class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => ProfileViewModel(
        authRepository: context.read(),
        statsRepository: context.read(),
        challengeRepository: context.read(),
      )..load(),
      child: const _ProfileScreen(),
    );
  }
}

class _ProfileScreen extends StatelessWidget {
  const _ProfileScreen();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProfileViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'Achievements',
            icon: const Icon(Icons.emoji_events_outlined),
            onPressed: () => context.push(AppRoutes.achievements),
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(AppRoutes.settings),
          ),
        ],
      ),
      body: _ReloadAfterGames(child: _ProfileBody(vm: vm)),
    );
  }
}

/// Reloads the Profile once each finished game has been saved. The tab is
/// kept alive between visits, so without this its stats and history would
/// stay as they were when it first opened.
class _ReloadAfterGames extends StatefulWidget {
  const _ReloadAfterGames({required this.child});

  final Widget child;

  @override
  State<_ReloadAfterGames> createState() => _ReloadAfterGamesState();
}

class _ReloadAfterGamesState extends State<_ReloadAfterGames> {
  bool _started = false;
  Future<void>? _seenSave;

  @override
  Widget build(BuildContext context) {
    // A new future for every finished game; null without a GameViewModel.
    final save = context.select<GameViewModel?, Future<void>?>(
      (game) => game?.pendingSave,
    );
    if (!_started) {
      // A game saved before the Profile opened is in its first load.
      _started = true;
      _seenSave = save;
    } else if (save != null && !identical(save, _seenSave)) {
      _seenSave = save;
      final vm = context.read<ProfileViewModel>();
      // The save never throws; reload even if it failed, like a refresh.
      save.whenComplete(() {
        if (mounted) vm.refresh();
      });
    }
    return widget.child;
  }
}

/// Phone: one scrolling column. Tablet / landscape: the player's own stats
/// and chart on the left, challenges and history on the right; each side
/// scrolls on its own and both support pull-to-refresh.
class _ProfileBody extends StatelessWidget {
  const _ProfileBody({required this.vm});

  final ProfileViewModel vm;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final gap = SizedBox(height: spacing.lg);

    final header = [
      ProfileHeader(nickname: vm.nickname, isGuest: vm.isGuest),
      gap,
      ProfileStatsRow(
        gamesPlayed: vm.gamesPlayed,
        totalScore: vm.totalScore,
        accuracyPercent: vm.accuracyPercent,
        bestStreakDays: vm.bestStreakDays,
      ),
    ];
    final accuracy = _Section(
      title: 'Accuracy by category',
      child: AccuracyChart(categories: vm.categoryAccuracy),
    );
    final challenges = _Section(
      title: 'Challenges',
      child: ChallengesSection(
        received: vm.receivedChallenges,
        sent: vm.sentChallenges,
        onChallengeTap: (challenge) =>
            context.push(AppRoutes.challengeDetails, extra: challenge),
      ),
    );
    final history = _Section(
      title: 'Match history',
      child: MatchHistoryList(
        matches: vm.matchHistory,
        onMatchTap: (match) =>
            context.push(AppRoutes.matchDetailsFor(match.id)),
      ),
    );
    // Before the first successful load: a spinner, or the error with retry.
    final Widget status = vm.errorMessage != null && !vm.isLoading
        ? _SectionError(message: vm.errorMessage!, onRetry: vm.load)
        : const _SectionLoading();

    Widget scrolling(List<Widget> children) => RefreshIndicator(
      onRefresh: vm.load,
      child: ListView(
        // Pull-to-refresh must work even when the content is short.
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(spacing.md),
        children: children,
      ),
    );

    return ResponsiveLayout(
      phone: (context) => scrolling([
        ...header,
        gap,
        if (vm.hasData) ...[
          accuracy,
          gap,
          challenges,
          gap,
          history,
        ] else
          status,
      ]),
      wide: (context) => Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: scrolling([
              ...header,
              if (vm.hasData) ...[gap, accuracy],
            ]),
          ),
          const VerticalDivider(),
          Expanded(
            // The loading / error state shows once, on this side.
            child: scrolling(
              vm.hasData ? [challenges, gap, history] : [status],
            ),
          ),
        ],
      ),
    );
  }
}

/// A titled block of the Profile page.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: context.textTheme.titleMedium),
        ),
        SizedBox(height: spacing.smMd),
        child,
      ],
    );
  }
}

class _SectionLoading extends StatelessWidget {
  const _SectionLoading();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(context.spacing.lg),
      child: const Center(child: CircularProgressIndicator()),
    );
  }
}

class _SectionError extends StatelessWidget {
  const _SectionError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: spacing.md),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: context.textTheme.bodyMedium?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
          SizedBox(height: spacing.sm),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}
