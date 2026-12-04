import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme_context.dart';
import '../view_models/game_view_model.dart';

/// The 50/50 and Skip lifelines; each is disabled once used or after the
/// question is answered.
class LifelinesRow extends StatelessWidget {
  const LifelinesRow({super.key});

  @override
  Widget build(BuildContext context) {
    final (canFifty, canSkip) = context.select(
      (GameViewModel vm) => (vm.canUseFiftyFifty, vm.canSkip),
    );
    final vm = context.read<GameViewModel>();
    final spacing = context.spacing;

    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            key: const ValueKey('lifeline-fifty'),
            onPressed: canFifty ? vm.useFiftyFifty : null,
            icon: const Icon(Icons.contrast_rounded),
            label: const Text('50/50'),
          ),
        ),
        SizedBox(width: spacing.smMd),
        Expanded(
          child: OutlinedButton.icon(
            key: const ValueKey('lifeline-skip'),
            onPressed: canSkip ? vm.skip : null,
            icon: const Icon(Icons.skip_next_rounded),
            label: const Text('Skip'),
          ),
        ),
      ],
    );
  }
}
