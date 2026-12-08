import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';
import '../../../core/widgets/info_pill.dart';
import 'player_avatar.dart';

/// Top of the Profile: a big avatar, the nickname and a "Guest" badge for
/// guest sessions.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    super.key,
    required this.nickname,
    required this.isGuest,
  });

  final String nickname;
  final bool isGuest;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final spacing = context.spacing;

    return Column(
      children: [
        PlayerAvatar(
          nickname: nickname,
          color: colors.primary,
          radius: spacing.xl + spacing.sm,
        ),
        SizedBox(height: spacing.smMd),
        Text(
          nickname,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.textTheme.headlineSmall,
        ),
        if (isGuest) ...[
          SizedBox(height: spacing.sm),
          InfoPill(
            icon: Icons.person_outline_rounded,
            label: 'Guest',
            color: colors.onSurfaceVariant,
          ),
        ],
      ],
    );
  }
}
