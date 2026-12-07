import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme_context.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/tinted_icon_badge.dart';
import '../../../data/models/app_notification.dart';
import '../view_models/notifications_view_model.dart';
import '../widgets/notification_tile.dart';

class NotificationsView extends StatefulWidget {
  const NotificationsView({super.key});

  @override
  State<NotificationsView> createState() => _NotificationsViewState();
}

class _NotificationsViewState extends State<NotificationsView> {
  bool _navigating = false;

  void _openNotification(AppNotification notification) {
    if (_navigating) return;

    final viewModel = context.read<NotificationsViewModel>();
    viewModel.markRead(notification.id);

    final router = GoRouter.of(context);
    final destination = viewModel.routeFor(notification);
    if (router.configuration.findMatch(Uri.parse(destination)).isError) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This notification destination is unavailable.'),
        ),
      );
      return;
    }

    _navigating = true;
    // These destinations are tabs in the existing shell.
    router.go(destination);
  }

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
                        onTap: () => _openNotification(notification),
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
