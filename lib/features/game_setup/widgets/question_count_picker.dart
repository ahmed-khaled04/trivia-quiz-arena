import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/game/game_config.dart';
import '../../../core/theme/theme_context.dart';
import '../view_models/game_setup_view_model.dart';
import 'setup_section.dart';

/// Number of questions as one card: a big count, a tick-free slider that
/// moves in steps of [step] (styled by the app's `sliderTheme`) and evenly
/// spread quick picks.
class QuestionCountPicker extends StatelessWidget {
  const QuestionCountPicker({super.key});

  /// Key of the quick-pick button for [count] (used by tests).
  static Key quickPickKey(int count) => ValueKey('quick-count-$count');

  /// The slider moves 5 questions at a time (5, 10, 15 … 50).
  static const step = 5;

  @override
  Widget build(BuildContext context) {
    final count = context.select<GameSetupViewModel, int>(
      (vm) => vm.questionCount,
    );
    final vm = context.read<GameSetupViewModel>();
    final spacing = context.spacing;
    const min = GameConfig.minQuestions;
    const max = GameConfig.maxQuestions;

    return SetupSection(
      title: 'Questions',
      boxed: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CountDisplay(count: count),
          SizedBox(height: spacing.sm),
          Slider(
            value: count.toDouble(),
            min: min.toDouble(),
            max: max.toDouble(),
            // Steps of 5 (5 … 50 → 9 divisions); the theme hides the ticks.
            divisions: (max - min) ~/ step,
            label: '$count',
            semanticFormatterCallback: (v) => '${v.round()} questions',
            onChanged: (v) => vm.setQuestionCount(v.round()),
          ),
          SizedBox(height: spacing.xs),
          Row(
            children: [
              for (final (i, quick)
                  in GameSetupViewModel.quickCounts.indexed) ...[
                if (i > 0) SizedBox(width: spacing.sm),
                Expanded(
                  child: _QuickPick(
                    key: quickPickKey(quick),
                    value: quick,
                    selected: quick == count,
                    onTap: () => vm.setQuestionCount(quick),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Big bold number with "questions" underneath.
class _CountDisplay extends StatelessWidget {
  const _CountDisplay({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;

    return Semantics(
      label: '$count questions',
      excludeSemantics: true,
      liveRegion: true,
      child: Column(
        children: [
          Text(
            '$count',
            style: textTheme.displaySmall?.copyWith(
              color: context.colors.primary,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            count == 1 ? 'question' : 'questions',
            style: textTheme.labelLarge?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// One evenly sized quick-pick pill (5 · 10 · 20 · 30 · 50).
class _QuickPick extends StatelessWidget {
  const _QuickPick({
    super.key,
    required this.value,
    required this.selected,
    required this.onTap,
  });

  final int value;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final spacing = context.spacing;

    return Semantics(
      button: true,
      selected: selected,
      label: '$value questions',
      excludeSemantics: true,
      child: Material(
        color: selected ? colors.primary : colors.primaryContainer,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: spacing.sm),
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              maxLines: 1,
              style: context.textTheme.labelLarge?.copyWith(
                color: selected ? colors.onPrimary : colors.onPrimaryContainer,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
