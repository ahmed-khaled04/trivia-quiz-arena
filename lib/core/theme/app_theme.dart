import 'package:flutter/material.dart';

import 'app_palette.dart';
import 'app_spacing.dart';
import 'quiz_colors.dart';

/// Builds the app's custom Material 3 light and dark themes.
///
/// Style: vivid purple brand colour, Nunito font, pill-shaped buttons with a
/// soft coloured shadow, clean white (light) / near-black (dark) surfaces.
class AppTheme {
  AppTheme._();

  static const String _fontFamily = 'Nunito';

  static ThemeData get light => _build(_lightScheme);
  static ThemeData get dark => _build(_darkScheme);

  static final ColorScheme _lightScheme =
      ColorScheme.fromSeed(seedColor: AppPalette.primary).copyWith(
        primary: AppPalette.primary,
        onPrimary: AppPalette.white,
        primaryContainer: AppPalette.primarySoft,
        onPrimaryContainer: AppPalette.primary,
        secondary: AppPalette.accent,
        onSecondary: AppPalette.white,
        error: AppPalette.error,
        onError: AppPalette.white,
        surface: AppPalette.white,
        onSurface: AppPalette.grey900,
        onSurfaceVariant: AppPalette.grey700,
        surfaceContainerLowest: AppPalette.white,
        surfaceContainerLow: AppPalette.grey50,
        surfaceContainer: AppPalette.grey100,
        surfaceContainerHigh: AppPalette.grey200,
        surfaceContainerHighest: AppPalette.grey200,
        outline: AppPalette.grey300,
        outlineVariant: AppPalette.grey200,
      );

  static final ColorScheme _darkScheme =
      ColorScheme.fromSeed(
        seedColor: AppPalette.primary,
        brightness: Brightness.dark,
      ).copyWith(
        primary: AppPalette.primary,
        onPrimary: AppPalette.white,
        primaryContainer: AppPalette.primarySoftDark,
        onPrimaryContainer: AppPalette.primaryLight,
        secondary: AppPalette.accent,
        onSecondary: AppPalette.white,
        error: AppPalette.error,
        onError: AppPalette.white,
        surface: AppPalette.dark1,
        onSurface: AppPalette.white,
        onSurfaceVariant: AppPalette.grey300,
        surfaceContainerLowest: AppPalette.dark1,
        surfaceContainerLow: AppPalette.dark2,
        surfaceContainer: AppPalette.dark2,
        surfaceContainerHigh: AppPalette.dark3,
        surfaceContainerHighest: AppPalette.dark4,
        outline: AppPalette.dark4,
        outlineVariant: AppPalette.dark3,
      );

  static ThemeData _build(ColorScheme scheme) {
    final isLight = scheme.brightness == Brightness.light;

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: _fontFamily,
    );

    final textTheme = _buildTextTheme(base.textTheme);
    const spacing = AppSpacing.regular;
    final buttonSize = Size.fromHeight(spacing.xl + spacing.lg);
    final fieldRadius = BorderRadius.circular(spacing.radiusMd);

    return base.copyWith(
      textTheme: textTheme,
      scaffoldBackgroundColor: scheme.surface,
      extensions: <ThemeExtension<dynamic>>[
        spacing,
        isLight ? QuizColors.light : QuizColors.dark,
      ],
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: isLight ? scheme.surface : scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(spacing.radiusLg),
          side: isLight
              ? BorderSide(color: scheme.outlineVariant)
              : BorderSide.none,
        ),
      ),
      // Main call-to-action: purple pill with a soft purple glow.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: buttonSize,
          shape: const StadiumBorder(),
          elevation: 6,
          shadowColor: scheme.primary.withValues(alpha: 0.5),
          textStyle: textTheme.titleMedium,
        ),
      ),
      // Secondary action: soft purple pill, no border.
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonSize,
          shape: const StadiumBorder(),
          side: BorderSide.none,
          backgroundColor: scheme.primaryContainer,
          foregroundColor: scheme.onPrimaryContainer,
          textStyle: textTheme.titleMedium,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          textStyle: textTheme.labelLarge,
        ),
      ),
      // Grey field that turns soft purple with a purple border when focused.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.focused)
              ? scheme.primaryContainer
              // Dark cards use surfaceContainerLow, so fields step one level
              // up to stay visible inside them.
              : isLight
              ? scheme.surfaceContainerLow
              : scheme.surfaceContainerHigh,
        ),
        contentPadding: EdgeInsets.symmetric(
          horizontal: spacing.mdLg,
          vertical: spacing.mdLg,
        ),
        hintStyle: textTheme.bodyLarge?.copyWith(color: AppPalette.grey500),
        border: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(color: scheme.error, width: 1.5),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide(color: scheme.primary, width: 1.5),
        backgroundColor: scheme.surface,
        selectedColor: scheme.primary,
        // White text on a selected (purple) chip, purple text otherwise.
        labelStyle: textTheme.labelLarge?.copyWith(
          color: WidgetStateColor.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? scheme.onPrimary
                : scheme.primary,
          ),
        ),
        showCheckmark: false,
      ),
      // Thick rounded track, big round thumb, never any tick dots (even with
      // divisions), and a purple bubble with the value while dragging.
      sliderTheme: SliderThemeData(
        trackHeight: spacing.sm,
        activeTrackColor: scheme.primary,
        inactiveTrackColor: scheme.surfaceContainerHigh,
        disabledActiveTrackColor: scheme.onSurface.withValues(alpha: 0.38),
        disabledInactiveTrackColor: scheme.surfaceContainerHigh,
        trackShape: const RoundedRectSliderTrackShape(),
        tickMarkShape: SliderTickMarkShape.noTickMark,
        activeTickMarkColor: scheme.primary.withValues(alpha: 0),
        inactiveTickMarkColor: scheme.primary.withValues(alpha: 0),
        thumbColor: scheme.primary,
        thumbShape: RoundSliderThumbShape(
          enabledThumbRadius: spacing.smMd,
          elevation: spacing.xs / 2,
          pressedElevation: spacing.xs,
        ),
        overlayColor: scheme.primary.withValues(alpha: 0.14),
        overlayShape: RoundSliderOverlayShape(overlayRadius: spacing.lg),
        showValueIndicator: ShowValueIndicator.onDrag,
        valueIndicatorShape: const RoundedRectSliderValueIndicatorShape(),
        valueIndicatorColor: scheme.primary,
        valueIndicatorTextStyle: textTheme.labelLarge?.copyWith(
          color: scheme.onPrimary,
        ),
      ),
      // The default circle of an off switch is `outline`, which is (almost) the
      // same colour as the track here. Other states keep their defaults.
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ||
                  states.contains(WidgetState.disabled)
              ? null
              : scheme.onSurfaceVariant,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.surfaceContainerHigh,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primaryContainer,
        labelTextStyle: WidgetStatePropertyAll(textTheme.labelMedium),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// Material 3 type scale in Nunito, with heavier weights for the playful,
  /// chunky look of a game UI.
  static TextTheme _buildTextTheme(TextTheme base) {
    return base.copyWith(
      displayLarge: base.displayLarge?.copyWith(fontWeight: FontWeight.w800),
      displayMedium: base.displayMedium?.copyWith(fontWeight: FontWeight.w800),
      displaySmall: base.displaySmall?.copyWith(fontWeight: FontWeight.w800),
      headlineLarge: base.headlineLarge?.copyWith(fontWeight: FontWeight.w800),
      headlineMedium: base.headlineMedium?.copyWith(
        fontWeight: FontWeight.w800,
      ),
      headlineSmall: base.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
      titleLarge: base.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: base.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      titleSmall: base.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      bodyLarge: base.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
      bodyMedium: base.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
      labelLarge: base.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      labelMedium: base.labelMedium?.copyWith(fontWeight: FontWeight.w600),
    );
  }
}
