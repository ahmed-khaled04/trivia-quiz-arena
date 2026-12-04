import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';

/// A titled block on the setup screen: heading row (with an optional
/// [trailing] widget) above [child].
///
/// With [boxed] the content sits in a rounded card, for compact controls
/// such as the difficulty chips or the question slider.
class SetupSection extends StatelessWidget {
  const SetupSection({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
    this.boxed = false,
  });

  final String title;
  final Widget child;
  final Widget? trailing;
  final bool boxed;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: context.textTheme.titleLarge,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (trailing != null) ...[SizedBox(width: spacing.sm), trailing!],
          ],
        ),
        SizedBox(height: spacing.smMd),
        if (boxed)
          Card(
            child: Padding(padding: EdgeInsets.all(spacing.md), child: child),
          )
        else
          child,
      ],
    );
  }
}

/// Inline spinner or error-with-retry used by the category and pack lists.
class SetupLoadState extends StatelessWidget {
  const SetupLoadState({super.key, this.errorMessage, this.onRetry});

  /// Null shows the spinner.
  final String? errorMessage;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final error = errorMessage;

    if (error == null) {
      return Padding(
        padding: EdgeInsets.all(spacing.xl),
        child: const Center(child: CircularProgressIndicator()),
      );
    }
    return Card(
      child: Padding(
        padding: EdgeInsets.all(spacing.mdLg),
        child: Column(
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: spacing.xl + spacing.md,
              color: context.colors.onSurfaceVariant,
            ),
            SizedBox(height: spacing.smMd),
            Text(
              error,
              textAlign: TextAlign.center,
              style: context.textTheme.bodyLarge,
            ),
            SizedBox(height: spacing.md),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again'),
              // Theme buttons are full width; keep this one compact.
              style: FilledButton.styleFrom(
                minimumSize: Size(0, spacing.xl + spacing.lg),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
