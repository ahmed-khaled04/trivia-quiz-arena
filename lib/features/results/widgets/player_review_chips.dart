import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme_context.dart';
import '../view_models/results_view_model.dart';

/// One ChoiceChip per player (turn order) choosing whose answers the
/// review list and the summary show.
class PlayerReviewChips extends StatelessWidget {
  const PlayerReviewChips({super.key});

  @override
  Widget build(BuildContext context) {
    final selectedIndex = context.select<ResultsViewModel, int>(
      (vm) => vm.selectedIndex,
    );
    final vm = context.read<ResultsViewModel>();
    final spacing = context.spacing;

    return Wrap(
      spacing: spacing.sm,
      runSpacing: spacing.sm,
      children: [
        for (final player in vm.players)
          ChoiceChip(
            label: Text(player.name),
            selected: player.index == selectedIndex,
            onSelected: (_) => vm.selectPlayer(player.index),
          ),
      ],
    );
  }
}
