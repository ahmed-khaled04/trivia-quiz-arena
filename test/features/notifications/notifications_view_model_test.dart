import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/router/app_routes.dart';
import 'package:quiz_arena/data/mock/mock_data.dart';
import 'package:quiz_arena/features/notifications/view_models/notifications_view_model.dart';

void main() {
  test(
    'loads mock notifications newest first without changing their read status',
    () {
      final source = MockData.notifications.reversed.toList();
      final viewModel = NotificationsViewModel(source);
      addTearDown(viewModel.dispose);

      expect(viewModel.notifications, MockData.notifications);
      expect(viewModel.notifications.map((item) => item.isRead), [
        false,
        false,
        true,
        true,
      ]);
      expect(source, MockData.notifications.reversed);
      expect(() => viewModel.notifications.clear(), throwsUnsupportedError);
    },
  );

  test('accepts an empty list', () {
    final viewModel = NotificationsViewModel([]);
    addTearDown(viewModel.dispose);

    expect(viewModel.notifications, isEmpty);
  });

  test('maps all mock notification types to their existing routes', () {
    final viewModel = NotificationsViewModel(MockData.notifications);
    addTearDown(viewModel.dispose);

    expect(viewModel.notifications.map(viewModel.routeFor), [
      AppRoutes.profile,
      AppRoutes.leaderboard,
      AppRoutes.home,
      AppRoutes.home,
    ]);
  });

  test('marks only the matching notification and notifies once', () {
    final viewModel = NotificationsViewModel(MockData.notifications);
    addTearDown(viewModel.dispose);
    final original = viewModel.notifications;
    var updates = 0;
    viewModel.addListener(() => updates++);

    viewModel.markRead(original.first.id);

    expect(viewModel.notifications.map((item) => item.isRead), [
      true,
      false,
      true,
      true,
    ]);
    expect(original.first.isRead, isFalse);
    expect(viewModel.notifications.first.id, original.first.id);
    expect(viewModel.notifications.first.title, original.first.title);
    expect(viewModel.notifications.first.timestamp, original.first.timestamp);

    viewModel.markRead(original.first.id);
    viewModel.markRead('missing-id');
    expect(updates, 1);
  });
}
