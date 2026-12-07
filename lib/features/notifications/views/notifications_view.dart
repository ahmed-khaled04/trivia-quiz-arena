import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme_context.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/tinted_icon_badge.dart';
import '../../../data/models/app_notification.dart';
import '../view_models/notifications_view_model.dart';
import '../widgets/notification_tile.dart';

class NotificationsView extends StatelessWidget {
  const NotificationsView({super.key, required this.notifications});

  final List<AppNotification> notifications;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => NotificationsViewModel(notifications),
      child: const _NotificationsScreen(),
    );
  }
}

class _NotificationsScreen extends StatelessWidget {
  const _NotificationsScreen();

  @override
  Widget build(BuildContext context) {
    final notifications = context.watch<NotificationsViewModel>().notifications;
    final spacing = context.spacing;
    final now = DateTime.now();

    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: Responsive.wideBreakpoint,
            ),
            child: notifications.isEmpty
                ? const _EmptyNotifications()
                : ListView.separated(
                    padding: EdgeInsets.all(spacing.mdLg),
                    itemCount: notifications.length,
                    separatorBuilder: (_, _) => SizedBox(height: spacing.smMd),
                    itemBuilder: (_, index) {
                      final notification = notifications[index];
                      return NotificationTile(
                        key: ValueKey(notification.id),
                        notification: notification,
                        now: now,
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }
}

class _EmptyNotifications extends StatelessWidget {
  const _EmptyNotifications();

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final colors = context.colors;

    return SingleChildScrollView(
      padding: EdgeInsets.all(spacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TintedIconBadge(
            icon: Icons.notifications_none_rounded,
            color: colors.primary,
            iconSize: spacing.xl,
          ),
          SizedBox(height: spacing.md),
          Text(
            'No notifications yet',
            style: context.textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          SizedBox(height: spacing.sm),
          Text(
            'Challenge updates and reminders will appear here.',
            style: context.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
