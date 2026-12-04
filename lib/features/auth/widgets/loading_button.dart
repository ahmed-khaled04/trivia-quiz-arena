import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';

/// Primary pill button that swaps its label for a spinner while [isLoading].
///
/// The button is disabled while loading or when [onPressed] is null, but
/// keeps its brand colour during loading so the spinner stays visible.
class LoadingButton extends StatelessWidget {
  const LoadingButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final spinnerSize = context.spacing.lg;

    return FilledButton(
      onPressed: isLoading ? null : onPressed,
      style: isLoading
          ? FilledButton.styleFrom(disabledBackgroundColor: colors.primary)
          : null,
      child: isLoading
          ? SizedBox.square(
              dimension: spinnerSize,
              child: CircularProgressIndicator(
                color: colors.onPrimary,
                strokeWidth: context.spacing.xs * 0.75,
                semanticsLabel: 'Loading',
              ),
            )
          : Text(label),
    );
  }
}
