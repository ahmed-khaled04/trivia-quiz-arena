import 'dart:math';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/game/game_config.dart';
import 'package:quiz_arena/core/game/game_engine.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/data/models/game_mode.dart';
import 'package:quiz_arena/data/remote/api_exception.dart';
import 'package:quiz_arena/features/game/view_models/game_view_model.dart';

import 'game_test_helpers.dart';

/// Runs [body] in fake time with a view-model whose clock follows the fake
/// time, so `async.elapse` moves both the ticker and the deadline maths.
void runFake(
  void Function(
    FakeAsync async,
    GameViewModel vm,
    FakeQuizRepository quiz,
    FakeStatsRepository stats,
  )
  body, {
  FakeQuizRepository? quiz,
  FakeStatsRepository? stats,
}) {
  fakeAsync((async) {
    final start = DateTime(2026, 12, 4, 10);
    final q = quiz ?? FakeQuizRepository();
    final s = stats ?? FakeStatsRepository();
    final vm = GameViewModel(
      quizRepository: q,
      statsRepository: s,
      clock: () => start.add(async.elapsed),
      random: Random(1),
    );
    body(async, vm, q, s);
    vm.dispose();
    async.flushMicrotasks();
  });
}

/// Starts [config] with [count] questions and settles the future.
void start(FakeAsync async, GameViewModel vm, GameConfig config, int count) {
  late bool ok;
  vm.startWithQuestions(config, makeQuestions(count)).then((v) => ok = v);
  async.flushMicrotasks();
  expect(ok, isTrue);
}

String rightAnswer(GameViewModel vm) => vm.currentQuestion!.correctAnswer;
String wrongAnswer(GameViewModel vm) =>
    vm.visibleOptions.firstWhere((o) => o != rightAnswer(vm));

void main() {
  group('starting', () {
    test('safe defaults without a game', () {
      runFake((async, vm, _, _) {
        expect(vm.hasGame, isFalse);
        expect(vm.phase, isNull);
        expect(vm.currentQuestion, isNull);
        expect(vm.visibleOptions, isEmpty);
        expect(vm.questionNumber, 0);
        expect(vm.totalQuestions, 0);
        expect(vm.currentScore, 0);
        expect(vm.timeLeft, Duration.zero);
        expect(vm.timeLeftFraction, 0);
        expect(vm.canSkip, isFalse);
        expect(vm.canUseFiftyFifty, isFalse);
        expect(vm.results, isEmpty);
        expect(vm.winners, isEmpty);
        expect(vm.lastResult, isNull);
        // Actions are harmless no-ops.
        vm
          ..selectAnswer('x')
          ..useFiftyFifty()
          ..skip()
          ..nextQuestion()
          ..startNextTurn()
          ..quit();
      });
    });

    test('startGame fetches with the config and starts the countdown', () {
      runFake((async, vm, quiz, _) {
        final loading = <bool>[];
        vm.addListener(() => loading.add(vm.isLoading));
        late bool ok;
        vm.startGame(soloConfig(count: 5)).then((v) => ok = v);
        expect(vm.isLoading, isTrue);
        async.flushMicrotasks();

        expect(ok, isTrue);
        expect(loading.first, isTrue);
        expect(vm.isLoading, isFalse);
        expect(vm.errorMessage, isNull);
        expect(quiz.requests.single, (
          categoryId: 17,
          difficulty: Difficulty.easy,
          amount: 5,
        ));
        expect(vm.hasGame, isTrue);
        expect(vm.phase, GamePhase.playing);
        expect(vm.questionNumber, 1);
        expect(vm.totalQuestions, 5);
        expect(vm.visibleOptions, hasLength(4));
        expect(vm.timeLeft, const Duration(seconds: 20));
        expect(vm.timeLeftFraction, 1.0);
        expect(vm.isPassAndPlay, isFalse);
        expect(vm.currentPlayerName, 'You');
        expect(async.periodicTimerCount, 1);
      });
    });

    test('startGame reports a fetch failure', () {
      runFake((async, vm, quiz, _) {
        late bool ok;
        vm.startGame(soloConfig()).then((v) => ok = v);
        async.flushMicrotasks();

        expect(ok, isFalse);
        expect(vm.isLoading, isFalse);
        expect(vm.hasGame, isFalse);
        expect(vm.errorMessage, isNotNull);
        expect(async.periodicTimerCount, 0);
      }, quiz: FakeQuizRepository(error: Exception('offline')));
    });

    test('startGame gives the reason when the API fails', () {
      runFake((async, vm, quiz, _) {
        vm.startGame(soloConfig());
        async.flushMicrotasks();

        expect(vm.errorMessage, const NoConnectionException().message);
      }, quiz: FakeQuizRepository(error: const NoConnectionException()));
    });

    test('startGame reports an empty question list', () {
      runFake((async, vm, quiz, _) {
        late bool ok;
        vm.startGame(soloConfig()).then((v) => ok = v);
        async.flushMicrotasks();
        expect(ok, isFalse);
        expect(vm.hasGame, isFalse);
        expect(vm.errorMessage, contains('No questions'));
      }, quiz: FakeQuizRepository(count: 0));
    });

    test('an invalid config is rejected without fetching', () {
      runFake((async, vm, quiz, _) {
        late bool ok;
        vm
            .startGame(passAndPlayConfig(names: const ['Solo']))
            .then((v) => ok = v);
        async.flushMicrotasks();
        expect(ok, isFalse);
        expect(vm.errorMessage, 'Pass & Play needs 2 to 4 players.');
        expect(quiz.requests, isEmpty);
        expect(vm.hasGame, isFalse);
      });
    });

    test('a new game discards the previous one', () {
      runFake((async, vm, _, _) {
        start(async, vm, soloConfig(), 5);
        vm.selectAnswer(rightAnswer(vm));
        start(async, vm, soloConfig(count: 6), 6);
        expect(vm.currentScore, 0);
        expect(vm.isAnswered, isFalse);
        expect(vm.totalQuestions, 6);
        expect(async.periodicTimerCount, 1);
      });
    });

    test('quitting while loading drops the late questions', () {
      runFake((async, vm, _, _) {
        late bool ok;
        vm.startGame(soloConfig()).then((v) => ok = v);
        vm.quit();
        async.flushMicrotasks();
        expect(ok, isFalse);
        expect(vm.hasGame, isFalse);
        expect(vm.isLoading, isFalse);
        expect(async.periodicTimerCount, 0);
      });
    });
  });

  group('answering', () {
    test('a correct answer scores from the time taken', () {
      runFake((async, vm, _, _) {
        start(async, vm, soloConfig(), 5);
        async.elapse(const Duration(seconds: 4));
        vm.selectAnswer(rightAnswer(vm));

        // (100 + 40 time bonus) * 1.0
        expect(vm.lastOutcome!.isCorrect, isTrue);
        expect(vm.lastOutcome!.points, 140);
        expect(vm.currentScore, 140);
        expect(vm.currentStreak, 1);
        expect(vm.isAnswered, isTrue);
        expect(vm.canSkip, isFalse);
        expect(vm.canUseFiftyFifty, isFalse);
        expect(vm.results.single.answers.single.timeTaken.inSeconds, 4);

        // The timer is frozen and stopped while the feedback shows.
        expect(async.periodicTimerCount, 0);
        async.elapse(const Duration(seconds: 30));
        expect(vm.timeLeft, const Duration(seconds: 16));
        expect(vm.isAnswered, isTrue);

        vm.nextQuestion();
        expect(vm.questionNumber, 2);
        expect(vm.lastOutcome, isNull);
        expect(vm.timeLeft, const Duration(seconds: 20));
        async.elapse(const Duration(seconds: 2));
        vm.selectAnswer(rightAnswer(vm));
        // (100 + 45) * 1.1 = 159.5, rounded half up.
        expect(vm.lastOutcome!.points, 160);
        expect(vm.currentScore, 300);
        expect(vm.currentStreak, 2);
      });
    });

    test('a wrong answer scores 0 and resets the streak', () {
      runFake((async, vm, _, _) {
        start(async, vm, soloConfig(), 5);
        vm.selectAnswer(rightAnswer(vm));
        vm.nextQuestion();
        final wrong = wrongAnswer(vm);
        vm.selectAnswer(wrong);
        expect(vm.lastOutcome!.isCorrect, isFalse);
        expect(vm.lastOutcome!.chosenAnswer, wrong);
        expect(vm.lastOutcome!.points, 0);
        expect(vm.currentStreak, 0);
      });
    });

    test('a double tap and unknown options are ignored', () {
      runFake((async, vm, _, _) {
        start(async, vm, soloConfig(), 5);
        vm.selectAnswer('not an option');
        expect(vm.isAnswered, isFalse);
        vm.selectAnswer(rightAnswer(vm));
        final score = vm.currentScore;
        vm.selectAnswer(rightAnswer(vm));
        vm.selectAnswer(wrongAnswer(vm));
        expect(vm.currentScore, score);
        expect(vm.results.single.answers, hasLength(1));
      });
    });

    test('the countdown expiring times the question out', () {
      runFake((async, vm, _, _) {
        start(async, vm, soloConfig(), 5);
        var notifications = 0;
        vm.addListener(() => notifications++);

        async.elapse(const Duration(seconds: 15));
        expect(vm.isTimeRunningOut, isTrue);
        expect(vm.secondsLeft, 5);
        expect(vm.timeLeftFraction, closeTo(0.25, 1e-9));
        expect(notifications, greaterThan(10)); // the ticker repaints

        async.elapse(const Duration(seconds: 4, milliseconds: 900));
        expect(vm.isAnswered, isFalse);

        async.elapse(const Duration(milliseconds: 200));
        expect(vm.isAnswered, isTrue);
        expect(vm.lastOutcome!.timedOut, isTrue);
        expect(vm.lastOutcome!.points, 0);
        expect(vm.timeLeft, Duration.zero);
        expect(async.periodicTimerCount, 0);

        // A late tap after the timeout changes nothing.
        vm.selectAnswer(rightAnswer(vm));
        expect(vm.lastOutcome!.timedOut, isTrue);
      });
    });

    test('an answer landing after the deadline counts as a timeout', () {
      fakeAsync((async) {
        // A ticker slower than the question, so it cannot fire first.
        final vm = GameViewModel(
          quizRepository: FakeQuizRepository(),
          statsRepository: FakeStatsRepository(),
          clock: () => DateTime(2026).add(async.elapsed),
          tickInterval: const Duration(minutes: 1),
        );
        start(async, vm, soloConfig(), 5);
        async.elapse(const Duration(seconds: 25));
        expect(vm.isAnswered, isFalse);
        expect(vm.timeLeft, Duration.zero);
        vm.selectAnswer(rightAnswer(vm));
        expect(vm.lastOutcome!.timedOut, isTrue);
        expect(vm.currentScore, 0);
        vm.dispose();
      });
    });
  });

  group('pause', () {
    test('pause stops the countdown and resume continues it', () {
      runFake((async, vm, _, _) {
        start(async, vm, soloConfig(), 5);
        async.elapse(const Duration(seconds: 5));
        expect(vm.secondsLeft, 15);

        vm.pause();
        expect(vm.isPaused, isTrue);
        expect(async.periodicTimerCount, 0);
        async.elapse(const Duration(minutes: 1));
        expect(vm.secondsLeft, 15);
        expect(vm.isAnswered, isFalse);

        vm.resume();
        expect(vm.isPaused, isFalse);
        expect(async.periodicTimerCount, 1);
        async.elapse(const Duration(seconds: 5));
        expect(vm.secondsLeft, 10);
      });
    });

    test('answers and lifelines are blocked while paused', () {
      runFake((async, vm, _, _) {
        start(async, vm, soloConfig(), 5);
        vm.pause();

        expect(vm.canSkip, isFalse);
        expect(vm.canUseFiftyFifty, isFalse);
        vm.selectAnswer(rightAnswer(vm));
        expect(vm.isAnswered, isFalse);
      });
    });

    test('pause is not allowed once the question is answered', () {
      runFake((async, vm, _, _) {
        start(async, vm, soloConfig(), 5);
        vm.selectAnswer(rightAnswer(vm));

        expect(vm.canPause, isFalse);
        vm.pause();
        expect(vm.isPaused, isFalse);
      });
    });
  });

  group('lifelines', () {
    test('skip scores 0, keeps the streak and can be used once', () {
      runFake((async, vm, _, _) {
        start(async, vm, soloConfig(), 5);
        vm.selectAnswer(rightAnswer(vm));
        vm.nextQuestion();

        vm.skip();
        expect(vm.lastOutcome!.skipped, isTrue);
        expect(vm.lastOutcome!.correctAnswer, 'Right 1');
        expect(vm.currentStreak, 1);
        expect(async.periodicTimerCount, 0);

        vm.nextQuestion();
        expect(vm.canSkip, isFalse);
        vm.skip(); // no-op, no crash
        expect(vm.isAnswered, isFalse);
      });
    });

    test('50/50 removes two wrong options, once', () {
      runFake((async, vm, _, _) {
        start(async, vm, soloConfig(), 5);
        vm.useFiftyFifty();
        expect(vm.visibleOptions, hasLength(2));
        expect(vm.visibleOptions, contains(rightAnswer(vm)));
        expect(vm.allOptions, hasLength(4));
        expect(vm.canUseFiftyFifty, isFalse);
        vm.useFiftyFifty(); // double tap: no-op
        expect(vm.visibleOptions, hasLength(2));

        // A removed option cannot be picked.
        final removed = vm.allOptions.firstWhere(
          (o) => !vm.visibleOptions.contains(o),
        );
        vm.selectAnswer(removed);
        expect(vm.isAnswered, isFalse);

        vm.selectAnswer(rightAnswer(vm));
        vm.nextQuestion();
        expect(vm.visibleOptions, hasLength(4));
        expect(vm.canUseFiftyFifty, isFalse);
      });
    });
  });

  group('turns and finishing', () {
    test('pass-and-play hands over between turns', () {
      runFake((async, vm, _, stats) {
        start(async, vm, passAndPlayConfig(), 2);
        expect(vm.isPassAndPlay, isTrue);
        expect(vm.currentPlayerName, 'Ann');
        expect(vm.hasMoreTurns, isTrue);

        vm.selectAnswer(rightAnswer(vm));
        vm.nextQuestion();
        expect(vm.isLastQuestion, isTrue);
        vm.selectAnswer(wrongAnswer(vm));
        final annScore = vm.currentScore;
        vm.nextQuestion();

        expect(vm.phase, GamePhase.betweenTurns);
        expect(vm.nextPlayerName, 'Bob');
        expect(vm.currentPlayerName, 'Ann');
        expect(vm.currentScore, annScore);
        expect(vm.currentQuestion, isNull);
        expect(async.periodicTimerCount, 0);

        // The clock does not run between turns.
        async.elapse(const Duration(minutes: 1));
        expect(vm.phase, GamePhase.betweenTurns);

        vm.startNextTurn();
        expect(vm.phase, GamePhase.playing);
        expect(vm.currentPlayerName, 'Bob');
        expect(vm.questionNumber, 1);
        expect(vm.currentScore, 0);
        expect(vm.canSkip, isTrue);
        expect(vm.timeLeft, const Duration(seconds: 20));
        expect(async.periodicTimerCount, 1);
        vm.startNextTurn(); // double tap: no-op
        expect(vm.currentPlayerName, 'Bob');

        vm.skip();
        vm.nextQuestion();
        vm.skip(); // already used: no-op
        async.elapse(const Duration(seconds: 21));
        expect(vm.lastOutcome!.timedOut, isTrue);
        expect(vm.hasMoreTurns, isFalse);
        vm.nextQuestion();

        expect(vm.phase, GamePhase.finished);
        expect(vm.results.map((r) => r.name), ['Ann', 'Bob']);
        expect(vm.winners.single.name, 'Ann');
        expect(vm.lastResult!.mode, GameMode.passAndPlay);
        expect(vm.lastResult!.playerScores, hasLength(2));
        expect(stats.saved, hasLength(1));
      });
    });

    test('the match is saved exactly once when the game finishes', () {
      runFake((async, vm, _, stats) {
        start(async, vm, soloConfig(), 2);
        vm.selectAnswer(rightAnswer(vm));
        vm.nextQuestion();
        expect(stats.saved, isEmpty);
        vm.selectAnswer(rightAnswer(vm));
        vm.nextQuestion();
        vm.nextQuestion(); // double tap on "See results"
        async.flushMicrotasks();

        expect(vm.phase, GamePhase.finished);
        expect(stats.saved, hasLength(1));
        final saved = stats.saved.single;
        expect(saved, same(vm.lastResult));
        expect(saved.totalScore, vm.currentScore);
        expect(saved.answers, hasLength(2));
        expect(saved.category, 'Science');
        expect(vm.errorMessage, isNull);
        expect(async.periodicTimerCount, 0);
      });
    });

    test('a challenge game is saved with its challenge id', () {
      runFake((async, vm, _, stats) {
        const config = GameConfig(
          mode: GameMode.challenge,
          categoryName: 'Science',
          difficulty: Difficulty.easy,
          questionCount: 5,
          challengeId: 'c7',
        );
        start(async, vm, config, 5);
        for (var i = 0; i < 5; i++) {
          vm.selectAnswer(rightAnswer(vm));
          vm.nextQuestion();
        }
        async.flushMicrotasks();

        expect(stats.saved.single.challengeId, 'c7');
      });
    });

    test('a failed save keeps the result and reports it', () {
      runFake((async, vm, _, stats) {
        start(async, vm, soloConfig(), 1);
        vm.skip();
        vm.nextQuestion();
        async.flushMicrotasks();
        expect(vm.lastResult, isNotNull);
        expect(vm.errorMessage, isNotNull);
      }, stats: FakeStatsRepository(error: Exception('disk full')));
    });

    test('quit cancels the timer and clears the game', () {
      runFake((async, vm, _, stats) {
        start(async, vm, soloConfig(), 5);
        vm.selectAnswer(rightAnswer(vm));
        vm.nextQuestion();
        expect(async.periodicTimerCount, 1);

        vm.quit();
        expect(async.periodicTimerCount, 0);
        expect(vm.hasGame, isFalse);
        expect(vm.phase, isNull);
        expect(vm.config, isNull);
        expect(vm.currentScore, 0);
        expect(vm.timeLeft, Duration.zero);
        expect(vm.lastOutcome, isNull);

        async.elapse(const Duration(minutes: 1));
        expect(stats.saved, isEmpty);
      });
    });

    test('dispose stops the ticker and later ticks do not notify', () {
      fakeAsync((async) {
        final vm = GameViewModel(
          quizRepository: FakeQuizRepository(),
          statsRepository: FakeStatsRepository(),
          clock: () => DateTime(2026).add(async.elapsed),
        );
        start(async, vm, soloConfig(), 5);
        vm.dispose();
        expect(async.periodicTimerCount, 0);
        async.elapse(const Duration(seconds: 30));
      });
    });
  });
}
