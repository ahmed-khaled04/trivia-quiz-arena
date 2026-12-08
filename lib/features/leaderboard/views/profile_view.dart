import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/theme_context.dart';
import '../view_models/profile_view_model.dart';
import '../widgets/accuracy_chart.dart';
import '../widgets/challenges_section.dart';
import '../widgets/match_history_list.dart';
import '../widgets/profile_header.dart';
import '../widgets/profile_stats_row.dart';

/// Profile tab: the player's nickname, lifetime stats, accuracy per
/// category, friend challenges and match history, with a link to Settings.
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
    final spacing = context.spacing;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(AppRoutes.settings),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: vm.load,
        child: ListView(
          // Pull-to-refresh must work even when the content is short.
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.all(spacing.md),
          children: [
            ProfileHeader(nickname: vm.nickname, isGuest: vm.isGuest),
            SizedBox(height: spacing.lg),
            ProfileStatsRow(
              gamesPlayed: vm.gamesPlayed,
              totalScore: vm.totalScore,
              accuracyPercent: vm.accuracyPercent,
              bestStreakDays: vm.bestStreakDays,
            ),
            SizedBox(height: spacing.lg),
            if (vm.hasData) ...[
              _Section(
                title: 'Accuracy by category',
                child: AccuracyChart(categories: vm.categoryAccuracy),
              ),
              SizedBox(height: spacing.lg),
              _Section(
                title: 'Challenges',
                child: ChallengesSection(
                  received: vm.receivedChallenges,
                  sent: vm.sentChallenges,
                ),
              ),
              SizedBox(height: spacing.lg),
              _Section(
                title: 'Match history',
                child: MatchHistoryList(matches: vm.matchHistory),
              ),
            ] else if (vm.errorMessage != null && !vm.isLoading)
              _SectionError(message: vm.errorMessage!, onRetry: vm.load)
            else
              const _SectionLoading(),
          ],
        ),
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
