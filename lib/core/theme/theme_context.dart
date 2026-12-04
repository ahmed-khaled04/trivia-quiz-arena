import 'package:flutter/material.dart';

import 'app_spacing.dart';
import 'quiz_colors.dart';

/// Short-hands so widgets can read theme values without repeating
/// `Theme.of(context)...` everywhere.
///
/// Example: `Padding(padding: EdgeInsets.all(context.spacing.md))`.
extension ThemeContext on BuildContext {
  ThemeData get theme => Theme.of(this);
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get textTheme => Theme.of(this).textTheme;
  AppSpacing get spacing => Theme.of(this).extension<AppSpacing>()!;
  QuizColors get quizColors => Theme.of(this).extension<QuizColors>()!;
}
