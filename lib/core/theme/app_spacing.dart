import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

@immutable
class AppSpacing extends ThemeExtension<AppSpacing> {
  const AppSpacing({
    required this.xs,
    required this.sm,
    required this.md,
    required this.lg,
    required this.xl,
    required this.smMd,
    required this.mdLg,
    required this.maxContentWidth,
    required this.radiusSm,
    required this.radiusMd,
    required this.radiusLg,
  });

  /// Default values, shared by the light and dark themes.
  static const regular = AppSpacing(
    xs: 4,
    sm: 8,
    md: 16,
    lg: 24,
    xl: 32,
    smMd: 12,
    mdLg: 20,
    maxContentWidth: 1200,
    radiusSm: 8,
    radiusMd: 16,
    radiusLg: 24,
  );

  final double xs;
  final double sm;
  final double md;
  final double lg;
  final double xl;

  /// Between [sm] and [md] (12): gaps inside cards, icon badge padding.
  final double smMd;

  /// Between [md] and [lg] (20): screen padding, gaps between cards.
  final double mdLg;

  /// Widest a screen's content may grow on large tablets (1200).
  final double maxContentWidth;

  final double radiusSm;
  final double radiusMd;
  final double radiusLg;

  @override
  AppSpacing copyWith({
    double? xs,
    double? sm,
    double? md,
    double? lg,
    double? xl,
    double? smMd,
    double? mdLg,
    double? maxContentWidth,
    double? radiusSm,
    double? radiusMd,
    double? radiusLg,
  }) {
    return AppSpacing(
      xs: xs ?? this.xs,
      sm: sm ?? this.sm,
      md: md ?? this.md,
      lg: lg ?? this.lg,
      xl: xl ?? this.xl,
      smMd: smMd ?? this.smMd,
      mdLg: mdLg ?? this.mdLg,
      maxContentWidth: maxContentWidth ?? this.maxContentWidth,
      radiusSm: radiusSm ?? this.radiusSm,
      radiusMd: radiusMd ?? this.radiusMd,
      radiusLg: radiusLg ?? this.radiusLg,
    );
  }

  /// Used by Flutter to animate smoothly when the theme changes.
  @override
  AppSpacing lerp(ThemeExtension<AppSpacing>? other, double t) {
    if (other is! AppSpacing) return this;
    return AppSpacing(
      xs: lerpDouble(xs, other.xs, t)!,
      sm: lerpDouble(sm, other.sm, t)!,
      md: lerpDouble(md, other.md, t)!,
      lg: lerpDouble(lg, other.lg, t)!,
      xl: lerpDouble(xl, other.xl, t)!,
      smMd: lerpDouble(smMd, other.smMd, t)!,
      mdLg: lerpDouble(mdLg, other.mdLg, t)!,
      maxContentWidth: lerpDouble(maxContentWidth, other.maxContentWidth, t)!,
      radiusSm: lerpDouble(radiusSm, other.radiusSm, t)!,
      radiusMd: lerpDouble(radiusMd, other.radiusMd, t)!,
      radiusLg: lerpDouble(radiusLg, other.radiusLg, t)!,
    );
  }
}
