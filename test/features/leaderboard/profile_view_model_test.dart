import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/models/answer_record.dart';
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

  /// While set, the history waits for it; to test calls during a load.
  Completer<void>? gate;

  @override
  Future<List<MatchResult>> getMatchHistory() async {
    await gate?.future;
    if (fail) throw Exception('offline');
    return history;
  }

  @override
  Future<MatchResult?> getMatch(String id) => throw UnimplementedError();

  @override
  Future<void> saveMatch(MatchResult result) async {}
}

const _question = Question(
  id: 'q1',
  category: 'History',
  difficulty: Difficulty.easy,
  text: 'Who?',
  correctAnswer: 'A',
  incorrectAnswers: ['B', 'C', 'D'],
);

/// A solo match [daysAgo] days before 10 December 2026 worth [score], with
/// [correct] right answers out of [answered].
MatchResult _match(
  String id,
  int daysAgo, {
  int score = 300,
  int correct = 0,
  int answered = 0,
}) => MatchResult(
  id: id,
  mode: GameMode.solo,
  category: 'History',
  difficulty: Difficulty.easy,
  playedAt: DateTime(2026, 12, 10 - daysAgo),
  totalScore: score,
  answers: [
    for (var i = 0; i < answered; i++)
      AnswerRecord(
        question: _question,
        chosenAnswer: i < correct ? 'A' : 'B',
        isCorrect: i < correct,
        timeTaken: const Duration(seconds: 2),
        pointsEarned: i < correct ? 100 : 0,
      ),
  ],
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
  });

  test('the player shows before the stats arrive', () {
    final vm = _vm();

    vm.load(); // not awaited

    expect(vm.isLoading, isTrue);
    expect(vm.hasData, isFalse);
    expect(vm.nickname, 'QuizNinja');
  });

  test('a guest is marked as guest', () async {
    final vm = _vm(player: FakeAuthRepository.guest);

    await vm.load();

    expect(vm.isGuest, isTrue);
    expect(vm.nickname, 'Guest');
  });

  test('signed out shows the guest name and zeros', () async {
    final vm = _vm(player: null, stats: _FakeStatsRepository()..history = []);

    await vm.load();

    expect(vm.nickname, ProfileViewModel.guestName);
    expect(vm.isGuest, isFalse);
    expect(vm.gamesPlayed, 0);
    expect(vm.totalScore, 0);
    expect(vm.accuracyPercent, 0);
    expect(vm.bestStreakDays, 0);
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

  group('lifetime stats', () {
    test('come from the match history', () async {
      final stats = _FakeStatsRepository()
        ..history = [
          _match('a', 2, score: 400, correct: 3, answered: 4),
          _match('b', 1, score: 250, correct: 1, answered: 4),
          _match('c', 0, score: 100),
        ];
      final vm = _vm(stats: stats);

      await vm.load();

      expect(vm.gamesPlayed, 3);
      expect(vm.totalScore, 750);
      expect(vm.accuracyPercent, 50);
      // 8, 9 and 10 December.
      expect(vm.bestStreakDays, 3);
    });

    test("ignore the player's stored stats", () async {
      // _player says 42 games; the history has 2.
      final vm = _vm();

      await vm.load();

      expect(vm.gamesPlayed, 2);
      expect(vm.totalScore, 600);
      expect(vm.bestStreakDays, 1);
    });

    test('accuracy rounds to a whole percentage', () async {
      final stats = _FakeStatsRepository()
        ..history = [_match('a', 0, correct: 2, answered: 3)];
      final vm = _vm(stats: stats);

      await vm.load();

      // 2 / 3 = 66.7% -> 67.
      expect(vm.accuracyPercent, 67);
    });

    test('are zero until the history arrives', () {
      final vm = _vm();

      vm.load(); // not awaited

      expect(vm.gamesPlayed, 0);
      expect(vm.totalScore, 0);
    });

    test('an empty history gives zeros', () async {
      final vm = _vm(stats: _FakeStatsRepository()..history = []);

      await vm.load();

      expect(vm.gamesPlayed, 0);
      expect(vm.accuracyPercent, 0);
      expect(vm.bestStreakDays, 0);
    });

    test('a failed refresh keeps the stats already shown', () async {
      final stats = _FakeStatsRepository();
      final vm = _vm(stats: stats);
      await vm.load();

      stats.fail = true;
      await vm.load();

      expect(vm.gamesPlayed, 2);
      expect(vm.totalScore, 600);
    });
  });

  group('refresh', () {
    test('shows a match saved since the last load', () async {
      final stats = _FakeStatsRepository();
      final vm = _vm(stats: stats);
      await vm.load();

      stats.history = [...stats.history, _match('m-newest', 0, score: 50)];
      await vm.refresh();

      expect(vm.gamesPlayed, 3);
      expect(vm.totalScore, 650);
      expect(vm.matchHistory.map((m) => m.id), contains('m-newest'));
    });

    test('loads again after a load that was already running', () async {
      final stats = _FakeStatsRepository()..gate = Completer<void>();
      final vm = _vm(stats: stats);
      final running = vm.load();

      // The match is saved while the first load is still running.
      stats.history = [...stats.history, _match('m-newest', 0)];
      final refreshed = vm.refresh();
      stats.gate!.complete();
      await Future.wait([running, refreshed]);

      expect(stats.loads, 2);
      expect(vm.gamesPlayed, 3);
    });

    test('does nothing once the screen is gone', () async {
      final stats = _FakeStatsRepository()..gate = Completer<void>();
      final vm = _vm(stats: stats);
      final running = vm.load();
      final refreshed = vm.refresh();

      vm.dispose();
      stats.gate!.complete();
      await Future.wait([running, refreshed]);

      expect(stats.loads, 1);
    });
  });
}
