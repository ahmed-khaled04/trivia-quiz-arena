import 'package:flutter/material.dart';

import '../theme/theme_context.dart';

/// Rounded square with a faint tint of [color] behind an icon in [color].
///
/// Used for game mode tiles, the streak flame and similar feature icons.
class TintedIconBadge extends StatelessWidget {
  const TintedIconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.tintColor,
    this.iconSize,
  });

  final IconData icon;

  /// Icon colour; also the background tint unless [tintColor] is set.
  final Color color;

  /// Base colour of the background tint, when it differs from [color].
  final Color? tintColor;

  /// Icon size; defaults to `spacing.lg + spacing.xs`.
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: (tintColor ?? color).withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(spacing.radiusMd),
      ),
      child: Padding(
        padding: EdgeInsets.all(spacing.smMd),
        child: Icon(
          icon,
          color: color,
          size: iconSize ?? spacing.lg + spacing.xs,
        ),
      ),
    );
  }
}
