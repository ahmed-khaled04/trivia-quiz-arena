import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/models/answer_record.dart';
import 'package:quiz_arena/data/models/category_accuracy.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/data/models/game_mode.dart';
import 'package:quiz_arena/data/models/match_result.dart';
import 'package:quiz_arena/data/models/question.dart';
import 'package:quiz_arena/data/repositories/player_stats_repository.dart';
import 'package:quiz_arena/features/results/view_models/match_details_view_model.dart';

/// c = correct, w = wrong, s = skipped, t = timed out.
List<AnswerRecord> _answers(String pattern) => [
  for (final (i, kind) in pattern.split('').indexed)
    AnswerRecord(
      question: Question(
        id: 'q$i',
        category: 'History',
        difficulty: Difficulty.hard,
        text: 'Question $i',
        correctAnswer: 'A',
        incorrectAnswers: const ['B', 'C', 'D'],
      ),
      chosenAnswer: switch (kind) {
        'c' => 'A',
        'w' => 'B',
        _ => null,
      },
      isCorrect: kind == 'c',
      timeTaken: const Duration(seconds: 4),
      pointsEarned: kind == 'c' ? 100 : 0,
      skipped: kind == 's',
    ),
];

MatchResult _match({
  String id = 'm1',
  GameMode mode = GameMode.solo,
  String pattern = 'ccwcc',
  List<PlayerScore> playerScores = const [],
}) => MatchResult(
  id: id,
  mode: mode,
  category: 'History',
  difficulty: Difficulty.hard,
  playedAt: DateTime(2026, 12, 6),
  totalScore: 400,
  answers: _answers(pattern),
  playerScores: playerScores,
);

/// Returns [match] for [MatchResult.id]s it knows; throws while [fail] is
/// set; waits for [gate] when it is set.
class _FakeStatsRepository implements PlayerStatsRepository {
  _FakeStatsRepository([this.match]);

  MatchResult? match;
  bool fail = false;
  Completer<void>? gate;
  int loads = 0;

  @override
  Future<MatchResult?> getMatch(String id) async {
    loads++;
    await gate?.future;
    if (fail) throw Exception('offline');
    return match?.id == id ? match : null;
  }

  @override
  Future<List<MatchResult>> getMatchHistory() => throw UnimplementedError();

  @override
  Future<List<CategoryAccuracy>> getCategoryAccuracy() =>
      throw UnimplementedError();

  @override
  Future<void> saveMatch(MatchResult result) => throw UnimplementedError();
}

MatchDetailsViewModel _vm(_FakeStatsRepository repo, [String id = 'm1']) {
  final vm = MatchDetailsViewModel(statsRepository: repo, matchId: id);
  addTearDown(vm.dispose);
  return vm;
}

void main() {
  group('bestStreakOf', () {
    test('counts the longest run of correct answers', () {
      expect(MatchDetailsViewModel.bestStreakOf(_answers('ccwccc')), 3);
      expect(MatchDetailsViewModel.bestStreakOf(_answers('wwww')), 0);
      expect(MatchDetailsViewModel.bestStreakOf(const []), 0);
    });

    test('a skip keeps the run going; a timeout ends it', () {
      expect(MatchDetailsViewModel.bestStreakOf(_answers('ccscc')), 4);
      expect(MatchDetailsViewModel.bestStreakOf(_answers('cctcc')), 2);
    });
  });

  test('turns the saved match into Results state', () async {
    final vm = _vm(_FakeStatsRepository(_match()));

    await vm.load();

    final results = vm.results!;
    final player = results.selected!;
    expect(player.score, 400);
    expect(player.answers, hasLength(5));
    expect(player.correctCount, 4);
    expect(player.bestStreak, 2);
    expect(results.config.mode, GameMode.solo);
    expect(results.config.categoryName, 'History');
    expect(results.config.difficulty, Difficulty.hard);
    // One player: no standings, so the summary reads "Final score".
    expect(results.hasStandings, isFalse);
    expect(vm.standings, isEmpty);
    expect(vm.notFound, isFalse);
  });

  test('pass & play lists every score, highest first', () async {
    final vm = _vm(
      _FakeStatsRepository(
        _match(
          mode: GameMode.passAndPlay,
          playerScores: const [
            PlayerScore(name: 'Sara', score: 310),
            PlayerScore(name: 'QuizNinja', score: 430),
            PlayerScore(name: 'Omar', score: 310),
          ],
        ),
      ),
    );

    await vm.load();

    expect(
      [for (final p in vm.standings) p.name],
      [
        'QuizNinja',
        'Sara', // ties keep turn order
        'Omar',
      ],
    );
    expect(vm.results!.selected!.name, 'Sara');
  });

  test('an unknown id is not found', () async {
    final vm = _vm(_FakeStatsRepository(_match()), 'other');

    await vm.load();

    expect(vm.notFound, isTrue);
    expect(vm.results, isNull);
    expect(vm.errorMessage, isNull);
  });

  test('a failed load shows an error until a retry works', () async {
    final repo = _FakeStatsRepository(_match())..fail = true;
    final vm = _vm(repo);

    await vm.load();
    expect(vm.errorMessage, MatchDetailsViewModel.loadError);
    expect(vm.notFound, isFalse);
    expect(vm.results, isNull);

    repo.fail = false;
    await vm.load();
    expect(vm.errorMessage, isNull);
    expect(vm.results, isNotNull);
  });

  test('loads that overlap share one request', () async {
    final repo = _FakeStatsRepository(_match())..gate = Completer<void>();
    final vm = _vm(repo);

    final first = vm.load();
    final second = vm.load();
    expect(vm.isLoading, isTrue);
    repo.gate!.complete();
    await Future.wait([first, second]);

    expect(repo.loads, 1);
    expect(vm.isLoading, isFalse);
  });

  test('a load that finishes after dispose is ignored', () async {
    final repo = _FakeStatsRepository(_match())..gate = Completer<void>();
    final vm = MatchDetailsViewModel(statsRepository: repo, matchId: 'm1');

    final pending = vm.load();
    vm.dispose();
    repo.gate!.complete();
    await pending;

    expect(vm.results, isNull);
  });
}
