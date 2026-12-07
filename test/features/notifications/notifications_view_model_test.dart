import 'package:flutter_test/flutter_test.dart';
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
}
