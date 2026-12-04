import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/game/game_config.dart';
import '../../../core/theme/theme_context.dart';
import '../../../core/utils/validators.dart';
import '../view_models/game_setup_view_model.dart';
import 'setup_section.dart';

/// Pass & Play players: 2-4 name fields with remove buttons, an "Add player"
/// button and inline errors for empty or duplicate names.
///
/// The [controllers] are owned by the screen's State (above the responsive
/// layout switch) so typed text survives rotation; this widget only shows
/// them. [onAdd] / [onRemove] keep controllers and view-model in step.
class PlayerNamesEditor extends StatelessWidget {
  const PlayerNamesEditor({
    super.key,
    required this.controllers,
    required this.onAdd,
    required this.onRemove,
  });

  final List<TextEditingController> controllers;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<GameSetupViewModel>();
    final spacing = context.spacing;
    final accents = context.quizColors.categoryAccents;
    final count = controllers.length;

    return SetupSection(
      title: 'Players',
      trailing: Text(
        '$count / ${GameConfig.maxPlayers}',
        style: context.textTheme.titleSmall?.copyWith(
          color: context.colors.onSurfaceVariant,
        ),
      ),
      boxed: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) SizedBox(height: spacing.smMd),
            _PlayerRow(
              key: ObjectKey(controllers[i]),
              index: i,
              controller: controllers[i],
              accent: accents[i % accents.length],
              errorText: vm.playerNameError(i),
              canRemove: vm.canRemovePlayer,
              onChanged: (v) => vm.setPlayerName(i, v),
              onRemove: () => onRemove(i),
            ),
          ],
          if (vm.canAddPlayer) ...[
            SizedBox(height: spacing.md),
            OutlinedButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text('Add player'),
            ),
          ],
        ],
      ),
    );
  }
}

class _PlayerRow extends StatelessWidget {
  const _PlayerRow({
    super.key,
    required this.index,
    required this.controller,
    required this.accent,
    required this.errorText,
    required this.canRemove,
    required this.onChanged,
    required this.onRemove,
  });

  final int index;
  final TextEditingController controller;
  final Color accent;
  final String? errorText;
  final bool canRemove;
  final ValueChanged<String> onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final number = index + 1;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          // Centre the avatar on the field's first line.
          padding: EdgeInsets.only(top: spacing.sm),
          child: CircleAvatar(
            radius: spacing.mdLg,
            backgroundColor: accent,
            child: Text(
              '$number',
              style: context.textTheme.titleMedium?.copyWith(
                color: context.colors.onPrimary,
              ),
            ),
          ),
        ),
        SizedBox(width: spacing.smMd),
        Expanded(
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            maxLength: Validators.maxNicknameLength,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              hintText: 'Player $number name',
              errorText: errorText,
              counterText: '',
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.only(top: spacing.xs),
          child: IconButton(
            tooltip: 'Remove player $number',
            onPressed: canRemove ? onRemove : null,
            icon: const Icon(Icons.remove_circle_outline_rounded),
          ),
        ),
      ],
    );
  }
}
