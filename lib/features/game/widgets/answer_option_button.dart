import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';

/// How an answer option is shown.
enum AnswerOptionState {
  /// Open question, tappable.
  idle,

  /// The right answer, revealed after the question is resolved.
  correct,

  /// The player's wrong pick.
  wrong,

  /// Resolved question, neither right nor picked.
  faded,

  /// Taken away by 50/50: kept in place but faded and disabled.
  removed,
}

/// One answer: a letter badge (A–D) and the option text. Colours animate
/// when the question is resolved.
class AnswerOptionButton extends StatelessWidget {
  const AnswerOptionButton({
    super.key,
    required this.letter,
    required this.text,
    required this.state,
    this.onTap,
  });

  /// "A", "B", "C" or "D".
  final String letter;
  final String text;
  final AnswerOptionState state;

  /// Null disables the button.
  final VoidCallback? onTap;

  static const _animation = Duration(milliseconds: 250);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final quiz = context.quizColors;
    final spacing = context.spacing;
    final radius = BorderRadius.circular(spacing.radiusMd);

    final (Color background, Color foreground, Color border) = switch (state) {
      AnswerOptionState.correct => (quiz.correct, quiz.onCorrect, quiz.correct),
      AnswerOptionState.wrong => (quiz.wrong, quiz.onWrong, quiz.wrong),
      _ => (colors.surfaceContainerLow, colors.onSurface, colors.outline),
    };
    final IconData? icon = switch (state) {
      AnswerOptionState.correct => Icons.check_rounded,
      AnswerOptionState.wrong => Icons.close_rounded,
      _ => null,
    };
    final dimmed =
        state == AnswerOptionState.faded || state == AnswerOptionState.removed;
    final highlighted =
        state == AnswerOptionState.correct || state == AnswerOptionState.wrong;

    return Semantics(
      button: true,
      enabled: onTap != null,
      label: switch (state) {
        AnswerOptionState.correct => 'Correct answer',
        AnswerOptionState.wrong => 'Your answer, wrong',
        AnswerOptionState.removed => 'Removed by 50/50',
        _ => null,
      },
      child: AnimatedOpacity(
        duration: _animation,
        opacity: dimmed ? 0.4 : 1,
        child: AnimatedContainer(
          duration: _animation,
          constraints: BoxConstraints(minHeight: spacing.xl + spacing.lg),
          decoration: BoxDecoration(
            color: background,
            borderRadius: radius,
            border: Border.all(color: border),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              borderRadius: radius,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: spacing.smMd,
                  vertical: spacing.sm,
                ),
                child: Row(
                  children: [
                    _LetterBadge(
                      letter: letter,
                      icon: icon,
                      highlighted: highlighted,
                      foreground: foreground,
                    ),
                    SizedBox(width: spacing.smMd),
                    Expanded(
                      child: Text(
                        text,
                        style: context.textTheme.titleMedium?.copyWith(
                          color: foreground,
                          decoration: state == AnswerOptionState.removed
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Circle with the option letter, or a check / cross once resolved.
class _LetterBadge extends StatelessWidget {
  const _LetterBadge({
    required this.letter,
    required this.icon,
    required this.highlighted,
    required this.foreground,
  });

  final String letter;
  final IconData? icon;
  final bool highlighted;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final spacing = context.spacing;
    final background = highlighted
        ? foreground.withValues(alpha: 0.25)
        : colors.primaryContainer;
    final color = highlighted ? foreground : colors.onPrimaryContainer;

    return ExcludeSemantics(
      child: CircleAvatar(
        radius: spacing.md,
        backgroundColor: background,
        child: icon != null
            ? Icon(icon, color: color, size: spacing.mdLg)
            : Text(
                letter,
                style: context.textTheme.titleSmall?.copyWith(color: color),
              ),
      ),
    );
  }
}
