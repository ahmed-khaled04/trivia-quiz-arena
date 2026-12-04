import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';
import '../../../core/widgets/tinted_icon_badge.dart';

/// Shown when /results opens without a finished game (deep link, web
/// refresh, app restart).
class NoResultsView extends StatelessWidget {
  const NoResultsView({super.key, required this.onHome});

  final VoidCallback onHome;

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
                  icon: Icons.leaderboard_rounded,
                  color: colors.primary,
                  iconSize: spacing.xl * 1.5,
                ),
              ),
              SizedBox(height: spacing.mdLg),
              Text(
                'No results yet',
                textAlign: TextAlign.center,
                style: textTheme.headlineSmall,
              ),
              SizedBox(height: spacing.sm),
              Text(
                'Finish a game to see your score and review your answers.',
                textAlign: TextAlign.center,
                style: textTheme.bodyLarge?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              SizedBox(height: spacing.lg),
              FilledButton.icon(
                onPressed: onHome,
                icon: const Icon(Icons.home_rounded),
                label: const Text('Back to home'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
