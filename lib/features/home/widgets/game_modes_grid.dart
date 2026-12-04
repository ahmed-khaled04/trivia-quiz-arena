import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';
import '../../../data/models/game_mode.dart';
import 'game_mode_tile.dart';

/// "Game modes" title plus a 2-column grid of [GameModeTile]s.
///
/// Built from rows instead of a GridView so tiles size to their content and
/// never overflow with large text; tiles in the same row share a height.
class GameModesGrid extends StatelessWidget {
  const GameModesGrid({super.key, required this.onSelect});

  /// Called with the mode of the tapped tile.
  final ValueChanged<GameMode> onSelect;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final accents = context.quizColors.categoryAccents;
    const modes = GameMode.values;

    Widget tile(int i) => GameModeTile(
      mode: modes[i],
      accent: accents[i % accents.length],
      onTap: () => onSelect(modes[i]),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Game modes', style: context.textTheme.titleLarge),
        for (var i = 0; i < modes.length; i += 2) ...[
          SizedBox(height: spacing.smMd),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: tile(i)),
                SizedBox(width: spacing.smMd),
                Expanded(
                  child: i + 1 < modes.length ? tile(i + 1) : const SizedBox(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
