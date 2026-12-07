import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';
import '../../../core/widgets/info_pill.dart';

/// Greeting row at the top of Home: avatar, "Hi, name" and a points pill.
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.name,
    required this.initial,
    required this.totalScore,
    this.onAvatarTap,
    this.trailing,
  });

  final String name;
  final String initial;
  final int totalScore;

  /// Called when the avatar is tapped (opens the profile).
  final VoidCallback? onAvatarTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final spacing = context.spacing;
    final textTheme = context.textTheme;

    Widget greeting(Widget? actions) => Row(
      children: [
        Tooltip(
          message: 'Profile',
          child: InkWell(
            onTap: onAvatarTap,
            customBorder: const CircleBorder(),
            child: CircleAvatar(
              radius: spacing.lg,
              backgroundColor: colors.primary,
              child: Text(
                initial,
                style: textTheme.titleLarge?.copyWith(color: colors.onPrimary),
              ),
            ),
          ),
        ),
        SizedBox(width: spacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hi, $name 👋',
                style: textTheme.headlineSmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                'Ready for a quiz?',
                style: textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        SizedBox(width: spacing.sm),
        InfoPill(
          icon: Icons.star_rounded,
          label: _format(totalScore),
          color: colors.secondary,
          labelColor: colors.onSurface,
          textStyle: textTheme.titleSmall,
          semanticsLabel: '$totalScore points',
        ),
        ?actions,
      ],
    );

    final actions = trailing;
    if (actions == null) return greeting(null);

    return LayoutBuilder(
      builder: (context, constraints) {
        // Keep room for the greeting and score when the header is narrow.
        if (constraints.maxWidth >= 360) return greeting(actions);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            greeting(null),
            Align(alignment: AlignmentDirectional.centerEnd, child: actions),
          ],
        );
      },
    );
  }

  /// 18450 -> "18,450".
  static String _format(int value) {
    final digits = value.abs().toString();
    final buffer = StringBuffer(value < 0 ? '-' : '');
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }
}
