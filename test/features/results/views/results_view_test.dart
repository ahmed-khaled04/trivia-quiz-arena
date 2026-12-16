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
import 'package:quiz_arena/data/models/challenge.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/data/models/game_mode.dart';
import 'package:quiz_arena/data/models/question.dart';
import 'package:quiz_arena/data/repositories/challenge_repository.dart';
import 'package:quiz_arena/data/repositories/pack_repository.dart';
import 'package:quiz_arena/data/repositories/quiz_repository.dart';
import 'package:quiz_arena/data/repositories/settings_repository.dart';
import 'package:quiz_arena/features/game/view_models/game_view_model.dart';
import 'package:quiz_arena/features/game_setup/views/game_setup_view.dart';
import 'package:quiz_arena/features/game_setup/widgets/category_chip.dart';
import 'package:quiz_arena/features/results/views/results_view.dart';

import '../../../helpers/test_app.dart';
import '../../game/game_test_helpers.dart' as game;
import '../../game_setup/setup_fakes.dart' as setup;

/// Records sent challenges; throws [error] when set.
class _FakeChallengeRepository implements ChallengeRepository {
  Exception? error;
  final sends = <({String to, List<Question> questions, int score})>[];

  @override
  Future<Challenge> sendChallenge({
    required String toNickname,
    required String category,
    required Difficulty difficulty,
    required List<Question> questions,
    required int senderScore,
  }) async {
    sends.add((to: toNickname, questions: questions, score: senderScore));
    final failure = error;
    if (failure != null) throw failure;
    return Challenge(
      id: 'c1',
      fromNickname: 'QuizNinja',
      toNickname: toNickname,
      category: category,
      difficulty: difficulty,
      questionCount: questions.length,
      createdAt: DateTime(2026, 12, 16),
      status: ChallengeStatus.pending,
      senderScore: senderScore,
    );
  }

  @override
  Future<List<Challenge>> getSentChallenges() => throw UnimplementedError();

  @override
  Future<List<Challenge>> getReceivedChallenges() => throw UnimplementedError();

  @override
  Future<List<Question>> getChallengeQuestions(String challengeId) =>
      throw UnimplementedError();
}

/// A game clock the test advances by hand.
class _Clock {
  DateTime now = DateTime(2026, 1, 1);
  void advance(Duration d) => now = now.add(d);
}

/// What one question of a scripted turn does.
sealed class _Step {
  const _Step();
}

class _Right extends _Step {
  const _Right([this.seconds = 0]);
  final int seconds;
}

class _Wrong extends _Step {
  const _Wrong([this.seconds = 0]);
  final int seconds;
}

class _Skip extends _Step {
  const _Skip();
}

class _Timeout extends _Step {
  const _Timeout();
}

/// Plays one question per step, using the question's own options.
void _play(GameViewModel vm, _Clock clock, List<_Step> steps) {
  for (final step in steps) {
    final q = vm.currentQuestion!;
    switch (step) {
      case _Right(:final seconds):
        clock.advance(Duration(seconds: seconds));
        vm.selectAnswer(q.correctAnswer);
      case _Wrong(:final seconds):
        clock.advance(Duration(seconds: seconds));
        vm.selectAnswer(q.incorrectAnswers.first);
      case _Skip():
        vm.skip();
      case _Timeout():
        clock.advance(const Duration(seconds: 20));
        vm.selectAnswer(q.correctAnswer);
    }
    vm.nextQuestion();
  }
}

GameViewModel _newVm(_Clock clock, {game.FakeStatsRepository? stats}) =>
    GameViewModel(
      quizRepository: game.FakeQuizRepository(),
      statsRepository: stats ?? game.FakeStatsRepository(),
      clock: () => clock.now,
      random: Random(1),
    );

/// Finished solo game: right (2s), wrong (3s), skipped, timed out, right.
/// Score 145 + 150 = 295, 2/5 correct, best streak 1, total time 25s.
Future<GameViewModel> _finishedSolo(
  _Clock clock, {
  game.FakeStatsRepository? stats,
  GameConfig? config,
}) async {
  final vm = _newVm(clock, stats: stats);
  await vm.startWithQuestions(
    config ?? game.soloConfig(),
    game.makeQuestions(5),
  );
  _play(vm, clock, const [_Right(2), _Wrong(3), _Skip(), _Timeout(), _Right()]);
  expect(vm.isFinished, isTrue);
  return vm;
}

/// Finished pass-and-play game that ends 150-150 (both right on the first
/// question). Ann then misses everything; Bob skips the second question.
Future<GameViewModel> _finishedTie(_Clock clock) async {
  final vm = _newVm(clock);
  await vm.startWithQuestions(game.passAndPlayConfig(), game.makeQuestions(5));
  _play(vm, clock, const [_Right(), _Wrong(), _Wrong(), _Wrong(), _Wrong()]);
  vm.startNextTurn();
  _play(vm, clock, const [_Right(), _Skip(), _Wrong(), _Wrong(), _Wrong()]);
  expect(vm.isFinished, isTrue);
  return vm;
}

/// Results, home and setup (the real setup screen) on one router.
Future<GoRouter> _pump(
  WidgetTester tester,
  GameViewModel vm, {
  Size size = const Size(400, 3000),
  ChallengeRepository? challenges,
}) async {
  setWindowSize(tester, size);
  final router = GoRouter(
    initialLocation: AppRoutes.results,
    routes: [
      GoRoute(path: AppRoutes.results, builder: (_, _) => const ResultsView()),
      GoRoute(
        path: AppRoutes.home,
        builder: (_, _) => const Scaffold(body: Text('Home screen')),
      ),
      GoRoute(
        path: AppRoutes.setup,
        builder: (_, state) => GameSetupView(
          mode: GameMode.fromName(
            state.uri.queryParameters[AppRoutes.modeParam],
          ),
          initialConfig: state.extra as GameConfig?,
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<QuizRepository>.value(value: setup.FakeQuizRepository()),
        Provider<PackRepository>.value(value: setup.FakePackRepository()),
        Provider<SettingsRepository>.value(
          value: setup.FakeSettingsRepository(),
        ),
        ChangeNotifierProvider<GameViewModel>.value(value: vm),
        if (challenges != null)
          Provider<ChallengeRepository>.value(value: challenges),
      ],
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

String _scoreText(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('results-score'))).data!;

void main() {
  late _Clock clock;
  setUp(() => clock = _Clock());

  group('solo game', () {
    testWidgets('shows the final score, stats and game info', (tester) async {
      final vm = await _finishedSolo(clock);
      addTearDown(vm.dispose);
      await _pump(tester, vm);

      expect(find.text('Final score'), findsOneWidget);
      expect(_scoreText(tester), '295');
      expect(find.text('2/5'), findsOneWidget);
      expect(find.text('40%'), findsOneWidget);
      expect(find.text('1'), findsOneWidget); // best streak
      expect(find.text('25.0s'), findsOneWidget); // total time
      expect(find.text('Science'), findsOneWidget);
      expect(find.text('Easy'), findsOneWidget);
      expect(find.byKey(const ValueKey('results-headline')), findsNothing);
      expect(find.byType(ChoiceChip), findsNothing);
    });

    testWidgets('reviews every question with its outcome', (tester) async {
      final vm = await _finishedSolo(clock);
      addTearDown(vm.dispose);
      await _pump(tester, vm);

      expect(find.text('Answer review'), findsOneWidget);
      for (var i = 1; i <= 5; i++) {
        expect(find.text('Question $i'), findsOneWidget);
      }
      expect(find.text('Correct'), findsNWidgets(3)); // 2 pills + stat label
      expect(find.text('Wrong'), findsOneWidget);
      expect(find.text('Skipped'), findsOneWidget);
      expect(find.text('Timed out'), findsOneWidget);
      // Wrong answers show the correct one; right ones do not.
      expect(find.textContaining('Correct answer'), findsNWidgets(3));
      expect(find.text('+145 pts'), findsOneWidget);
      expect(find.text('+150 pts'), findsOneWidget);
      expect(find.text('+0 pts'), findsNWidgets(3));
    });

    testWidgets('the review shows what the player chose', (tester) async {
      final vm = await _finishedSolo(clock);
      addTearDown(vm.dispose);
      await _pump(tester, vm);

      expect(find.textContaining('Wrong 1a'), findsOneWidget);
      expect(find.textContaining('Right 0'), findsOneWidget);
    });
  });

  group('pass and play', () {
    testWidgets('announces the tie and ranks both players first', (
      tester,
    ) async {
      final vm = await _finishedTie(clock);
      addTearDown(vm.dispose);
      await _pump(tester, vm);

      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('results-headline')))
            .data,
        "It's a tie between Ann and Bob!",
      );
      expect(find.text('150 pts'), findsNWidgets(2));
      expect(
        find.descendant(
          of: find.byType(CircleAvatar),
          matching: find.text('1'),
        ),
        findsNWidgets(2), // both rank 1
      );
      expect(find.text("Ann's score"), findsOneWidget);
    });

    testWidgets('names a single winner', (tester) async {
      final vm = _newVm(clock);
      await vm.startWithQuestions(
        game.passAndPlayConfig(),
        game.makeQuestions(5),
      );
      _play(vm, clock, List.filled(5, const _Wrong()));
      vm.startNextTurn();
      _play(vm, clock, [const _Right(), ...List.filled(4, const _Wrong())]);
      addTearDown(vm.dispose);
      await _pump(tester, vm);

      expect(find.text('Bob wins!'), findsOneWidget);
    });

    testWidgets('player chips switch the summary and the review list', (
      tester,
    ) async {
      final vm = await _finishedTie(clock);
      addTearDown(vm.dispose);
      await _pump(tester, vm);

      expect(find.text("Ann's answers"), findsOneWidget);
      expect(find.text('Skipped'), findsNothing);
      expect(find.text('Wrong'), findsNWidgets(4));

      await tester.tap(find.widgetWithText(ChoiceChip, 'Bob'));
      await tester.pumpAndSettle();

      expect(find.text("Bob's answers"), findsOneWidget);
      expect(find.text("Bob's score"), findsOneWidget);
      expect(find.text('Skipped'), findsOneWidget);
      expect(find.text('Wrong'), findsNWidgets(3));
    });

    testWidgets('tapping a standings row also selects that player', (
      tester,
    ) async {
      final vm = await _finishedTie(clock);
      addTearDown(vm.dispose);
      await _pump(tester, vm);

      await tester.tap(find.text('Bob').first);
      await tester.pumpAndSettle();

      expect(find.text("Bob's answers"), findsOneWidget);
    });
  });

  group('without a finished game', () {
    testWidgets('shows the empty state and Back to home works', (tester) async {
      final vm = _newVm(clock);
      addTearDown(vm.dispose);
      await _pump(tester, vm);

      expect(find.text('No results yet'), findsOneWidget);
      expect(find.text('Play again'), findsNothing);

      await tester.tap(find.text('Back to home'));
      await tester.pumpAndSettle();

      expect(find.text('Home screen'), findsOneWidget);
    });

    testWidgets('a game still in progress is not shown as results', (
      tester,
    ) async {
      final vm = _newVm(clock);
      await vm.startWithQuestions(game.soloConfig(), game.makeQuestions(5));
      addTearDown(vm.dispose);
      await _pump(tester, vm);

      expect(find.text('No results yet'), findsOneWidget);
      expect(vm.hasGame, isTrue);
      vm.quit(); // stops the countdown timer
    });
  });

  group('layout', () {
    testWidgets('a wide window shows summary and review side by side', (
      tester,
    ) async {
      final vm = await _finishedSolo(clock);
      addTearDown(vm.dispose);
      await _pump(tester, vm, size: const Size(1280, 800));

      final summary = tester.getTopLeft(find.text('Final score'));
      final review = tester.getTopLeft(find.text('Answer review'));
      expect(review.dx, greaterThan(summary.dx + 400));
      // The actions live in the left pane, next to the summary.
      final home = tester.getTopLeft(find.text('Home'));
      expect(home.dx, lessThan(review.dx));
      expect(find.byType(VerticalDivider), findsOneWidget);
      expect(find.byType(VoiceCommandButton).hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a phone shows one column with actions at the bottom', (
      tester,
    ) async {
      final vm = await _finishedSolo(clock);
      addTearDown(vm.dispose);
      await _pump(tester, vm, size: const Size(400, 3000));

      expect(find.byType(VerticalDivider), findsNothing);
      expect(find.byType(VoiceCommandButton).hitTestable(), findsOneWidget);
      final summary = tester.getTopLeft(find.text('Final score'));
      final review = tester.getTopLeft(find.text('Answer review'));
      expect((review.dx - summary.dx).abs(), lessThan(200));
      expect(review.dy, greaterThan(summary.dy));
      expect(
        tester.getTopLeft(find.text('Play again')).dy,
        greaterThan(tester.getTopLeft(find.text('Question 5')).dy),
      );
    });
  });

  group('actions', () {
    testWidgets('Home clears the game and goes to the home screen', (
      tester,
    ) async {
      final vm = await _finishedSolo(clock);
      addTearDown(vm.dispose);
      await _pump(tester, vm);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Home'));
      await tester.pumpAndSettle();

      expect(vm.hasGame, isFalse);
      expect(find.text('Home screen'), findsOneWidget);
    });

    testWidgets('system back also clears the game and goes home', (
      tester,
    ) async {
      final vm = await _finishedSolo(clock);
      addTearDown(vm.dispose);
      await _pump(tester, vm);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(vm.hasGame, isFalse);
      expect(find.text('Home screen'), findsOneWidget);
    });

    testWidgets('Play again keeps setup choices after the voice sheet', (
      tester,
    ) async {
      final vm = await _finishedSolo(
        clock,
        config: const GameConfig(
          mode: GameMode.solo,
          categoryId: 22,
          categoryName: 'Geography',
          difficulty: Difficulty.hard,
          questionCount: 5,
        ),
      );
      addTearDown(vm.dispose);
      await _pump(tester, vm);

      final score = _scoreText(tester);
      final mic = find.descendant(
        of: find.byType(AppBar),
        matching: find.byType(VoiceCommandButton),
      );
      await tester.tap(mic);
      await tester.pumpAndSettle();
      expect(find.text('Listening…'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Listening…'), findsNothing);
      expect(find.byType(ResultsView), findsOneWidget);
      expect(vm.isFinished, isTrue);
      expect(_scoreText(tester), score);

      await tester.tap(find.widgetWithText(FilledButton, 'Play again'));
      await tester.pumpAndSettle();

      expect(vm.hasGame, isFalse);
      expect(find.text('Solo game'), findsOneWidget);
      final hard = find.widgetWithText(ChoiceChip, 'Hard');
      expect(tester.widget<ChoiceChip>(hard).selected, isTrue);
      expect(
        tester
            .widget<CategoryChip>(
              find.widgetWithText(CategoryChip, 'Geography'),
            )
            .selected,
        isTrue,
      );
    });

    testWidgets('setup opened by Play again has a back button to home', (
      tester,
    ) async {
      final vm = await _finishedSolo(clock);
      addTearDown(vm.dispose);
      await _pump(tester, vm);

      await tester.tap(find.widgetWithText(FilledButton, 'Play again'));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Home screen'), findsOneWidget);
    });

    testWidgets('system back on setup after Play again goes home', (
      tester,
    ) async {
      final vm = await _finishedSolo(clock);
      addTearDown(vm.dispose);
      await _pump(tester, vm);

      await tester.tap(find.widgetWithText(FilledButton, 'Play again'));
      await tester.pumpAndSettle();

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Home screen'), findsOneWidget);
    });

    testWidgets('Play again after pass-and-play keeps the player names', (
      tester,
    ) async {
      final vm = await _finishedTie(clock);
      addTearDown(vm.dispose);
      await _pump(tester, vm);

      await tester.tap(find.widgetWithText(FilledButton, 'Play again'));
      await tester.pumpAndSettle();

      expect(vm.hasGame, isFalse);
      final fields = tester
          .widgetList<TextField>(find.byType(TextField))
          .map((f) => f.controller!.text);
      expect(fields, containsAll(['Ann', 'Bob']));
    });

    testWidgets('results stay on screen while leaving after Home', (
      tester,
    ) async {
      final vm = await _finishedSolo(clock);
      addTearDown(vm.dispose);
      await _pump(tester, vm);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Home'));
      await tester.pump(); // first frame of the transition

      expect(vm.hasGame, isFalse);
      expect(find.text('No results yet'), findsNothing);
    });
  });

  group('save error', () {
    const message = "Couldn't save this match to your history.";

    testWidgets('a failure before opening is shown once', (tester) async {
      final stats = game.FakeStatsRepository(error: Exception('disk full'));
      final vm = await _finishedSolo(clock, stats: stats);
      addTearDown(vm.dispose);
      await vm.pendingSave;
      expect(vm.errorMessage, message);

      await _pump(tester, vm);

      expect(find.text(message), findsOneWidget);
      expect(vm.errorMessage, isNull);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(message), findsOneWidget);
    });

    testWidgets('a failure while the screen is open is shown once', (
      tester,
    ) async {
      final gate = Completer<void>();
      final stats = game.FakeStatsRepository(error: Exception('disk full'))
        ..gate = gate;
      final vm = await _finishedSolo(clock, stats: stats);
      addTearDown(vm.dispose);
      await _pump(tester, vm);
      expect(find.text(message), findsNothing);

      gate.complete();
      await tester.pump();
      await tester.pump();

      expect(find.text(message), findsOneWidget);
      expect(vm.errorMessage, isNull);
    });

    testWidgets('no SnackBar when saving works', (tester) async {
      final vm = await _finishedSolo(clock);
      addTearDown(vm.dispose);
      await vm.pendingSave;
      await _pump(tester, vm);

      expect(find.byType(SnackBar), findsNothing);
    });
  });

  group('send challenge', () {
    const challengeConfig = GameConfig(
      mode: GameMode.challenge,
      categoryName: 'Science',
      difficulty: Difficulty.easy,
      questionCount: 5,
      friendNickname: 'WiseOwl',
    );
    final sendButton = find.widgetWithText(FilledButton, 'Send challenge');

    testWidgets('sends the played questions and score to the friend', (
      tester,
    ) async {
      final vm = await _finishedSolo(clock, config: challengeConfig);
      addTearDown(vm.dispose);
      final challenges = _FakeChallengeRepository();
      await _pump(tester, vm, challenges: challenges);

      expect(find.text('Challenge a friend'), findsOneWidget);
      expect(find.text('WiseOwl'), findsOneWidget);

      await tester.tap(sendButton);
      await tester.pumpAndSettle();

      final sent = challenges.sends.single;
      expect(sent.to, 'WiseOwl');
      expect(sent.score, 295);
      expect(sent.questions.map((q) => q.id), [
        for (final q in game.makeQuestions(5)) q.id,
      ]);
      expect(find.text('Challenge sent'), findsOneWidget);
      expect(
        find.text(
          'WiseOwl will play the same 5 questions to beat your 295 '
          'points.',
        ),
        findsOneWidget,
      );
      expect(sendButton, findsNothing);
    });

    testWidgets('shows the error and retries with a corrected nickname', (
      tester,
    ) async {
      final vm = await _finishedSolo(clock, config: challengeConfig);
      addTearDown(vm.dispose);
      final challenges = _FakeChallengeRepository()
        ..error = Exception('No player is called "WiseOwl".');
      await _pump(tester, vm, challenges: challenges);

      await tester.tap(sendButton);
      await tester.pumpAndSettle();
      expect(find.text('No player is called "WiseOwl".'), findsOneWidget);

      challenges.error = null;
      await tester.enterText(find.byType(TextField), 'WiseOwl2');
      await tester.pump();
      expect(find.text('No player is called "WiseOwl".'), findsNothing);
      await tester.tap(sendButton);
      await tester.pumpAndSettle();

      expect(challenges.sends.map((s) => s.to), ['WiseOwl', 'WiseOwl2']);
      expect(find.text('Challenge sent'), findsOneWidget);
    });

    testWidgets('not shown when answering a received challenge', (
      tester,
    ) async {
      const received = GameConfig(
        mode: GameMode.challenge,
        categoryName: 'Science',
        difficulty: Difficulty.easy,
        questionCount: 5,
        challengeId: 'c7',
      );
      final vm = await _finishedSolo(clock, config: received);
      addTearDown(vm.dispose);
      final challenges = _FakeChallengeRepository();
      await _pump(tester, vm, challenges: challenges);

      expect(find.text('Final score'), findsOneWidget);
      expect(find.text('Challenge a friend'), findsNothing);
      expect(challenges.sends, isEmpty);
    });

    testWidgets('a solo game shows no card and needs no repository', (
      tester,
    ) async {
      final vm = await _finishedSolo(clock);
      addTearDown(vm.dispose);
      await _pump(tester, vm);

      expect(find.text('Final score'), findsOneWidget);
      expect(find.text('Challenge a friend'), findsNothing);
    });
  });
}
