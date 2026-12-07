import 'package:flutter/foundation.dart';

import '../../../core/router/app_routes.dart';
import '../../../data/models/app_notification.dart';

class NotificationsViewModel extends ChangeNotifier {
  NotificationsViewModel(Iterable<AppNotification> items)
    : _notifications = List.unmodifiable(
        items.toList()..sort((a, b) => b.timestamp.compareTo(a.timestamp)),
      );

  List<AppNotification> _notifications;

  List<AppNotification> get notifications => _notifications;

  String routeFor(AppNotification notification) => switch (notification.type) {
    AppNotificationType.friendChallengeReceived => AppRoutes.profile,
    AppNotificationType.challengeResultReady => AppRoutes.leaderboard,
    AppNotificationType.dailyChallengeReminder ||
    AppNotificationType.streakReminder => AppRoutes.home,
  };

  void markRead(String id) {
    final index = _notifications.indexWhere(
      (notification) => notification.id == id,
    );
    if (index == -1 || _notifications[index].isRead) return;

    final updated = _notifications.toList();
    updated[index] = updated[index].copyWith(isRead: true);
    _notifications = List.unmodifiable(updated);
    notifyListeners();
  }
}
