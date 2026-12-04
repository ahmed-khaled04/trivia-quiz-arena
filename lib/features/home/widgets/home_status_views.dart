import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';

/// Full-area spinner shown while Home loads for the first time.
class HomeLoadingView extends StatelessWidget {
  const HomeLoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
  }
}

/// Error message with a retry button. Scrollable so pull-to-refresh also
/// works on it.
class HomeErrorView extends StatelessWidget {
  const HomeErrorView({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(spacing.lg),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (constraints.maxHeight - spacing.lg * 2).clamp(
              0,
              double.infinity,
            ),
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.cloud_off_rounded,
                  size: spacing.xl * 2,
                  color: context.colors.onSurfaceVariant,
                ),
                SizedBox(height: spacing.md),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: context.textTheme.bodyLarge,
                ),
                SizedBox(height: spacing.lg),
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
        ),
      ),
    );
  }
}
