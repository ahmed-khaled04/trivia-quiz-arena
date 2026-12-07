import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme_context.dart';
import '../../../data/models/leaderboard_entry.dart';
import '../view_models/leaderboard_view_model.dart';
import '../widgets/leaderboard_tile.dart';
import '../widgets/podium.dart';

/// Leaderboard tab: global and weekly rankings in two tabs.
class LeaderboardView extends StatelessWidget {
  const LeaderboardView({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => LeaderboardViewModel(context.read())..load(),
      child: const _LeaderboardScreen(),
    );
  }
}

class _LeaderboardScreen extends StatelessWidget {
  const _LeaderboardScreen();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LeaderboardViewModel>();

    final Widget body;
    if (vm.isLoading && !vm.hasData) {
      body = const Center(child: CircularProgressIndicator());
    } else if (vm.errorMessage != null && !vm.hasData) {
      body = _LeaderboardError(message: vm.errorMessage!, onRetry: vm.load);
    } else {
      body = _RankingList(
        entries: vm.entries,
        currentPlayerRank: vm.currentPlayerRank,
        onRefresh: vm.load,
      );
    }

    // The selected tab lives in the view-model, so it is not lost when the
    // screen rebuilds (e.g. on rotation).
    return DefaultTabController(
      length: LeaderboardPeriod.values.length,
      initialIndex: vm.period.index,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Leaderboard'),
          bottom: TabBar(
            onTap: (index) => vm.selectPeriod(LeaderboardPeriod.values[index]),
            tabs: [
              for (final period in LeaderboardPeriod.values)
                Tab(text: period.label),
            ],
          ),
        ),
        body: body,
      ),
    );
  }
}

/// The selected ranking as a pull-to-refresh list: the top 3 on a podium,
/// the player's own rank, then everyone else.
class _RankingList extends StatelessWidget {
  const _RankingList({
    required this.entries,
    required this.currentPlayerRank,
    required this.onRefresh,
  });

  final List<LeaderboardEntry> entries;

  /// The player's rank, or null when they are not on this ranking.
  final int? currentPlayerRank;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final textTheme = context.textTheme;

    if (entries.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          // Scrollable even when empty, so pull-to-refresh still works.
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.all(spacing.lg),
          children: [
            Text(
              'No rankings yet. Play a game to get on the board!',
              textAlign: TextAlign.center,
              style: textTheme.bodyLarge,
            ),
          ],
        ),
      );
    }

    final rank = currentPlayerRank;
    // The top 3 are on the podium; the list starts at 4th place.
    final rest = entries.skip(3).toList();

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.builder(
        padding: EdgeInsets.all(spacing.md),
        // Two rows on top: the podium and "Your rank".
        itemCount: rest.length + 2,
        itemBuilder: (context, index) {
          if (index == 0) return Podium(entries: entries);
          if (index == 1) {
            return Padding(
              padding: EdgeInsets.symmetric(vertical: spacing.md),
              child: Text(
                rank == null
                    ? "You're not on this board yet."
                    : 'Your rank: #$rank',
                style: textTheme.titleMedium,
              ),
            );
          }
          return Padding(
            padding: EdgeInsets.only(bottom: spacing.sm),
            child: LeaderboardTile(entry: rest[index - 2]),
          );
        },
      ),
    );
  }
}

/// Error message with a retry button, shown when nothing could be loaded.
class _LeaderboardError extends StatelessWidget {
  const _LeaderboardError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(spacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: spacing.xl * 2,
              color: context.colors.onSurfaceVariant,
            ),
            SizedBox(height: spacing.md),
            Text(
              message,
              textAlign: TextAlign.center,
              style: context.textTheme.bodyLarge,
            ),
            SizedBox(height: spacing.lg),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
