import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/game/game_engine.dart';
import '../../../core/theme/theme_context.dart';
import '../view_models/game_view_model.dart';
import 'answer_option_button.dart';

/// The four answer options: one column on phones, a 2×2 grid when [grid].
///
/// All four slots always stay in place; options removed by 50/50 are shown
/// faded and disabled so nothing jumps around.
class AnswerOptions extends StatelessWidget {
  const AnswerOptions({super.key, required this.grid});

  /// 2×2 grid (tablets, landscape) instead of a single column.
  final bool grid;

  static const letters = ['A', 'B', 'C', 'D'];

  @override
  Widget build(BuildContext context) {
    // Rebuild on a new question, a 50/50 (fewer visible options) or an
    // answer; not on every timer tick.
    final (question, _, outcome) = context.select(
      (GameViewModel vm) =>
          (vm.currentQuestion, vm.visibleOptions.length, vm.lastOutcome),
    );
    final spacing = context.spacing;
    final vm = context.read<GameViewModel>();
    final options = question?.options ?? const <String>[];
    final visibleSet = vm.visibleOptions.toSet();
    final showCorrect = vm.config?.showCorrectAnswer ?? true;
    final vibrate = vm.config?.vibrateOnAnswer ?? false;

    void pick(String text) {
      if (vibrate) HapticFeedback.mediumImpact();
      vm.selectAnswer(text);
    }

    Widget option(int i) {
      final text = options[i];
      final state = _stateOf(
        text,
        visibleSet.contains(text),
        outcome,
        showCorrect,
      );
      return AnswerOptionButton(
        key: ValueKey('answer-option-$i'),
        letter: letters[i % letters.length],
        text: text,
        state: state,
        onTap: state == AnswerOptionState.idle ? () => pick(text) : null,
      );
    }

    if (!grid) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < options.length; i++) ...[
            if (i > 0) SizedBox(height: spacing.smMd),
            option(i),
          ],
        ],
      );
    }

    // Rows of two that share a height, like the Home game-mode grid, so
    // long answers wrap instead of overflowing.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < options.length; i += 2) ...[
          if (i > 0) SizedBox(height: spacing.smMd),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: option(i)),
                SizedBox(width: spacing.smMd),
                Expanded(
                  child: i + 1 < options.length
                      ? option(i + 1)
                      : const SizedBox(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  static AnswerOptionState _stateOf(
    String option,
    bool visible,
    AnswerOutcome? outcome,
    bool showCorrect,
  ) {
    if (outcome == null) {
      return visible ? AnswerOptionState.idle : AnswerOptionState.removed;
    }
    // A missed question only reveals the right answer when the player
    // wants it (Gameplay Preferences).
    final reveal = outcome.isCorrect || showCorrect;
    if (option == outcome.correctAnswer && reveal) {
      return AnswerOptionState.correct;
    }
    if (option == outcome.chosenAnswer) return AnswerOptionState.wrong;
    return visible ? AnswerOptionState.faded : AnswerOptionState.removed;
  }
}
