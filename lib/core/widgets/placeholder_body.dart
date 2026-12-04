import 'package:flutter/material.dart';

import '../theme/theme_context.dart';

/// One navigation button on a [PlaceholderBody].
class PlaceholderAction {
  const PlaceholderAction(this.label, this.onPressed, {this.primary = false});

  final String label;
  final VoidCallback onPressed;

  /// Primary actions use a filled button, the others an outlined one.
  final bool primary;
}

/// TEMPORARY body for screens that are not built yet: a centred description
/// plus buttons to walk the navigation flow. Remove once all screens exist.
class PlaceholderBody extends StatelessWidget {
  const PlaceholderBody({
    super.key,
    required this.description,
    this.actions = const [],
    this.children = const [],
  });

  final String description;
  final List<PlaceholderAction> actions;

  /// Extra widgets shown between the description and the buttons.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(spacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              description,
              textAlign: TextAlign.center,
              style: context.textTheme.bodyLarge,
            ),
            for (final child in children) ...[
              SizedBox(height: spacing.lg),
              child,
            ],
            if (actions.isNotEmpty) SizedBox(height: spacing.lg),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: spacing.sm,
              runSpacing: spacing.sm,
              children: [
                for (final action in actions)
                  action.primary
                      ? FilledButton(
                          onPressed: action.onPressed,
                          child: Text(action.label),
                        )
                      : OutlinedButton(
                          onPressed: action.onPressed,
                          child: Text(action.label),
                        ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
