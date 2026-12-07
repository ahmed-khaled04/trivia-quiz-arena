import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/core/game/game_config.dart';
import 'package:quiz_arena/core/router/app_routes.dart';
import 'package:quiz_arena/core/theme/app_theme.dart';
import 'package:quiz_arena/core/widgets/voice_command_button.dart';
import 'package:quiz_arena/data/models/question.dart';
import 'package:quiz_arena/features/game/view_models/game_view_model.dart';
import 'package:quiz_arena/features/game/views/game_view.dart';
import 'package:quiz_arena/features/game/widgets/answer_option_button.dart';

import '../../helpers/test_app.dart';
import 'game_test_helpers.dart';

const _long =
    'Which of these famously long-named places, often quoted in trivia '
    'nights all around the world, is actually found in Wales';

/// Pumps the game screen inside a small router (game, home, results) with a
/// view-model whose clock follows the test's fake time. Returns the vm.
Future<GameViewModel> pumpGame(
  WidgetTester tester, {
  Size size = const Size(360, 640),
  GameConfig? config,
  List<Question>? questions,
  FakeStatsRepository? stats,
  bool start = true,
}) async {
  setWindowSize(tester, size);
  final vm = GameViewModel(
    quizRepository: FakeQuizRepository(),
    statsRepository: stats ?? FakeStatsRepository(),
    clock: () => tester.binding.clock.now(),
    random: Random(1),
  );
  if (start) {
    final ok = await vm.startWithQuestions(
      config ?? soloConfig(),
      questions ?? makeQuestions(5),
    );
    expect(ok, isTrue);
  }
  final router = GoRouter(
    initialLocation: AppRoutes.game,
    routes: [
      GoRoute(path: AppRoutes.game, builder: (_, _) => const GameView()),
      GoRoute(
        path: AppRoutes.home,
        builder: (_, _) => const Scaffold(body: Text('Home screen')),
      ),
      GoRoute(
        path: AppRoutes.results,
        builder: (_, _) => const Scaffold(body: Text('Results screen')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ChangeNotifierProvider.value(
      value: vm,
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ),
  );
  await tester.pump();
  return vm;
}

/// Unmounts the app and disposes the vm so no periodic timer is left.
Future<void> cleanUp(WidgetTester tester, GameViewModel vm) async {
  await tester.pumpWidget(const SizedBox());
  vm.dispose();
}

/// Lets the switch / fade animations finish (pumpAndSettle would also run
/// the countdown). The first frame starts the animations, the second ends
/// them and the AnimatedSwitcher drops its outgoing child on the third.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump();
}

/// Scrolls [finder] into view (long texts push it down) and taps it.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await settle(tester);
}

Finder option(int i) => find.byKey(ValueKey('answer-option-$i'));

double dy(WidgetTester tester, int i) => tester.getTopLeft(option(i)).dy;

Future<void> tapAnswer(
  WidgetTester tester,
  GameViewModel vm, {
  required bool correct,
}) async {
  final q = vm.currentQuestion!;
  final target = correct ? q.correctAnswer : q.incorrectAnswers.first;
  await tapVisible(tester, option(vm.allOptions.indexOf(target)));
}

String secondsShown(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('countdown-seconds'))).data!;

void main() {
  testWidgets('phone portrait shows the options in one column', (tester) async {
    final vm = await pumpGame(tester, size: const Size(360, 640));

    expect(find.text('Question 1 of 5'), findsOneWidget);
    expect(find.text('Question 0?'), findsOneWidget);
    expect(find.text('20'), findsOneWidget);
    final ys = [for (var i = 0; i < 4; i++) dy(tester, i)];
    expect(ys.toSet(), hasLength(4));
    for (var i = 1; i < 4; i++) {
      expect(ys[i], greaterThan(ys[i - 1]));
      expect(tester.getTopLeft(option(i)).dx, tester.getTopLeft(option(0)).dx);
    }
    for (final letter in ['A', 'B', 'C', 'D']) {
      expect(find.text(letter), findsOneWidget);
    }
    await cleanUp(tester, vm);
  });

  for (final size in const [Size(1024, 768), Size(640, 360), Size(800, 1280)]) {
    testWidgets('wide layout at $size shows the options in a 2x2 grid', (
      tester,
    ) async {
      final vm = await pumpGame(tester, size: size);

      expect(dy(tester, 0), dy(tester, 1));
      expect(dy(tester, 2), dy(tester, 3));
      expect(dy(tester, 2), greaterThan(dy(tester, 0)));
      expect(
        tester.getTopLeft(option(1)).dx,
        greaterThan(tester.getTopLeft(option(0)).dx),
      );
      await cleanUp(tester, vm);
    });
  }

  testWidgets('rotating mid-question keeps question, score and timer', (
    tester,
  ) async {
    final vm = await pumpGame(tester, size: const Size(360, 640));
    await tapAnswer(tester, vm, correct: true);
    await tapVisible(tester, find.text('Next'));
    await tester.pump(const Duration(seconds: 3));

    final question = vm.currentQuestion;
    final score = vm.currentScore;
    final timeLeft = vm.timeLeft;
    expect(score, greaterThan(0));
    expect(timeLeft, lessThan(const Duration(seconds: 17)));
    expect(secondsShown(tester), '17');

    for (final size in const [Size(640, 360), Size(360, 640)]) {
      setWindowSize(tester, size);
      await tester.pump();

      expect(vm.currentQuestion, question);
      expect(find.text(question!.text), findsOneWidget);
      expect(vm.currentScore, score);
      expect(find.text('$score pts'), findsOneWidget);
      expect(vm.questionNumber, 2);
      // Not reset to 20 s, and not paused either.
      expect(vm.timeLeft, timeLeft);
      expect(secondsShown(tester), '17');
      expect(tester.takeException(), isNull);
    }

    await tester.pump(const Duration(seconds: 2));
    expect(secondsShown(tester), '15');
    await cleanUp(tester, vm);
  });

  testWidgets('voice sheet preserves a running or paused question', (
    tester,
  ) async {
    final vm = await pumpGame(tester, size: const Size(640, 360));
    await tapAnswer(tester, vm, correct: true);
    await tapVisible(tester, find.text('Next'));

    final question = vm.currentQuestion;
    final score = vm.currentScore;
    expect(score, greaterThan(0));
    expect(vm.questionNumber, 2);

    final mic = find.byType(VoiceCommandButton);
    final listening = find.text('Listening…');
    await tester.tap(mic);
    await settle(tester);
    expect(listening, findsOneWidget);

    const elapsed = Duration(seconds: 2);
    final runningTime = vm.timeLeft;
    await tester.pump(elapsed);
    expect(vm.timeLeft, runningTime - elapsed);

    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(listening, findsNothing);
    expect(find.text('Quit game?'), findsNothing);
    expect(find.byType(GameView), findsOneWidget);
    expect(vm.isPaused, isFalse);
    expect(vm.currentQuestion, question);
    expect(vm.currentScore, score);

    await tester.tap(find.byTooltip('Pause'));
    await settle(tester);
    expect(find.text('Game paused'), findsOneWidget);
    final pausedTime = vm.timeLeft;

    await tester.tap(mic);
    await settle(tester);
    expect(listening, findsOneWidget);
    await tester.pump(elapsed);
    await tester.tap(find.widgetWithText(TextButton, 'Close'));
    await settle(tester);

    expect(listening, findsNothing);
    expect(find.text('Game paused'), findsOneWidget);
    expect(vm.isPaused, isTrue);
    expect(vm.timeLeft, pausedTime);
    expect(vm.currentQuestion, question);
    expect(vm.currentScore, score);

    await tester.tap(find.byTooltip('Resume'));
    await settle(tester);
    expect(vm.isPaused, isFalse);
    expect(vm.timeLeft, lessThan(pausedTime));
    expect(vm.questionNumber, 2);
    expect(find.text(question!.text), findsOneWidget);
    expect(tester.takeException(), isNull);
    await cleanUp(tester, vm);
  });

  testWidgets('answering shows the feedback, the colours and Next', (
    tester,
  ) async {
    final vm = await pumpGame(tester);
    expect(find.text('50/50'), findsOneWidget);

    await tapAnswer(tester, vm, correct: true);
    expect(find.text('Correct! +150'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(find.text('50/50'), findsNothing);
    final states = [
      for (var i = 0; i < 4; i++)
        tester.widget<AnswerOptionButton>(option(i)).state,
    ];
    expect(states.where((s) => s == AnswerOptionState.correct), hasLength(1));
    expect(states.where((s) => s == AnswerOptionState.faded), hasLength(3));

    await tapVisible(tester, find.text('Next'));
    expect(find.text('Question 2 of 5'), findsOneWidget);

    await tapAnswer(tester, vm, correct: false);
    expect(find.text('Wrong!'), findsOneWidget);
    expect(find.text('Answer: Right 1'), findsOneWidget);
    final wrongStates = [
      for (var i = 0; i < 4; i++)
        tester.widget<AnswerOptionButton>(option(i)).state,
    ];
    expect(wrongStates, contains(AnswerOptionState.wrong));
    expect(wrongStates, contains(AnswerOptionState.correct));
    await cleanUp(tester, vm);
  });

  testWidgets('the countdown runs out and shows the right answer', (
    tester,
  ) async {
    final vm = await pumpGame(tester);
    await tester.pump(const Duration(seconds: 16));
    expect(secondsShown(tester), '4');
    expect(vm.isTimeRunningOut, isTrue);

    await tester.pump(const Duration(seconds: 5));
    await settle(tester);
    expect(find.text("Time's up!"), findsOneWidget);
    expect(find.text('Answer: Right 0'), findsOneWidget);
    expect(secondsShown(tester), '0');
    await cleanUp(tester, vm);
  });

  testWidgets('50/50 fades two options and skip reveals the answer', (
    tester,
  ) async {
    final vm = await pumpGame(tester);
    await tapVisible(tester, find.text('50/50'));

    final removed = [
      for (var i = 0; i < 4; i++)
        if (tester.widget<AnswerOptionButton>(option(i)).state ==
            AnswerOptionState.removed)
          i,
    ];
    expect(removed, hasLength(2));
    // Removed options stay in place and are not tappable.
    expect(tester.widget<AnswerOptionButton>(option(removed[0])).onTap, isNull);
    final before = dy(tester, removed[0]);
    await tester.tap(option(removed[0]), warnIfMissed: false);
    await tester.pump();
    expect(vm.isAnswered, isFalse);
    expect(dy(tester, removed[0]), before);

    await tapVisible(tester, find.text('Skip'));
    expect(find.text('Skipped'), findsOneWidget);
    expect(find.text('Answer: Right 0'), findsOneWidget);
    await cleanUp(tester, vm);
  });

  testWidgets('the last answer leads to the results, once', (tester) async {
    final vm = await pumpGame(tester, questions: makeQuestions(1));
    await tapAnswer(tester, vm, correct: true);
    expect(find.text('See results'), findsOneWidget);

    await tester.tap(find.text('See results'));
    await tester.pumpAndSettle();
    expect(find.text('Results screen'), findsOneWidget);
    expect(vm.lastResult, isNotNull);
    await cleanUp(tester, vm);
  });

  testWidgets('back on a finished game opens the results, no dialog', (
    tester,
  ) async {
    final vm = await pumpGame(tester, questions: makeQuestions(1));
    // Finished while still on /game (e.g. reached via deep link).
    vm
      ..skip()
      ..nextQuestion();
    await settle(tester);
    expect(find.text('Game over!'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Quit game?'), findsNothing);
    expect(find.text('Results screen'), findsOneWidget);
    expect(vm.lastResult, isNotNull);
    expect(vm.results, hasLength(1));
    await cleanUp(tester, vm);
  });

  testWidgets('a save error shows once as a SnackBar on the next screen', (
    tester,
  ) async {
    final stats = FakeStatsRepository(error: Exception('disk full'))
      ..gate = Completer<void>();
    final vm = await pumpGame(
      tester,
      questions: makeQuestions(1),
      stats: stats,
    );
    await tapAnswer(tester, vm, correct: true);
    await tapVisible(tester, find.text('See results'));
    await tester.pumpAndSettle();
    expect(find.text('Results screen'), findsOneWidget);
    expect(find.byType(GameView), findsNothing);

    // The save fails only now, after the game screen is gone.
    stats.gate!.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.text("Couldn't save this match to your history."),
      findsOneWidget,
    );
    expect(vm.lastResult, isNotNull);
    await cleanUp(tester, vm);
  });

  testWidgets('a save error while still on the game screen shows once', (
    tester,
  ) async {
    final vm = await pumpGame(
      tester,
      questions: makeQuestions(1),
      stats: FakeStatsRepository(error: Exception('disk full')),
    );
    await tapAnswer(tester, vm, correct: true);
    vm.nextQuestion(); // finish without leaving the screen
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.text("Couldn't save this match to your history."),
      findsOneWidget,
    );
    expect(vm.errorMessage, isNull); // marked as shown
    await cleanUp(tester, vm);
  });

  testWidgets('pass-and-play shows the player and the hand-over', (
    tester,
  ) async {
    final vm = await pumpGame(
      tester,
      config: passAndPlayConfig(names: const ['Ann', 'Bob']),
      questions: makeQuestions(1),
    );
    expect(find.text('Ann'), findsOneWidget);

    await tapAnswer(tester, vm, correct: true);
    await tapVisible(tester, find.text('Finish turn'));

    expect(find.text('Pass the phone to Bob'), findsOneWidget);
    expect(find.textContaining('Ann scored 150 points'), findsOneWidget);
    // No clock between turns.
    await tester.pump(const Duration(minutes: 1));
    expect(find.text('Pass the phone to Bob'), findsOneWidget);

    await tester.tap(find.text("I'm ready"));
    // While the switch animates, the old hand-over must not show the new
    // turn's data (empty name, Bob's score of 0).
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Pass the phone to '), findsNothing);
    expect(find.textContaining('Bob scored'), findsNothing);
    expect(find.text('Pass the phone to Bob'), findsNothing);
    await settle(tester);
    expect(find.text('Bob'), findsOneWidget);
    expect(find.text('Question 1 of 1'), findsOneWidget);
    expect(secondsShown(tester), '20');
    await cleanUp(tester, vm);
  });

  testWidgets('closing asks first, then quits and goes home', (tester) async {
    final vm = await pumpGame(tester);
    await tester.tap(find.byTooltip('Quit game'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Quit game?'), findsOneWidget);

    await tester.tap(find.text('Keep playing'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(vm.hasGame, isTrue);

    await tester.tap(find.byTooltip('Quit game'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Quit'));
    await tester.pumpAndSettle();
    expect(vm.hasGame, isFalse);
    expect(find.text('Home screen'), findsOneWidget);
    await cleanUp(tester, vm);
  });

  testWidgets('the system back gesture also asks before quitting', (
    tester,
  ) async {
    final vm = await pumpGame(tester);
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Quit game?'), findsOneWidget);
    expect(vm.hasGame, isTrue);
    await cleanUp(tester, vm);
  });

  testWidgets('without a game it offers a way home', (tester) async {
    final vm = await pumpGame(tester, start: false);
    expect(find.text('No game in progress'), findsOneWidget);
    expect(find.byType(VoiceCommandButton).hitTestable(), findsOneWidget);
    await tester.tap(find.text('Back to home'));
    await tester.pumpAndSettle();
    expect(find.text('Home screen'), findsOneWidget);
    await cleanUp(tester, vm);
  });

  for (final size in const [
    Size(360, 640),
    Size(640, 360),
    Size(800, 400),
    Size(1024, 768),
  ]) {
    testWidgets('no overflow at $size with long text, before and after '
        'answering', (tester) async {
      final questions = [
        for (final q in makeQuestions(2, text: _long))
          Question(
            id: q.id,
            category: 'Entertainment: Japanese Anime & Manga',
            difficulty: q.difficulty,
            text: q.text,
            correctAnswer: 'Llanfairpwllgwyngyllgogerychwyrndrobwll',
            incorrectAnswers: const [
              'A rather long wrong answer that wraps',
              'Another lengthy distractor option here',
              'Short',
            ],
          ),
      ];
      final vm = await pumpGame(
        tester,
        size: size,
        config: passAndPlayConfig(names: const ['Maximilian', 'Bob']),
        questions: questions,
      );
      expect(find.byType(VoiceCommandButton).hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tapAnswer(tester, vm, correct: false);
      expect(find.text('Wrong!'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tapVisible(tester, find.text('Next'));
      await tapAnswer(tester, vm, correct: true);
      await tapVisible(tester, find.text('Finish turn'));
      expect(find.text('Pass the phone to Bob'), findsOneWidget);
      expect(find.byType(VoiceCommandButton).hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      await cleanUp(tester, vm);
    });
  }
}
