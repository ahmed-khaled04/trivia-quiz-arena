import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';
import '../../../core/widgets/tinted_icon_badge.dart';
import '../../../data/models/game_mode.dart';

/// Tappable card for one [GameMode]: coloured icon, title and a short
/// description.
class GameModeTile extends StatelessWidget {
  const GameModeTile({
    super.key,
    required this.mode,
    required this.accent,
    required this.onTap,
  });

  final GameMode mode;

  /// Tile colour, taken from `quizColors.categoryAccents`.
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final textTheme = context.textTheme;
    final (:icon, :title, :description) = _content(mode);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(spacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TintedIconBadge(icon: icon, color: accent),
              SizedBox(height: spacing.smMd),
              Text(
                title,
                style: textTheme.titleMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              SizedBox(height: spacing.xs),
              Text(
                description,
                style: textTheme.bodySmall?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  static ({IconData icon, String title, String description}) _content(
    GameMode mode,
  ) => switch (mode) {
    GameMode.solo => (
      icon: Icons.person_rounded,
      title: 'Solo',
      description: 'Beat the clock on your own.',
    ),
    GameMode.passAndPlay => (
      icon: Icons.groups_rounded,
      title: 'Pass & Play',
      description: 'Take turns on one device.',
    ),
    GameMode.challenge => (
      icon: Icons.sports_kabaddi_rounded,
      title: 'Challenge',
      description: 'Dare a friend to beat your score.',
    ),
    GameMode.customPack => (
      icon: Icons.collections_bookmark_rounded,
      title: 'Custom Pack',
      description: 'Play your own questions.',
    ),
  };
}
