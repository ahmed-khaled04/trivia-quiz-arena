import 'package:flutter/material.dart';

import '../../../core/constants/app_brand.dart';
import '../../../core/theme/theme_context.dart';
import 'app_logo.dart';

/// Left-hand brand panel of the wide (tablet / landscape) auth layout:
/// large logo, app name and tagline on a soft brand background.
class BrandPanel extends StatelessWidget {
  const BrandPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final colors = context.colors;
    final textTheme = context.textTheme;

    return ColoredBox(
      color: colors.primaryContainer,
      child: SafeArea(
        right: false,
        child: Center(
          // Scrolls on very short landscape windows instead of overflowing.
          child: SingleChildScrollView(
            padding: EdgeInsets.all(spacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppLogo(),
                SizedBox(height: spacing.lg),
                Text(
                  AppBrand.name,
                  textAlign: TextAlign.center,
                  style: textTheme.headlineMedium?.copyWith(
                    color: colors.onPrimaryContainer,
                  ),
                ),
                SizedBox(height: spacing.sm),
                Text(
                  AppBrand.tagline,
                  textAlign: TextAlign.center,
                  style: textTheme.titleMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
