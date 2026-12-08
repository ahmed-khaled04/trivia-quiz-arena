import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/features/leaderboard/widgets/time_ago.dart';

final _now = DateTime(2026, 12, 10, 12);

void main() {
  test('earlier today is Today', () {
    expect(timeAgo(DateTime(2026, 12, 10, 1), _now), 'Today');
  });

  test('late last night is Yesterday, not Today', () {
    expect(timeAgo(DateTime(2026, 12, 9, 23), _now), 'Yesterday');
  });

  test('older dates count calendar days', () {
    expect(timeAgo(DateTime(2026, 12, 6), _now), '4 days ago');
    expect(timeAgo(DateTime(2026, 11, 30), _now), '10 days ago');
  });

  test('a time later today or in the future is still Today', () {
    expect(timeAgo(DateTime(2026, 12, 10, 20), _now), 'Today');
    expect(timeAgo(DateTime(2026, 12, 12), _now), 'Today');
  });
}
