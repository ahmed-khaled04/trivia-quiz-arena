import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme_context.dart';
import '../../../data/models/difficulty.dart';
import '../view_models/game_setup_view_model.dart';
import 'setup_section.dart';

/// Easy / Medium / Hard pill chips.
class DifficultyPicker extends StatelessWidget {
  const DifficultyPicker({super.key});

  @override
  Widget build(BuildContext context) {
    final selected = context.select<GameSetupViewModel, Difficulty>(
      (vm) => vm.difficulty,
    );
    final vm = context.read<GameSetupViewModel>();
    final spacing = context.spacing;

    return SetupSection(
      title: 'Difficulty',
      child: Wrap(
        spacing: spacing.sm,
        runSpacing: spacing.sm,
        children: [
          for (final d in Difficulty.values)
            ChoiceChip(
              label: Text(d.label),
              selected: d == selected,
              onSelected: (_) => vm.setDifficulty(d),
            ),
        ],
      ),
    );
  }
}
