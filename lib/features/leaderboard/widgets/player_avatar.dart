import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';

/// A circle with the first letter of [nickname] on a faint tint of [color],
/// ringed in [color].
class PlayerAvatar extends StatelessWidget {
  const PlayerAvatar({
    super.key,
    required this.nickname,
    required this.color,
    this.radius,
  });

  final String nickname;

  /// Ring colour; also the base of the background tint.
  final Color color;

  /// Circle radius; defaults to `spacing.mdLg`.
  final double? radius;

  /// Upper-case first letter of [nickname], or "?" when it is empty.
  static String initialOf(String nickname) {
    final name = nickname.trim();
    if (name.isEmpty) return '?';
    return String.fromCharCode(name.runes.first).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final size = (radius ?? context.spacing.mdLg) * 2;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.18),
        border: Border.all(color: color, width: 2),
      ),
      child: Text(
        initialOf(nickname),
        style: context.textTheme.titleMedium?.copyWith(
          color: context.colors.onSurface,
        ),
      ),
    );
  }
}
