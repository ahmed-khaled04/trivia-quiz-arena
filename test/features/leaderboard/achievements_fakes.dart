import 'dart:async';

import 'package:quiz_arena/data/models/answer_record.dart';
import 'package:quiz_arena/data/models/category.dart';
import 'package:quiz_arena/data/models/category_accuracy.dart';
import 'package:quiz_arena/data/models/daily_challenge.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/data/models/game_mode.dart';
import 'package:quiz_arena/data/models/match_result.dart';
import 'package:quiz_arena/data/models/question.dart';
import 'package:quiz_arena/data/repositories/player_stats_repository.dart';
import 'package:quiz_arena/data/repositories/quiz_repository.dart';

const testCategories = [
  Category(id: 1, name: 'Science'),
  Category(id: 2, name: 'History'),
];

const _question = Question(
  id: 'q',
  category: 'Science',
  difficulty: Difficulty.easy,
  text: 'Q?',
  correctAnswer: 'a',
  incorrectAnswers: ['b', 'c', 'd'],
);

var _nextId = 0;

/// A match whose answers follow [pattern]: c = correct, w = wrong.
MatchResult testMatch(String pattern, {String category = 'Science'}) =>
    MatchResult(
      id: 'm${_nextId++}',
      mode: GameMode.solo,
      category: category,
      difficulty: Difficulty.easy,
      playedAt: DateTime(2026, 12, 1),
      totalScore: 0,
      answers: [
        for (final step in pattern.split(''))
          AnswerRecord(
            question: _question,
            chosenAnswer: step == 'c' ? 'a' : 'b',
            isCorrect: step == 'c',
            timeTaken: const Duration(seconds: 4),
            pointsEarned: step == 'c' ? 100 : 0,
          ),
      ],
    );

/// Stats repository returning [history]; throws [error] while it is set and
/// counts history requests.
class FakeStatsRepository implements PlayerStatsRepository {
  FakeStatsRepository([this.history = const []]);

  List<MatchResult> history;
  Object? error;
  int historyCalls = 0;
  Completer<void>? gate;

  @override
  Future<List<MatchResult>> getMatchHistory() async {
    historyCalls++;
    final wait = gate;
    if (wait != null) await wait.future;
    final e = error;
    if (e != null) throw e;
    return history;
  }

  @override
  Future<MatchResult?> getMatch(String id) async => null;

  @override
  Future<List<CategoryAccuracy>> getCategoryAccuracy() async => const [];

  @override
  Future<void> saveMatch(MatchResult result) async {}
}

/// Quiz repository that only serves [categories].
class FakeQuizRepository implements QuizRepository {
  FakeQuizRepository([this.categories = testCategories]);

  final List<Category> categories;

  @override
  Future<List<Category>> getCategories() async => categories;

  @override
  Future<List<Question>> getQuestions({
    int? categoryId,
    Difficulty? difficulty,
    int amount = 10,
  }) async => const [];

  @override
  Future<DailyChallenge> getDailyChallenge() => throw UnimplementedError();
}
