import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/models/category_accuracy.dart';
import 'package:quiz_arena/data/models/challenge.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/data/models/game_mode.dart';
import 'package:quiz_arena/data/models/match_result.dart';
import 'package:quiz_arena/data/models/player.dart';
import 'package:quiz_arena/data/models/question.dart';
import 'package:quiz_arena/data/repositories/challenge_repository.dart';
import 'package:quiz_arena/data/repositories/player_stats_repository.dart';
import 'package:quiz_arena/features/leaderboard/view_models/profile_view_model.dart';

import '../../helpers/fake_auth_repository.dart';

const _player = Player(
  id: 'p1',
  nickname: 'QuizNinja',
  totalScore: 18450,
  gamesPlayed: 42,
  correctAnswers: 286,
  totalAnswers: 400,
  bestStreakDays: 12,
);

const _science = CategoryAccuracy(
  categoryName: 'Science & Nature',
  correct: 52,
  total: 64,
);
const _history = CategoryAccuracy(
  categoryName: 'History',
  correct: 30,
  total: 50,
);

/// Answers instantly; throws while [fail] is set and counts the loads.
class _FakeStatsRepository implements PlayerStatsRepository {
  bool fail = false;
  int loads = 0;
  List<CategoryAccuracy> accuracy = const [_science, _history];

  /// Oldest first, to check the view-model sorts newest first.
  List<MatchResult> history = [_match('m-old', 6), _match('m-new', 0)];

  @override
  Future<List<CategoryAccuracy>> getCategoryAccuracy() async {
    loads++;
    if (fail) throw Exception('offline');
    return accuracy;
  }

  @override
  Future<List<MatchResult>> getMatchHistory() async {
    if (fail) throw Exception('offline');
    return history;
  }

  @override
  Future<MatchResult?> getMatch(String id) => throw UnimplementedError();

  @override
  Future<void> saveMatch(MatchResult result) async {}
}

MatchResult _match(String id, int daysAgo) => MatchResult(
  id: id,
  mode: GameMode.solo,
  category: 'History',
  difficulty: Difficulty.easy,
  playedAt: DateTime(2026, 12, 10 - daysAgo),
  totalScore: 300,
  answers: const [],
);

Challenge _challenge(String id, int daysAgo, {bool received = false}) =>
    Challenge(
      id: id,
      fromNickname: received ? 'Friend' : 'QuizNinja',
      toNickname: received ? 'QuizNinja' : 'Friend',
      category: 'History',
      difficulty: Difficulty.easy,
      questionCount: 5,
      createdAt: DateTime(2026, 12, 10 - daysAgo),
      status: ChallengeStatus.pending,
      senderScore: 500,
      direction: received
          ? ChallengeDirection.received
          : ChallengeDirection.sent,
    );

/// Answers instantly (oldest first, to check sorting); throws while [fail]
/// is set.
class _FakeChallengeRepository implements ChallengeRepository {
  bool fail = false;

  @override
  Future<List<Challenge>> getSentChallenges() async {
    if (fail) throw Exception('offline');
    return [_challenge('s-old', 5), _challenge('s-new', 1)];
  }

  @override
  Future<List<Challenge>> getReceivedChallenges() async {
    if (fail) throw Exception('offline');
    return [_challenge('r1', 2, received: true)];
  }

  @override
  Future<List<Question>> getChallengeQuestions(String challengeId) =>
      throw UnimplementedError();

  @override
  Future<Challenge> sendChallenge({
    required String toNickname,
    required String category,
    required Difficulty difficulty,
    required List<Question> questions,
    required int senderScore,
  }) => throw UnimplementedError();
}

ProfileViewModel _vm({
  Player? player = _player,
  PlayerStatsRepository? stats,
  ChallengeRepository? challenges,
}) => ProfileViewModel(
  authRepository: FakeAuthRepository(initialPlayer: player),
  statsRepository: stats ?? _FakeStatsRepository(),
  challengeRepository: challenges ?? _FakeChallengeRepository(),
);

void main() {
  test('load reads the signed-in player and notifies', () async {
    final vm = _vm();
    var notified = 0;
    vm.addListener(() => notified++);

    await vm.load();

    // Once when loading starts, once when it ends.
    expect(notified, 2);
    expect(vm.nickname, 'QuizNinja');
    expect(vm.isGuest, isFalse);
    expect(vm.gamesPlayed, 42);
    expect(vm.totalScore, 18450);
    expect(vm.bestStreakDays, 12);
  });

  test('the player shows before the stats arrive', () {
    final vm = _vm();

    vm.load(); // not awaited

    expect(vm.isLoading, isTrue);
    expect(vm.hasData, isFalse);
    expect(vm.nickname, 'QuizNinja');
  });

  test('accuracyPercent rounds to a whole percentage', () async {
    final vm = _vm();

    await vm.load();

    // 286 / 400 = 71.5% -> 72.
    expect(vm.accuracyPercent, 72);
  });

  test('a guest is marked as guest with zero stats', () async {
    final vm = _vm(player: FakeAuthRepository.guest);

    await vm.load();

    expect(vm.isGuest, isTrue);
    expect(vm.nickname, 'Guest');
    expect(vm.gamesPlayed, 0);
    expect(vm.accuracyPercent, 0);
  });

  test('signed out shows the guest name and zeros', () async {
    final vm = _vm(player: null);

    await vm.load();

    expect(vm.nickname, ProfileViewModel.guestName);
    expect(vm.isGuest, isFalse);
    expect(vm.totalScore, 0);
    expect(vm.accuracyPercent, 0);
  });

  test('a blank nickname falls back to the guest name', () async {
    final vm = _vm(
      player: const Player(id: 'p2', nickname: '   '),
    );

    await vm.load();

    expect(vm.nickname, ProfileViewModel.guestName);
  });

  group('category accuracy', () {
    test('loads the accuracy of each category', () async {
      final vm = _vm();

      await vm.load();

      expect(vm.isLoading, isFalse);
      expect(vm.hasData, isTrue);
      expect(vm.errorMessage, isNull);
      expect(vm.categoryAccuracy, [_science, _history]);
    });

    test('skips categories with no answers', () async {
      final stats = _FakeStatsRepository()
        ..accuracy = const [
          _science,
          CategoryAccuracy(categoryName: 'Art', correct: 0, total: 0),
        ];
      final vm = _vm(stats: stats);

      await vm.load();

      expect(vm.categoryAccuracy, [_science]);
    });

    test('a failed load reports an error', () async {
      final vm = _vm(stats: _FakeStatsRepository()..fail = true);

      await vm.load();

      expect(vm.isLoading, isFalse);
      expect(vm.hasData, isFalse);
      expect(vm.errorMessage, isNotNull);
    });

    test('a failed refresh keeps the stats already shown', () async {
      final stats = _FakeStatsRepository();
      final vm = _vm(stats: stats);
      await vm.load();

      stats.fail = true;
      await vm.load();

      expect(vm.errorMessage, isNotNull);
      expect(vm.hasData, isTrue);
      expect(vm.categoryAccuracy, [_science, _history]);
    });

    test('retrying after an error clears it', () async {
      final stats = _FakeStatsRepository()..fail = true;
      final vm = _vm(stats: stats);
      await vm.load();

      stats.fail = false;
      await vm.load();

      expect(vm.errorMessage, isNull);
      expect(vm.hasData, isTrue);
    });

    test('calls during a load share it', () async {
      final stats = _FakeStatsRepository();
      final vm = _vm(stats: stats);

      await Future.wait([vm.load(), vm.load()]);

      expect(stats.loads, 1);
    });
  });

  group('challenges', () {
    test('loads sent and received challenges, newest first', () async {
      final vm = _vm();

      await vm.load();

      expect(vm.sentChallenges.map((c) => c.id), ['s-new', 's-old']);
      expect(vm.receivedChallenges.map((c) => c.id), ['r1']);
    });

    test('a failed challenge load reports an error', () async {
      final vm = _vm(challenges: _FakeChallengeRepository()..fail = true);

      await vm.load();

      expect(vm.hasData, isFalse);
      expect(vm.errorMessage, isNotNull);
    });
  });

  test('loads the match history, newest first', () async {
    final vm = _vm();

    await vm.load();

    expect(vm.matchHistory.map((m) => m.id), ['m-new', 'm-old']);
  });
}
