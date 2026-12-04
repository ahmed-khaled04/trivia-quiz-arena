import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';

/// Size presets for [AppLogo].
enum AppLogoSize { small, large }

/// The Quiz Arena logo mark: a quiz icon on a rounded brand-coloured tile.
///
/// Set [onBrand] when drawing it on a brand (primary) background; the tile
/// then turns light and the icon purple.
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = AppLogoSize.large,
    this.onBrand = false,
  });

  final AppLogoSize size;
  final bool onBrand;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final colors = context.colors;
    final isLarge = size == AppLogoSize.large;

    final tileSize = isLarge ? spacing.xl * 3 + spacing.lg : spacing.xl * 2;
    final iconSize = isLarge ? spacing.xl * 2 : spacing.xl + spacing.sm;
    final radius = isLarge ? spacing.radiusLg + spacing.sm : spacing.radiusMd;
    final background = onBrand ? colors.onPrimary : colors.primary;
    final foreground = onBrand ? colors.primary : colors.onPrimary;

    return Container(
      width: tileSize,
      height: tileSize,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: colors.primary.withValues(alpha: onBrand ? 0.6 : 0.35),
            blurRadius: isLarge ? spacing.lg : spacing.md,
            offset: Offset(0, isLarge ? spacing.sm : spacing.xs),
          ),
        ],
      ),
      child: Icon(Icons.quiz_rounded, size: iconSize, color: foreground),
    );
  }
}
