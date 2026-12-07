import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';

/// Centred icon, message and optional button. Used when a pack list is
/// empty and when loading the packs failed.
class EmptyPacksView extends StatelessWidget {
  const EmptyPacksView({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;

  /// Button text; the button is only shown when [onAction] is set too.
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(spacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: spacing.xl * 2,
              color: context.colors.onSurfaceVariant,
            ),
            SizedBox(height: spacing.md),
            Text(
              title,
              textAlign: TextAlign.center,
              style: context.textTheme.titleLarge,
            ),
            SizedBox(height: spacing.sm),
            Text(
              message,
              textAlign: TextAlign.center,
              style: context.textTheme.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              SizedBox(height: spacing.lg),
              FilledButton(
                onPressed: onAction,
                // Theme buttons are full width; keep this one compact.
                style: FilledButton.styleFrom(
                  minimumSize: Size(0, spacing.xl + spacing.lg),
                ),
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
