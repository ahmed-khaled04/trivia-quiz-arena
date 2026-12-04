import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme_context.dart';
import '../../../data/models/question_pack.dart';
import '../view_models/game_setup_view_model.dart';
import 'pack_tile.dart';
import 'setup_section.dart';

/// Custom-pack mode: "My packs" and "Shared packs" lists to pick from, with
/// loading, error/retry and empty states.
class PackSection extends StatelessWidget {
  const PackSection({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<GameSetupViewModel>();
    final spacing = context.spacing;
    final hasPacks = vm.myPacks.isNotEmpty || vm.sharedPacks.isNotEmpty;

    final Widget body;
    if (!hasPacks && (vm.isLoading || vm.loadError != null)) {
      body = SetupLoadState(
        errorMessage: vm.isLoading ? null : vm.loadError,
        onRetry: vm.retry,
      );
    } else if (!hasPacks) {
      body = const _EmptyPacks();
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PackGroup(title: 'My packs', packs: vm.myPacks, offset: 0),
          if (vm.myPacks.isNotEmpty && vm.sharedPacks.isNotEmpty)
            SizedBox(height: spacing.mdLg),
          _PackGroup(
            title: 'Shared packs',
            packs: vm.sharedPacks,
            offset: vm.myPacks.length,
          ),
        ],
      );
    }

    return SetupSection(title: 'Question pack', child: body);
  }
}

class _PackGroup extends StatelessWidget {
  const _PackGroup({
    required this.title,
    required this.packs,
    required this.offset,
  });

  final String title;
  final List<QuestionPack> packs;

  /// Index of the first pack overall, so colours continue across groups.
  final int offset;

  @override
  Widget build(BuildContext context) {
    if (packs.isEmpty) return const SizedBox.shrink();
    final vm = context.watch<GameSetupViewModel>();
    final spacing = context.spacing;
    final accents = context.quizColors.categoryAccents;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: context.textTheme.titleSmall?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
        for (var i = 0; i < packs.length; i++) ...[
          SizedBox(height: spacing.sm),
          PackTile(
            pack: packs[i],
            accent: accents[(offset + i) % accents.length],
            selected: packs[i].id == vm.selectedPack?.id,
            onTap: () => vm.selectPack(packs[i]),
          ),
        ],
      ],
    );
  }
}

class _EmptyPacks extends StatelessWidget {
  const _EmptyPacks();

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(spacing.mdLg),
        child: Column(
          children: [
            Icon(
              Icons.library_add_rounded,
              size: spacing.xl + spacing.md,
              color: context.colors.primary,
            ),
            SizedBox(height: spacing.smMd),
            Text(
              'No packs yet',
              style: context.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            SizedBox(height: spacing.xs),
            Text(
              'Create a pack in the Packs tab, then come back to play it.',
              style: context.textTheme.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
