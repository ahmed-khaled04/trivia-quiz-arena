import 'package:flutter/material.dart';

import 'app_palette.dart';

/// Game-specific colours that Material's ColorScheme has no slot for:
/// correct / wrong answer highlights, the timer warning and category tiles.
///
/// Read it in a widget with `context.quizColors` (see theme_context.dart).
@immutable
class QuizColors extends ThemeExtension<QuizColors> {
  const QuizColors({
    required this.correct,
    required this.onCorrect,
    required this.wrong,
    required this.onWrong,
    required this.timerWarning,
    required this.categoryAccents,
    required this.medals,
  });

  static const light = QuizColors(
    correct: AppPalette.success,
    onCorrect: AppPalette.white,
    wrong: AppPalette.error,
    onWrong: AppPalette.white,
    timerWarning: AppPalette.warning,
    categoryAccents: AppPalette.categoryAccents,
    medals: [AppPalette.gold, AppPalette.silver, AppPalette.bronze],
  );

  // The kit uses the same vivid status colours in dark mode.
  static const dark = light;

  /// Background of an answer the player got right.
  final Color correct;

  /// Text / icon colour on top of [correct].
  final Color onCorrect;

  /// Background of an answer the player got wrong.
  final Color wrong;

  /// Text / icon colour on top of [wrong].
  final Color onWrong;

  /// Countdown colour when only a few seconds are left.
  final Color timerWarning;

  /// Colours for category tiles; pick one with `categoryAccents[i % length]`.
  final List<Color> categoryAccents;

  /// Leaderboard medal colours: `medals[0]` gold, `[1]` silver, `[2]` bronze.
  final List<Color> medals;

  @override
  QuizColors copyWith({
    Color? correct,
    Color? onCorrect,
    Color? wrong,
    Color? onWrong,
    Color? timerWarning,
    List<Color>? categoryAccents,
    List<Color>? medals,
  }) {
    return QuizColors(
      correct: correct ?? this.correct,
      onCorrect: onCorrect ?? this.onCorrect,
      wrong: wrong ?? this.wrong,
      onWrong: onWrong ?? this.onWrong,
      timerWarning: timerWarning ?? this.timerWarning,
      categoryAccents: categoryAccents ?? this.categoryAccents,
      medals: medals ?? this.medals,
    );
  }

  @override
  QuizColors lerp(ThemeExtension<QuizColors>? other, double t) {
    if (other is! QuizColors) return this;
    return QuizColors(
      correct: Color.lerp(correct, other.correct, t)!,
      onCorrect: Color.lerp(onCorrect, other.onCorrect, t)!,
      wrong: Color.lerp(wrong, other.wrong, t)!,
      onWrong: Color.lerp(onWrong, other.onWrong, t)!,
      timerWarning: Color.lerp(timerWarning, other.timerWarning, t)!,
      categoryAccents: t < 0.5 ? categoryAccents : other.categoryAccents,
      medals: t < 0.5 ? medals : other.medals,
    );
  }
}
