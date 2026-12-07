import 'package:flutter/foundation.dart';

import '../../../data/models/app_notification.dart';

class NotificationsViewModel extends ChangeNotifier {
  NotificationsViewModel(Iterable<AppNotification> items)
    : notifications = List.unmodifiable(
        items.toList()..sort((a, b) => b.timestamp.compareTo(a.timestamp)),
      );

  final List<AppNotification> notifications;
}
