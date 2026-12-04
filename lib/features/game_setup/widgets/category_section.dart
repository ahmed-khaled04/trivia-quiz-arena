import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme_context.dart';
import '../view_models/game_setup_view_model.dart';
import 'category_style.dart';
import 'category_chip.dart';
import 'setup_section.dart';

/// "Category" heading plus compact, colourful category chips in a Wrap
/// ("Any category" first), with loading and error/retry states.
class CategorySection extends StatelessWidget {
  const CategorySection({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<GameSetupViewModel>();
    final spacing = context.spacing;
    final accents = context.quizColors.categoryAccents;

    final Widget body;
    if (vm.categories.isEmpty && (vm.isLoading || vm.loadError != null)) {
      body = SetupLoadState(
        errorMessage: vm.isLoading ? null : vm.loadError,
        onRetry: vm.retry,
      );
    } else {
      final selected = vm.selectedCategory;
      body = Wrap(
        spacing: spacing.sm,
        runSpacing: spacing.sm,
        children: [
          CategoryChip(
            label: GameSetupViewModel.anyCategoryName,
            icon: CategoryStyle.anyIcon,
            accent: context.colors.secondary,
            selected: selected == null,
            onTap: () => vm.selectCategory(null),
          ),
          for (var i = 0; i < vm.categories.length; i++)
            CategoryChip(
              label: CategoryStyle.shortName(vm.categories[i].name),
              semanticsLabel: vm.categories[i].name,
              icon: CategoryStyle.iconFor(vm.categories[i].name),
              accent: accents[i % accents.length],
              selected: vm.categories[i] == selected,
              onTap: () => vm.selectCategory(vm.categories[i]),
            ),
        ],
      );
    }

    return SetupSection(title: 'Category', child: body);
  }
}
