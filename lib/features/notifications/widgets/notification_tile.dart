import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';
import '../../../core/widgets/tinted_icon_badge.dart';
import '../../../data/models/app_notification.dart';

class NotificationTile extends StatelessWidget {
  const NotificationTile({
    super.key,
    required this.notification,
    required this.now,
  });

  final AppNotification notification;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final colors = context.colors;
    final textTheme = context.textTheme;
    final isRead = notification.isRead;
    final icon = switch (notification.type) {
      AppNotificationType.friendChallengeReceived =>
        Icons.person_add_alt_1_rounded,
      AppNotificationType.challengeResultReady => Icons.emoji_events_outlined,
      AppNotificationType.dailyChallengeReminder => Icons.today_rounded,
      AppNotificationType.streakReminder => Icons.local_fire_department_rounded,
    };

    final titleColor = isRead ? colors.onSurface : colors.onPrimaryContainer;
    final detailColor = isRead
        ? colors.onSurfaceVariant
        : colors.onPrimaryContainer;

    return Semantics(
      container: true,
      label: isRead ? 'Read notification' : 'Unread notification',
      child: Card(
        color: isRead ? null : colors.primaryContainer,
        child: Padding(
          padding: EdgeInsets.all(spacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TintedIconBadge(
                icon: icon,
                color: isRead ? colors.primary : colors.onPrimaryContainer,
              ),
              SizedBox(width: spacing.smMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      notification.title,
                      style: textTheme.titleMedium?.copyWith(
                        color: titleColor,
                        fontWeight: isRead ? FontWeight.w500 : FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: spacing.xs),
                    Text(
                      notification.body,
                      style: textTheme.bodyMedium?.copyWith(color: detailColor),
                    ),
                    SizedBox(height: spacing.sm),
                    Text(
                      _relativeTime(now.difference(notification.timestamp)),
                      style: textTheme.labelMedium?.copyWith(
                        color: detailColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _relativeTime(Duration age) {
    if (age.inMinutes < 1) return 'Just now';

    final (amount, unit) = age.inDays > 0
        ? (age.inDays, 'day')
        : age.inHours > 0
        ? (age.inHours, 'hour')
        : (age.inMinutes, 'minute');
    return '$amount $unit${amount == 1 ? '' : 's'} ago';
  }
}
