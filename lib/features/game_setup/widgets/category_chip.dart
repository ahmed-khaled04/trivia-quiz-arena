import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';

/// Compact, colourful pill for one category: accent-coloured icon and short
/// name on a faint [accent] tint; filled with [accent] plus a check when
/// [selected].
class CategoryChip extends StatelessWidget {
  const CategoryChip({
    super.key,
    required this.label,
    required this.icon,
    required this.accent,
    required this.selected,
    required this.onTap,
    this.semanticsLabel,
  });

  final String label;
  final IconData icon;

  /// Chip colour, from `quizColors.categoryAccents`.
  final Color accent;
  final bool selected;
  final VoidCallback onTap;

  /// Full category name for screen readers when [label] is shortened.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final colors = context.colors;
    final onAccent = colors.onPrimary;
    final iconSize = spacing.mdLg;

    return Semantics(
      button: true,
      selected: selected,
      label: semanticsLabel ?? label,
      excludeSemantics: true,
      child: Material(
        color: selected ? accent : accent.withValues(alpha: 0.14),
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            // The check replaces the icon, so the chip never changes width.
            padding: EdgeInsetsDirectional.fromSTEB(
              spacing.smMd,
              spacing.sm,
              spacing.md,
              spacing.sm,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  selected ? Icons.check_circle_rounded : icon,
                  size: iconSize,
                  color: selected ? onAccent : accent,
                ),
                SizedBox(width: spacing.sm),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textTheme.labelLarge?.copyWith(
                      color: selected ? onAccent : colors.onSurface,
                    ),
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
