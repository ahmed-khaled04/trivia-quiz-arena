import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/game/game_config.dart';
import 'package:quiz_arena/core/game/game_engine.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/data/models/game_mode.dart';
import 'package:quiz_arena/data/models/question.dart';

List<Question> makeQuestions(int n) => [
  for (var i = 0; i < n; i++)
    Question(
      id: 'q$i',
      category: 'Test',
      difficulty: Difficulty.easy,
      text: 'Question $i?',
      correctAnswer: 'right$i',
      incorrectAnswers: ['w${i}a', 'w${i}b', 'w${i}c'],
    ),
];

GameConfig soloConfig({int count = 5}) => GameConfig(
  mode: GameMode.solo,
  categoryName: 'Test',
  difficulty: Difficulty.easy,
  questionCount: count,
);

GameConfig ppConfig({
  int count = 5,
  List<String> names = const ['Ann', 'Bob', 'Cy'],
}) => GameConfig(
  mode: GameMode.passAndPlay,
  categoryName: 'Test',
  difficulty: Difficulty.easy,
  questionCount: count,
  playerNames: names,
);

GameConfig soloWith(List<String> names) => GameConfig(
  mode: GameMode.solo,
  categoryName: 'Test',
  difficulty: Difficulty.easy,
  questionCount: 5,
  playerNames: names,
);

const fast = Duration.zero;

GameEngine started(GameConfig c) {
  final e = GameEngine(c);
  e.start(makeQuestions(c.questionCount));
  return e;
}

AnswerOutcome right(GameEngine e, [Duration t = fast]) =>
    e.answer(e.currentQuestion.correctAnswer, t);

AnswerOutcome wrong(GameEngine e, [Duration t = fast]) =>
    e.answer(e.currentQuestion.incorrectAnswers.first, t);

void main() {
  group('phases (solo)', () {
    test('starts in setup', () {
      expect(GameEngine(soloConfig()).phase, GamePhase.setup);
    });

    test('goes setup -> playing -> finished', () {
      final e = GameEngine(soloConfig());
      e.start(makeQuestions(5));
      expect(e.phase, GamePhase.playing);
      expect(e.totalQuestions, 5);
      expect(e.questionIndex, 0);
      for (var i = 0; i < 5; i++) {
        expect(e.phase, GamePhase.playing);
        expect(e.questionIndex, i);
        expect(e.isAnswered, isFalse);
        right(e);
        expect(e.isAnswered, isTrue);
        e.next();
      }
      expect(e.phase, GamePhase.finished);
    });

    test('next advances to the following question', () {
      final e = started(soloConfig());
      right(e);
      e.next();
      expect(e.questionIndex, 1);
      expect(e.currentQuestion.id, 'q1');
      expect(e.isAnswered, isFalse);
    });
  });

  group('invalid transitions', () {
    test('answer before start throws StateError', () {
      final e = GameEngine(soloConfig());
      expect(() => e.answer('x', fast), throwsStateError);
    });
    test('timeOut, skip and next before start throw StateError', () {
      final e = GameEngine(soloConfig());
      expect(e.timeOut, throwsStateError);
      expect(e.skip, throwsStateError);
      expect(e.next, throwsStateError);
    });
    test('next before answering throws StateError', () {
      expect(started(soloConfig()).next, throwsStateError);
    });
    test('double answer throws StateError', () {
      final e = started(soloConfig());
      right(e);
      expect(() => right(e), throwsStateError);
      expect(e.timeOut, throwsStateError);
    });
    test('start twice throws StateError', () {
      final e = started(soloConfig());
      expect(() => e.start(makeQuestions(5)), throwsStateError);
    });
    test('toMatchResult before finished throws StateError', () {
      final e = started(soloConfig());
      expect(
        () => e.toMatchResult(id: 'x', playedAt: DateTime(2026)),
        throwsStateError,
      );
    });
    test('startNextTurn while playing throws StateError', () {
      expect(started(ppConfig()).startNextTurn, throwsStateError);
    });
    test('answering after finished throws StateError', () {
      final e = started(soloConfig());
      for (var i = 0; i < 5; i++) {
        right(e);
        e.next();
      }
      expect(() => e.answer('x', fast), throwsStateError);
    });
    test('empty question list throws ArgumentError', () {
      expect(() => GameEngine(soloConfig()).start([]), throwsArgumentError);
    });
    test('question without 4 options throws ArgumentError', () {
      final bad = Question(
        id: 'b',
        category: 'c',
        difficulty: Difficulty.easy,
        text: 't',
        correctAnswer: 'a',
        incorrectAnswers: const ['b', 'c'],
      );
      expect(() => GameEngine(soloConfig()).start([bad]), throwsArgumentError);
    });
    test('question with 5 options throws ArgumentError', () {
      final bad = Question(
        id: 'b5',
        category: 'c',
        difficulty: Difficulty.easy,
        text: 't',
        correctAnswer: 'a',
        incorrectAnswers: const ['b', 'c', 'd', 'e'],
      );
      expect(() => GameEngine(soloConfig()).start([bad]), throwsArgumentError);
    });
    test('answering an option not shown throws ArgumentError', () {
      final e = started(soloConfig());
      expect(() => e.answer('nonsense', fast), throwsArgumentError);
      expect(e.isAnswered, isFalse);
    });
    test('answering a removed option throws ArgumentError', () {
      final e = started(soloConfig());
      final removed = e.useFiftyFifty(random: Random(1));
      expect(() => e.answer(removed.first, fast), throwsArgumentError);
    });
  });

  group('scoring and streaks', () {
    test('accumulates exact totals across a sequence', () {
      final e = started(soloConfig(count: 6));
      // correct instantly, streak 0 -> 150
      var o = right(e);
      expect(o.points, 150);
      expect(o.isCorrect, isTrue);
      expect(o.streakAfter, 1);
      expect(e.currentScore, 150);
      e.next();
      // prev 1 -> (100+50)*1.1 = 165
      o = right(e);
      expect(o.points, 165);
      expect(o.streakAfter, 2);
      expect(e.currentStreak, 2);
      e.next();
      // prev 2, 10 s -> (100+25)*1.2 = 150
      o = right(e, const Duration(seconds: 10));
      expect(o.points, 150);
      expect(o.streakAfter, 3);
      e.next();
      // wrong -> 0, streak reset
      o = wrong(e);
      expect(o.points, 0);
      expect(o.isCorrect, isFalse);
      expect(o.skipped, isFalse);
      expect(o.timedOut, isFalse);
      expect(o.streakAfter, 0);
      expect(e.currentStreak, 0);
      expect(e.currentScore, 150 + 165 + 150);
      e.next();
      // streak restarted -> 150
      o = right(e);
      expect(o.points, 150);
      expect(o.streakAfter, 1);
      e.next();
      // prev 1 -> 165
      right(e);
      expect(e.currentScore, 150 + 165 + 150 + 150 + 165);
      e.next();
      expect(e.phase, GamePhase.finished);
    });

    test('long streak caps the multiplier at 1.5', () {
      final e = started(soloConfig(count: 8));
      final points = <int>[];
      for (var i = 0; i < 8; i++) {
        points.add(right(e).points);
        e.next();
      }
      expect(points, [150, 165, 180, 195, 210, 225, 225, 225]);
    });

    test('outcome exposes chosen and correct answers', () {
      final e = started(soloConfig());
      final o = wrong(e);
      expect(o.chosenAnswer, e.currentQuestion.incorrectAnswers.first);
      expect(o.correctAnswer, e.currentQuestion.correctAnswer);
    });
  });

  group('skip', () {
    test('scores 0, keeps the streak and is flagged skipped', () {
      final e = started(soloConfig());
      right(e);
      e.next();
      right(e);
      e.next();
      expect(e.canSkip, isTrue);
      final o = e.skip();
      expect(o.skipped, isTrue);
      expect(o.isCorrect, isFalse);
      expect(o.points, 0);
      expect(o.chosenAnswer, isNull);
      expect(o.streakAfter, 2);
      expect(e.currentStreak, 2);
      expect(e.isAnswered, isTrue);
      e.next();
      // streak 2 still counts: (100+50)*1.2 = 180
      expect(right(e).points, 180);
    });

    test('cannot be used twice', () {
      final e = started(soloConfig());
      e.skip();
      e.next();
      expect(e.canSkip, isFalse);
      expect(e.skip, throwsStateError);
    });

    test('cannot skip an already answered question', () {
      final e = started(soloConfig());
      right(e);
      expect(e.canSkip, isFalse);
      expect(e.skip, throwsStateError);
    });

    test('sets AnswerRecord.skipped only for skips', () {
      final e = started(soloConfig());
      e.skip();
      e.next();
      right(e);
      e.next();
      e.timeOut();
      e.next();
      wrong(e);
      e.next();
      right(e);
      e.next();
      final answers = e.results.single.answers;
      expect(answers.map((a) => a.skipped), [true, false, false, false, false]);
    });
  });

  group('50/50', () {
    test('leaves 2 visible options including the correct answer', () {
      final e = started(soloConfig());
      expect(e.canUseFiftyFifty, isTrue);
      expect(e.visibleOptions, hasLength(4));
      final removed = e.useFiftyFifty(random: Random(3));
      expect(removed, hasLength(2));
      expect(e.removedOptions, removed);
      expect(e.visibleOptions, hasLength(2));
      expect(e.visibleOptions, contains(e.currentQuestion.correctAnswer));
      for (final r in removed) {
        expect(e.visibleOptions, isNot(contains(r)));
        expect(e.currentQuestion.incorrectAnswers, contains(r));
      }
    });

    test('can be used once per game', () {
      final e = started(soloConfig());
      e.useFiftyFifty();
      expect(e.canUseFiftyFifty, isFalse);
      expect(e.useFiftyFifty, throwsStateError);
      right(e);
      e.next();
      expect(e.canUseFiftyFifty, isFalse);
      expect(e.useFiftyFifty, throwsStateError);
    });

    test('removed options reset on the next question', () {
      final e = started(soloConfig());
      e.useFiftyFifty();
      right(e);
      e.next();
      expect(e.removedOptions, isEmpty);
      expect(e.visibleOptions, hasLength(4));
    });

    test('correct answer still scores after using 50/50', () {
      final e = started(soloConfig());
      e.useFiftyFifty();
      expect(right(e).points, 150);
    });
  });

  group('timeOut', () {
    test('gives 0 points, resets the streak and records 20 s', () {
      final e = started(soloConfig());
      right(e);
      e.next();
      final o = e.timeOut();
      expect(o.timedOut, isTrue);
      expect(o.isCorrect, isFalse);
      expect(o.skipped, isFalse);
      expect(o.points, 0);
      expect(o.chosenAnswer, isNull);
      expect(o.streakAfter, 0);
      expect(e.currentStreak, 0);
      expect(e.currentScore, 150);
      e.next();
      expect(
        e.results.single.answers.last.timeTaken,
        const Duration(seconds: 20),
      );
    });
  });

  group('late and negative times', () {
    for (final secs in [20, 25]) {
      test('correct answer at $secs s counts as a timeout', () {
        final e = started(soloConfig());
        right(e);
        e.next();
        final o = right(e, Duration(seconds: secs));
        expect(o.isCorrect, isFalse);
        expect(o.timedOut, isTrue);
        expect(o.chosenAnswer, isNull);
        expect(o.points, 0);
        expect(o.streakAfter, 0);
        expect(e.currentStreak, 0);
        expect(e.currentScore, 150);
        e.next();
        final rec = e.results.single.answers.last;
        expect(rec.timeTaken, const Duration(seconds: 20));
      });
    }

    test('late answer with a removed or unknown option times out', () {
      final e = started(soloConfig());
      final removed = e.useFiftyFifty(random: Random(2));
      final o = e.answer(removed.first, const Duration(seconds: 21));
      expect(o.timedOut, isTrue);
      expect(o.points, 0);
      e.next();
      final o2 = e.answer('not an option', const Duration(seconds: 20));
      expect(o2.timedOut, isTrue);
    });

    test('negative timeTaken throws ArgumentError', () {
      final e = started(soloConfig());
      expect(() => right(e, const Duration(seconds: -3)), throwsArgumentError);
      expect(e.isAnswered, isFalse);
    });

    test('correct answer at 19.999 s scores 100 and extends the streak', () {
      final e = started(soloConfig());
      final o = right(e, const Duration(milliseconds: 19999));
      expect(o.points, 100);
      expect(o.isCorrect, isTrue);
      expect(o.streakAfter, 1);
    });
  });

  group('construction and validation', () {
    test('invalid config throws ArgumentError', () {
      expect(() => GameEngine(soloWith(const [])), throwsArgumentError);
      expect(
        () => GameEngine(soloWith(const ['a', 'b', 'c'])),
        throwsArgumentError,
      );
    });

    test('duplicate options throw ArgumentError', () {
      Question q(List<String> wrong) => Question(
        id: 'd',
        category: 'c',
        difficulty: Difficulty.easy,
        text: 't',
        correctAnswer: 'a',
        incorrectAnswers: wrong,
      );
      expect(
        () => GameEngine(soloConfig()).start([
          q(['a', 'b', 'c']),
        ]),
        throwsArgumentError,
      );
      expect(
        () => GameEngine(soloConfig()).start([
          q(['b', 'b', 'c']),
        ]),
        throwsArgumentError,
      );
    });

    test('player names are copied, later mutation has no effect', () {
      final names = ['Ann', 'Bob'];
      final e = GameEngine(ppConfig(names: names));
      names[0] = 'Changed';
      names.add('Extra');
      e.start(makeQuestions(5));
      expect(e.currentPlayerName, 'Ann');
      expect(e.results.map((r) => r.name), ['Ann', 'Bob']);
    });
  });

  group('between turns', () {
    GameEngine atBreak() {
      final e = started(ppConfig());
      for (var i = 0; i < 5; i++) {
        right(e);
        e.next();
      }
      return e;
    }

    test('next, answer and currentQuestion throw StateError', () {
      final e = atBreak();
      expect(e.phase, GamePhase.betweenTurns);
      expect(e.next, throwsStateError);
      expect(() => e.answer('right0', fast), throwsStateError);
      expect(() => e.currentQuestion, throwsStateError);
    });
  });

  group('lifeline combinations', () {
    test('50/50 then skip on the same question consumes both', () {
      final e = started(soloConfig());
      e.useFiftyFifty();
      final o = e.skip();
      expect(o.skipped, isTrue);
      e.next();
      expect(e.canUseFiftyFifty, isFalse);
      expect(e.canSkip, isFalse);
    });
  });

  group('results and match result (solo)', () {
    test('winners can be read mid-game without throwing', () {
      final e = started(ppConfig());
      expect(() => e.winners, returnsNormally);
      right(e);
      expect(() => e.winners, returnsNormally);
    });

    test('exposed lists are unmodifiable', () {
      final e = started(soloConfig());
      e.useFiftyFifty();
      expect(
        () => e.questions.add(makeQuestions(1).first),
        throwsUnsupportedError,
      );
      expect(() => e.removedOptions.add('x'), throwsUnsupportedError);
      for (var i = 0; i < 5; i++) {
        right(e);
        e.next();
      }
      expect(() => e.results.clear(), throwsUnsupportedError);
      expect(() => e.results.first.answers.clear(), throwsUnsupportedError);
    });

    GameEngine finishedSolo() {
      final e = started(soloConfig());
      right(e); // 150
      e.next();
      right(e); // 165
      e.next();
      wrong(e); // 0
      e.next();
      e.skip();
      e.next();
      right(e, const Duration(seconds: 10)); // (125)*1.0 = 125
      e.next();
      return e;
    }

    test('PlayerResult has score, best streak and correct count', () {
      final r = finishedSolo().results.single;
      expect(r.name, 'You');
      expect(r.score, 150 + 165 + 125);
      expect(r.bestStreak, 2);
      expect(r.correctCount, 3);
      expect(r.answers, hasLength(5));
    });

    test('winners is the single player', () {
      expect(finishedSolo().winners.single.name, 'You');
    });

    test('toMatchResult fills solo fields', () {
      final e = finishedSolo();
      final at = DateTime(2026, 1, 2);
      final m = e.toMatchResult(id: 'm1', playedAt: at);
      expect(m.id, 'm1');
      expect(m.playedAt, at);
      expect(m.mode, GameMode.solo);
      expect(m.category, 'Test');
      expect(m.difficulty, Difficulty.easy);
      expect(m.totalScore, 440);
      expect(m.answers, hasLength(5));
      expect(m.answers.first.pointsEarned, 150);
      expect(m.answers.first.question.id, 'q0');
      expect(m.answers[3].skipped, isTrue);
      expect(m.playerScores, isEmpty);
      expect(m.correctCount, 3);
      expect(m.challengeId, isNull);
    });

    test('toMatchResult keeps the challenge id of a challenge game', () {
      final e = started(
        const GameConfig(
          mode: GameMode.challenge,
          categoryName: 'Test',
          difficulty: Difficulty.easy,
          questionCount: 5,
          challengeId: 'c7',
        ),
      );
      for (var i = 0; i < 5; i++) {
        right(e);
        e.next();
      }
      final m = e.toMatchResult(id: 'm1', playedAt: DateTime(2026));
      expect(m.mode, GameMode.challenge);
      expect(m.challengeId, 'c7');
    });
  });

  group('pass and play', () {
    /// Plays one full turn: [plan] gives an action per question.
    void playTurn(GameEngine e, List<String> plan) {
      for (final a in plan) {
        switch (a) {
          case 'r':
            right(e);
          case 'w':
            wrong(e);
          case 's':
            e.skip();
          case 't':
            e.timeOut();
        }
        e.next();
      }
    }

    test('enters betweenTurns after each non-last player and finishes', () {
      final e = started(ppConfig(count: 5));
      expect(e.currentPlayerIndex, 0);
      expect(e.currentPlayerName, 'Ann');
      expect(e.nextPlayerName, isNull);
      playTurn(e, List.filled(5, 'r'));
      expect(e.phase, GamePhase.betweenTurns);
      expect(e.nextPlayerName, 'Bob');

      e.startNextTurn();
      expect(e.phase, GamePhase.playing);
      expect(e.currentPlayerIndex, 1);
      expect(e.currentPlayerName, 'Bob');
      playTurn(e, List.filled(5, 'r'));
      expect(e.phase, GamePhase.betweenTurns);

      e.startNextTurn();
      expect(e.currentPlayerName, 'Cy');
      playTurn(e, List.filled(5, 'r'));
      expect(e.phase, GamePhase.finished);
    });

    test('startNextTurn after finishing throws StateError', () {
      final e = started(ppConfig(names: ['A', 'B'], count: 5));
      playTurn(e, List.filled(5, 'r'));
      e.startNextTurn();
      playTurn(e, List.filled(5, 'r'));
      expect(e.startNextTurn, throwsStateError);
    });

    test('lifelines, score and streak reset per player', () {
      final e = started(ppConfig(count: 5));
      e.useFiftyFifty();
      e.skip();
      e.next();
      right(e);
      e.next();
      right(e);
      e.next();
      right(e);
      e.next();
      right(e);
      e.next();
      expect(e.phase, GamePhase.betweenTurns);

      e.startNextTurn();
      expect(e.questionIndex, 0);
      expect(e.currentScore, 0);
      expect(e.currentStreak, 0);
      expect(e.canUseFiftyFifty, isTrue);
      expect(e.canSkip, isTrue);
      expect(e.removedOptions, isEmpty);
      expect(e.isAnswered, isFalse);
      // streak restarted: first answer is 150, not boosted
      expect(right(e).points, 150);
    });

    test('everyone answers the same questions in the same order', () {
      final e = started(ppConfig(count: 5));
      playTurn(e, List.filled(5, 'r'));
      e.startNextTurn();
      playTurn(e, List.filled(5, 'w'));
      e.startNextTurn();
      playTurn(e, List.filled(5, 't'));
      final ids = [
        for (final r in e.results) [for (final a in r.answers) a.question.id],
      ];
      expect(ids[0], ['q0', 'q1', 'q2', 'q3', 'q4']);
      expect(ids[1], ids[0]);
      expect(ids[2], ids[0]);
    });

    test('results are in config order and winner has highest score', () {
      final e = started(ppConfig(count: 5));
      playTurn(e, ['r', 'w', 'w', 'w', 'w']); // 150
      e.startNextTurn();
      playTurn(e, ['r', 'r', 'w', 'w', 'w']); // 150 + 165
      e.startNextTurn();
      playTurn(e, ['w', 'w', 'w', 'w', 'w']); // 0
      expect(e.results.map((r) => r.name), ['Ann', 'Bob', 'Cy']);
      expect(e.results.map((r) => r.score), [150, 315, 0]);
      expect(e.winners.map((r) => r.name), ['Bob']);
    });

    test('winners includes every tied top player', () {
      final e = started(ppConfig(count: 5));
      playTurn(e, ['r', 'w', 'w', 'w', 'w']); // 150
      e.startNextTurn();
      playTurn(e, ['r', 'w', 'w', 'w', 'w']); // 150
      e.startNextTurn();
      playTurn(e, ['w', 'w', 'w', 'w', 'w']); // 0
      expect(e.winners.map((r) => r.name), ['Ann', 'Bob']);
    });

    test('toMatchResult uses player 1 for answers and lists all scores', () {
      final e = started(ppConfig(count: 5));
      playTurn(e, ['r', 'r', 'w', 'w', 'w']); // 315
      e.startNextTurn();
      playTurn(e, ['r', 'w', 'w', 'w', 'w']); // 150
      e.startNextTurn();
      playTurn(e, ['w', 'w', 'w', 'w', 'w']); // 0
      final m = e.toMatchResult(id: 'pp', playedAt: DateTime(2026));
      expect(m.mode, GameMode.passAndPlay);
      expect(m.totalScore, 315);
      expect(m.answers, hasLength(5));
      expect(m.answers.where((a) => a.isCorrect), hasLength(2));
      expect(m.playerScores.map((p) => p.name), ['Ann', 'Bob', 'Cy']);
      expect(m.playerScores.map((p) => p.score), [315, 150, 0]);
    });

    test('per-player best streak is tracked independently', () {
      final e = started(ppConfig(count: 5));
      playTurn(e, ['r', 'r', 'r', 'w', 'r']);
      e.startNextTurn();
      playTurn(e, ['r', 'w', 'r', 'w', 'r']);
      e.startNextTurn();
      playTurn(e, ['w', 'w', 'w', 'w', 'w']);
      expect(e.results.map((r) => r.bestStreak), [3, 1, 0]);
    });
  });
}
