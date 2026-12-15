import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/models/answer_record.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/data/models/game_mode.dart';
import 'package:quiz_arena/data/models/match_result.dart';
import 'package:quiz_arena/data/models/question.dart';
import 'package:quiz_arena/features/leaderboard/view_models/profile_stats.dart';

const _question = Question(
  id: 'q1',
  category: 'History',
  difficulty: Difficulty.easy,
  text: 'Who?',
  correctAnswer: 'A',
  incorrectAnswers: ['B', 'C', 'D'],
);

AnswerRecord _answer({required bool correct}) => AnswerRecord(
  question: _question,
  chosenAnswer: correct ? 'A' : 'B',
  isCorrect: correct,
  timeTaken: const Duration(seconds: 3),
  pointsEarned: correct ? 100 : 0,
);

var _ids = 0;

/// A match played on [day] (local time) with [correct] right answers out
/// of [answered].
MatchResult _match(
  DateTime day, {
  int score = 100,
  int correct = 0,
  int answered = 0,
  GameMode mode = GameMode.solo,
}) => MatchResult(
  id: 'm${_ids++}',
  mode: mode,
  category: 'History',
  difficulty: Difficulty.easy,
  playedAt: day,
  totalScore: score,
  answers: [for (var i = 0; i < answered; i++) _answer(correct: i < correct)],
);

void main() {
  group('ProfileStats.fromHistory', () {
    test('no games gives zeros', () {
      final stats = ProfileStats.fromHistory(const []);

      expect(stats, ProfileStats.empty);
      expect(stats.gamesPlayed, 0);
      expect(stats.totalScore, 0);
      expect(stats.accuracyPercent, 0);
      expect(stats.bestStreakDays, 0);
    });

    test('counts the games and adds up their scores', () {
      final stats = ProfileStats.fromHistory([
        _match(DateTime(2026, 12, 1), score: 300),
        _match(DateTime(2026, 12, 3), score: 450),
        _match(DateTime(2026, 12, 3, 20), score: 0),
      ]);

      expect(stats.gamesPlayed, 3);
      expect(stats.totalScore, 750);
    });

    test('accuracy counts every answer of every game', () {
      final stats = ProfileStats.fromHistory([
        _match(DateTime(2026, 12, 1), correct: 3, answered: 4),
        _match(DateTime(2026, 12, 2), correct: 1, answered: 4),
      ]);

      expect(stats.correctAnswers, 4);
      expect(stats.totalAnswers, 8);
      expect(stats.accuracyPercent, 50);
    });

    test('accuracy rounds to a whole percentage', () {
      // 2 / 3 = 66.7% -> 67.
      final stats = ProfileStats.fromHistory([
        _match(DateTime(2026, 12, 1), correct: 2, answered: 3),
      ]);

      expect(stats.accuracyPercent, 67);
    });

    test('games without answers do not change the accuracy', () {
      final stats = ProfileStats.fromHistory([
        _match(DateTime(2026, 12, 1), correct: 1, answered: 2),
        _match(DateTime(2026, 12, 2)),
      ]);

      expect(stats.accuracyPercent, 50);
    });

    test('pass-and-play counts the saved player only', () {
      final stats = ProfileStats.fromHistory([
        _match(
          DateTime(2026, 12, 1),
          mode: GameMode.passAndPlay,
          score: 200,
          correct: 2,
          answered: 2,
        ),
      ]);

      expect(stats.gamesPlayed, 1);
      expect(stats.totalScore, 200);
      expect(stats.accuracyPercent, 100);
    });
  });

  group('best streak', () {
    int best(List<DateTime> days) =>
        ProfileStats.fromHistory([for (final d in days) _match(d)])
            .bestStreakDays;

    test('one day of games is a 1-day streak', () {
      expect(best([DateTime(2026, 12, 1, 9), DateTime(2026, 12, 1, 22)]), 1);
    });

    test('counts days in a row', () {
      expect(
        best([
          DateTime(2026, 12, 1),
          DateTime(2026, 12, 2),
          DateTime(2026, 12, 3),
        ]),
        3,
      );
    });

    test('a missed day ends the streak', () {
      expect(
        best([
          DateTime(2026, 12, 1),
          DateTime(2026, 12, 2),
          DateTime(2026, 12, 4),
        ]),
        2,
      );
    });

    test('keeps the longest of several streaks', () {
      expect(
        best([
          DateTime(2026, 12, 1),
          DateTime(2026, 12, 2),
          DateTime(2026, 12, 5),
          DateTime(2026, 12, 6),
          DateTime(2026, 12, 7),
          DateTime(2026, 12, 9),
        ]),
        3,
      );
    });

    test('the order of the history does not matter', () {
      expect(
        best([
          DateTime(2026, 12, 3),
          DateTime(2026, 12, 1),
          DateTime(2026, 12, 2),
        ]),
        3,
      );
    });

    test('a late game and an early game next day are in a row', () {
      expect(
        best([DateTime(2026, 12, 1, 23, 59), DateTime(2026, 12, 2, 0, 1)]),
        2,
      );
    });

    test('continues across months and years', () {
      expect(
        best([
          DateTime(2026, 11, 30),
          DateTime(2026, 12, 1),
          DateTime(2026, 12, 31),
          DateTime(2027, 1, 1),
          DateTime(2027, 1, 2),
        ]),
        3,
      );
    });

    test('a time saved in UTC counts on its local day', () {
      final local = DateTime(2026, 12, 1, 12);
      expect(best([local.toUtc(), DateTime(2026, 12, 2, 12)]), 2);
    });
  });
}
