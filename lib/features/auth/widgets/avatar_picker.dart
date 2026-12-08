import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';

/// A preset avatar: an icon shown on a tinted circle.
class AvatarOption {
  const AvatarOption(this.id, this.label, this.icon);

  /// Stored in `Player.avatarId`; never change an existing id.
  final String id;

  /// Name read by screen readers and shown as a tooltip.
  final String label;
  final IconData icon;
}

/// The preset avatars players can pick from.
abstract final class Avatars {
  static const all = <AvatarOption>[
    AvatarOption('rocket', 'Rocket', Icons.rocket_launch_rounded),
    AvatarOption('brain', 'Brain', Icons.psychology_rounded),
    AvatarOption('trophy', 'Trophy', Icons.emoji_events_rounded),
    AvatarOption('star', 'Star', Icons.star_rounded),
    AvatarOption('bolt', 'Lightning', Icons.bolt_rounded),
    AvatarOption('gamepad', 'Gamepad', Icons.sports_esports_rounded),
    AvatarOption('paw', 'Paw', Icons.pets_rounded),
    AvatarOption('music', 'Music', Icons.music_note_rounded),
    AvatarOption('science', 'Science', Icons.science_rounded),
    AvatarOption('globe', 'Globe', Icons.public_rounded),
    AvatarOption('fire', 'Fire', Icons.local_fire_department_rounded),
    AvatarOption('sparkles', 'Sparkles', Icons.auto_awesome_rounded),
  ];

  /// Position of [id] in [all], or -1 when it is null or unknown.
  static int indexOf(String? id) => all.indexWhere((a) => a.id == id);
}

/// Accent colour of the avatar at [index], taken from the theme's category
/// colours so avatars look right in light and dark mode.
Color _accentFor(BuildContext context, int index) {
  final accents = context.quizColors.categoryAccents;
  return accents[index % accents.length];
}

/// The player's avatar: their preset icon, or the first letter of their
/// nickname when they have not picked one.
class PlayerAvatar extends StatelessWidget {
  const PlayerAvatar({
    super.key,
    required this.nickname,
    this.avatarId,
    this.radius = 20,
  });

  final String nickname;
  final String? avatarId;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final index = Avatars.indexOf(avatarId);

    if (index < 0) {
      final trimmed = nickname.trim();
      return CircleAvatar(
        radius: radius,
        backgroundColor: colors.primary,
        child: Text(
          trimmed.isEmpty ? '?' : trimmed[0].toUpperCase(),
          style: context.textTheme.titleMedium?.copyWith(
            color: colors.onPrimary,
            fontSize: radius * 0.9,
          ),
        ),
      );
    }

    final option = Avatars.all[index];
    final accent = _accentFor(context, index);
    return Semantics(
      label: '${option.label} avatar',
      child: CircleAvatar(
        radius: radius,
        backgroundColor: accent.withValues(alpha: 0.18),
        child: Icon(option.icon, color: accent, size: radius * 1.1),
      ),
    );
  }
}

/// Grid of the preset avatars; the selected one has a ring around it.
class AvatarPicker extends StatelessWidget {
  const AvatarPicker({
    super.key,
    required this.selectedId,
    required this.onSelected,
  });

  final String? selectedId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;

    return Wrap(
      spacing: spacing.smMd,
      runSpacing: spacing.smMd,
      children: [
        for (final (index, option) in Avatars.all.indexed)
          _AvatarTile(
            option: option,
            accent: _accentFor(context, index),
            selected: option.id == selectedId,
            onTap: () => onSelected(option.id),
          ),
      ],
    );
  }
}

class _AvatarTile extends StatelessWidget {
  const _AvatarTile({
    required this.option,
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final AvatarOption option;
  final Color accent;
  final bool selected;
  final VoidCallback onTap;

  static const double _radius = 26;
  static const double _ring = 3;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      button: true,
      selected: selected,
      label: option.label,
      // The tap is declared here because excludeSemantics hides the
      // InkWell's own action from screen readers.
      onTap: onTap,
      excludeSemantics: true,
      child: Tooltip(
        message: option.label,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? colors.primary : Colors.transparent,
                width: _ring,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(_ring),
              child: CircleAvatar(
                radius: _radius,
                backgroundColor: accent.withValues(alpha: 0.18),
                child: Icon(option.icon, color: accent, size: _radius),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
