import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/mock/mock_data.dart';
import 'package:quiz_arena/data/models/app_notification.dart';

void main() {
  test('a notification keeps its content and starts unread by default', () {
    final timestamp = DateTime.utc(2026, 12, 7, 12);
    final notification = AppNotification(
      id: 'sample',
      type: AppNotificationType.streakReminder,
      title: 'Keep your streak',
      body: 'Play a round today.',
      timestamp: timestamp,
    );

    expect(notification.id, 'sample');
    expect(notification.type, AppNotificationType.streakReminder);
    expect(notification.title, 'Keep your streak');
    expect(notification.body, 'Play a round today.');
    expect(notification.timestamp, timestamp);
    expect(notification.isRead, isFalse);
  });

  test(
    'the mock alerts have unique IDs and cover the four notification types',
    () {
      final notifications = MockData.notifications;
      expect(notifications, hasLength(4));
      expect(notifications.map((item) => item.id).toSet(), hasLength(4));
      expect(notifications.map((item) => item.type).toSet(), {
        AppNotificationType.friendChallengeReceived,
        AppNotificationType.challengeResultReady,
        AppNotificationType.dailyChallengeReminder,
        AppNotificationType.streakReminder,
      });
      expect(
        notifications.map((item) => item.isRead),
        containsAll([true, false]),
      );
    },
  );
}
