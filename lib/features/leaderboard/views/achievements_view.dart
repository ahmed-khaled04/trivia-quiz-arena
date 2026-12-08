import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme_context.dart';
import '../view_models/achievements_view_model.dart';

/// Achievements page: a grid of badges. Unlocked ones are in colour; locked
/// ones are greyed out and show their goal and progress.
class AchievementsView extends StatelessWidget {
  const AchievementsView({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => AchievementsViewModel(
        authRepository: context.read(),
        statsRepository: context.read(),
        quizRepository: context.read(),
      )..load(),
      child: const _AchievementsScreen(),
    );
  }
}

class _AchievementsScreen extends StatelessWidget {
  const _AchievementsScreen();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AchievementsViewModel>();

    return Scaffold(
      appBar: AppBar(title: const Text('Achievements')),
      body: SafeArea(
        top: false,
        child: !vm.hasData
            ? _Status(vm: vm)
            : RefreshIndicator(
                onRefresh: vm.load,
                child: _Badges(vm: vm),
              ),
      ),
    );
  }
}

/// Before the first successful load: a spinner, or the error with retry.
class _Status extends StatelessWidget {
  const _Status({required this.vm});

  final AchievementsViewModel vm;

  @override
  Widget build(BuildContext context) {
    final message = vm.errorMessage;
    if (message == null || vm.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    return Center(
      child: Padding(
        padding: EdgeInsets.all(context.spacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            SizedBox(height: context.spacing.md),
            FilledButton.icon(
              onPressed: vm.load,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badges extends StatelessWidget {
  const _Badges({required this.vm});

  final AchievementsViewModel vm;

  /// Narrowest a badge card gets before the grid drops a column.
  static const double _minCardWidth = 260;
  static const double _maxContentWidth = 900;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.clamp(0.0, _maxContentWidth);
        final inner = width - spacing.md * 2;
        final columns = (inner / _minCardWidth).floor().clamp(1, 3);
        final cardWidth = (inner - spacing.md * (columns - 1)) / columns;

        return ListView(
          // Pull-to-refresh must work even when the content is short.
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(
            horizontal: (constraints.maxWidth - width) / 2 + spacing.md,
            vertical: spacing.md,
          ),
          children: [
            _Summary(unlocked: vm.unlockedCount, total: vm.totalCount),
            SizedBox(height: spacing.lg),
            Wrap(
              spacing: spacing.md,
              runSpacing: spacing.md,
              children: [
                for (final (index, badge) in vm.achievements.indexed)
                  SizedBox(
                    width: cardWidth,
                    child: _BadgeCard(badge: badge, index: index),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.unlocked, required this.total});

  final int unlocked;
  final int total;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final spacing = context.spacing;
    final textTheme = context.textTheme;

    return Card(
      color: colors.primaryContainer,
      child: Padding(
        padding: EdgeInsets.all(spacing.md),
        child: Semantics(
          label: '$unlocked of $total achievements unlocked',
          excludeSemantics: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.emoji_events_rounded, color: colors.primary),
                  SizedBox(width: spacing.sm),
                  Expanded(
                    child: Text(
                      '$unlocked of $total unlocked',
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: spacing.smMd),
              LinearProgressIndicator(
                value: total == 0 ? 0 : unlocked / total,
                borderRadius: BorderRadius.circular(spacing.xs),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BadgeCard extends StatelessWidget {
  const _BadgeCard({required this.badge, required this.index});

  final AchievementProgress badge;
  final int index;

  static IconData _iconFor(String id) => switch (id) {
    'first_win' => Icons.emoji_events_rounded,
    'streak_5' => Icons.local_fire_department_rounded,
    'perfect_game' => Icons.workspace_premium_rounded,
    'games_25' => Icons.sports_esports_rounded,
    'all_categories' => Icons.explore_rounded,
    _ => Icons.star_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final spacing = context.spacing;
    final textTheme = context.textTheme;
    final achievement = badge.achievement;
    final unlocked = badge.isUnlocked;
    final accents = context.quizColors.categoryAccents;
    // Locked badges are greyed out.
    final accent = unlocked
        ? accents[index % accents.length]
        : colors.onSurfaceVariant;

    final status = unlocked
        ? 'unlocked'
        : 'locked, ${badge.current} of ${badge.target}';

    return Semantics(
      container: true,
      label: '${achievement.title}, $status. ${achievement.goal}',
      excludeSemantics: true,
      child: Card(
        color: unlocked ? null : colors.surfaceContainerHighest,
        child: Padding(
          padding: EdgeInsets.all(spacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: accent.withValues(alpha: 0.18),
                    child: Icon(_iconFor(achievement.id), color: accent),
                  ),
                  const Spacer(),
                  Icon(
                    unlocked
                        ? Icons.check_circle_rounded
                        : Icons.lock_outline_rounded,
                    color: unlocked
                        ? context.quizColors.correct
                        : colors.onSurfaceVariant,
                  ),
                ],
              ),
              SizedBox(height: spacing.smMd),
              Text(
                achievement.title,
                style: textTheme.titleMedium?.copyWith(
                  color: unlocked ? null : colors.onSurfaceVariant,
                ),
              ),
              SizedBox(height: spacing.xs),
              Text(
                achievement.goal,
                style: textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              SizedBox(height: spacing.smMd),
              if (unlocked)
                Text(
                  'Unlocked',
                  style: textTheme.labelLarge?.copyWith(
                    color: context.quizColors.correct,
                  ),
                )
              else ...[
                LinearProgressIndicator(
                  value: badge.fraction,
                  color: colors.onSurfaceVariant,
                  backgroundColor: colors.outlineVariant,
                  borderRadius: BorderRadius.circular(spacing.xs),
                ),
                SizedBox(height: spacing.xs),
                Text(
                  '${badge.current} / ${badge.target}',
                  style: textTheme.labelMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
