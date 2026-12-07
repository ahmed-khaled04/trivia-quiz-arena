import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/models/leaderboard_entry.dart';
import 'package:quiz_arena/data/repositories/leaderboard_repository.dart';
import 'package:quiz_arena/features/leaderboard/view_models/leaderboard_view_model.dart';

List<LeaderboardEntry> _board(List<int> scores, {int? currentAt}) => [
  for (var i = 0; i < scores.length; i++)
    LeaderboardEntry(
      rank: i + 1,
      playerId: 'p$i',
      nickname: 'Player $i',
      score: scores[i],
      isCurrentPlayer: i == currentAt,
    ),
];

/// Answers instantly; throws when [fail] is set and counts the requests.
class _FakeLeaderboardRepository implements LeaderboardRepository {
  bool fail = false;
  int globalCalls = 0;
  List<LeaderboardEntry> global = _board([900, 800, 700], currentAt: 2);
  List<LeaderboardEntry> weekly = _board([90, 80], currentAt: 0);

  @override
  Future<List<LeaderboardEntry>> getGlobalLeaderboard() async {
    globalCalls++;
    if (fail) throw Exception('offline');
    return global;
  }

  @override
  Future<List<LeaderboardEntry>> getWeeklyLeaderboard() async {
    if (fail) throw Exception('offline');
    return weekly;
  }
}

void main() {
  test('starts on the global ranking with nothing loaded', () {
    final vm = LeaderboardViewModel(_FakeLeaderboardRepository());

    expect(vm.period, LeaderboardPeriod.global);
    expect(vm.hasData, isFalse);
    expect(vm.entries, isEmpty);
    expect(vm.currentPlayerRank, isNull);
  });

  test('load fills the global ranking', () async {
    final vm = LeaderboardViewModel(_FakeLeaderboardRepository());

    await vm.load();

    expect(vm.isLoading, isFalse);
    expect(vm.errorMessage, isNull);
    expect(vm.hasData, isTrue);
    expect(vm.entries.map((e) => e.score), [900, 800, 700]);
    expect(vm.currentPlayerRank, 3);
  });

  test('selectPeriod switches to the weekly ranking and notifies', () async {
    final vm = LeaderboardViewModel(_FakeLeaderboardRepository());
    await vm.load();
    var notified = 0;
    vm.addListener(() => notified++);

    vm.selectPeriod(LeaderboardPeriod.weekly);

    expect(vm.period, LeaderboardPeriod.weekly);
    expect(vm.entries.map((e) => e.score), [90, 80]);
    expect(vm.currentPlayerRank, 1);
    expect(notified, 1);
  });

  test('selecting the current period again does not notify', () async {
    final vm = LeaderboardViewModel(_FakeLeaderboardRepository());
    var notified = 0;
    vm.addListener(() => notified++);

    vm.selectPeriod(LeaderboardPeriod.global);

    expect(notified, 0);
  });

  test('currentPlayerRank is null when the player is not ranked', () async {
    final repository = _FakeLeaderboardRepository()
      ..global = _board([900, 800]);
    final vm = LeaderboardViewModel(repository);

    await vm.load();

    expect(vm.currentPlayerRank, isNull);
  });

  test('load shows an error message when the repository fails', () async {
    final repository = _FakeLeaderboardRepository()..fail = true;
    final vm = LeaderboardViewModel(repository);

    await vm.load();

    expect(vm.isLoading, isFalse);
    expect(vm.errorMessage, isNotNull);
    expect(vm.hasData, isFalse);
    expect(vm.entries, isEmpty);
  });

  test('a failed refresh keeps the rankings already shown', () async {
    final repository = _FakeLeaderboardRepository();
    final vm = LeaderboardViewModel(repository);
    await vm.load();

    repository.fail = true;
    await vm.load();

    expect(vm.errorMessage, isNotNull);
    expect(vm.hasData, isTrue);
    expect(vm.entries.map((e) => e.score), [900, 800, 700]);
  });

  test('overlapping loads share one request', () async {
    final repository = _FakeLeaderboardRepository();
    final vm = LeaderboardViewModel(repository);

    await Future.wait([vm.load(), vm.load()]);

    expect(repository.globalCalls, 1);
  });
}
