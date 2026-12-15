import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/theme/app_theme.dart';

double _contrast(Color a, Color b) {
  final x = a.computeLuminance();
  final y = b.computeLuminance();
  return (max(x, y) + 0.05) / (min(x, y) + 0.05);
}

void main() {
  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    test('the circle of an off switch stands out in the $name theme', () {
      // An enabled switch that is off has no widget states. Without a colour
      // of our own, Flutter uses `outline` on `surfaceContainerHighest`.
      final thumb =
          theme.switchTheme.thumbColor?.resolve({}) ??
          theme.colorScheme.outline;
      final track =
          theme.switchTheme.trackColor?.resolve({}) ??
          theme.colorScheme.surfaceContainerHighest;

      expect(_contrast(thumb, track), greaterThanOrEqualTo(3));
    });
  }
}
