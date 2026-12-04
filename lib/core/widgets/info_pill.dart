import 'package:flutter/material.dart';

import '../theme/theme_context.dart';

/// Stadium-shaped chip with a faint tint of [color], an icon and a label.
///
/// For read-only info (points, difficulty, question count). Not tappable.
class InfoPill extends StatelessWidget {
  const InfoPill({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    this.labelColor,
    this.textStyle,
    this.semanticsLabel,
  });

  final IconData icon;
  final String label;

  /// Icon colour and base of the background tint.
  final Color color;

  /// Label colour; defaults to [color].
  final Color? labelColor;

  /// Label style; defaults to `textTheme.labelMedium`.
  final TextStyle? textStyle;

  /// Screen-reader text replacing [label], e.g. "18450 points".
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final style = (textStyle ?? context.textTheme.labelMedium)?.copyWith(
      color: labelColor ?? color,
    );

    return Semantics(
      label: semanticsLabel,
      excludeSemantics: semanticsLabel != null,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: const StadiumBorder(),
          color: color.withValues(alpha: 0.18),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: spacing.smMd,
            vertical: spacing.xs,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: spacing.mdLg, color: color),
              SizedBox(width: spacing.xs),
              Flexible(
                child: Text(
                  label,
                  style: style,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
