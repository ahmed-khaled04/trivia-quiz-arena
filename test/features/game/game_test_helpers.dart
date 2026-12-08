import 'dart:async';

import 'package:quiz_arena/core/game/game_config.dart';
import 'package:quiz_arena/data/models/category.dart';
import 'package:quiz_arena/data/models/daily_challenge.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/data/models/game_mode.dart';
import 'package:quiz_arena/data/models/category_accuracy.dart';
import 'package:quiz_arena/data/models/match_result.dart';
import 'package:quiz_arena/data/models/question.dart';
import 'package:quiz_arena/data/repositories/player_stats_repository.dart';
import 'package:quiz_arena/data/repositories/quiz_repository.dart';

/// [n] valid questions; question i's right answer is "Right i".
List<Question> makeQuestions(int n, {String text = 'Question'}) => [
  for (var i = 0; i < n; i++)
    Question(
      id: 'q$i',
      category: 'Science',
      difficulty: Difficulty.easy,
      text: '$text $i?',
      correctAnswer: 'Right $i',
      incorrectAnswers: ['Wrong ${i}a', 'Wrong ${i}b', 'Wrong ${i}c'],
    ),
];

GameConfig soloConfig({int count = 5}) => GameConfig(
  mode: GameMode.solo,
  categoryId: 17,
  categoryName: 'Science',
  difficulty: Difficulty.easy,
  questionCount: count,
);

GameConfig passAndPlayConfig({
  int count = 5,
  List<String> names = const ['Ann', 'Bob'],
}) => GameConfig(
  mode: GameMode.passAndPlay,
  categoryName: 'Science',
  difficulty: Difficulty.easy,
  questionCount: count,
  playerNames: names,
);

/// Returns [count] questions instantly (or throws [error]) and records the
/// requested arguments.
class FakeQuizRepository implements QuizRepository {
  FakeQuizRepository({this.count = 5, this.error});

  int count;
  Object? error;
  final requests = <({int? categoryId, Difficulty? difficulty, int amount})>[];

  @override
  Future<List<Question>> getQuestions({
    int? categoryId,
    Difficulty? difficulty,
    int amount = 10,
  }) async {
    requests.add((
      categoryId: categoryId,
      difficulty: difficulty,
      amount: amount,
    ));
    final e = error;
    if (e != null) throw e;
    return makeQuestions(count);
  }

  @override
  Future<List<Category>> getCategories() async => const [];

  @override
  Future<DailyChallenge> getDailyChallenge() => throw UnimplementedError();
}

/// Records saved matches; throws [error] when set.
class FakeStatsRepository implements PlayerStatsRepository {
  FakeStatsRepository({this.error});

  Object? error;
  final saved = <MatchResult>[];

  /// When set, saves wait for it (to finish a save after navigation).
  Completer<void>? gate;

  @override
  Future<void> saveMatch(MatchResult result) async {
    saved.add(result);
    final g = gate;
    if (g != null) await g.future;
    final e = error;
    if (e != null) throw e;
  }

  @override
  Future<List<MatchResult>> getMatchHistory() async => saved.reversed.toList();

  @override
  Future<MatchResult?> getMatch(String id) async =>
      saved.where((m) => m.id == id).firstOrNull;

  @override
  Future<List<CategoryAccuracy>> getCategoryAccuracy() async => const [];
}
