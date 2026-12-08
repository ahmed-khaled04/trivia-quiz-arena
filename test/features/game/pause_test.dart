import 'dart:math';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/core/router/app_routes.dart';
import 'package:quiz_arena/core/theme/app_theme.dart';
import 'package:quiz_arena/features/game/view_models/game_view_model.dart';
import 'package:quiz_arena/features/game/views/game_view.dart';
import 'package:quiz_arena/features/game/widgets/pause_overlay.dart';

import '../../helpers/test_app.dart';
import 'game_test_helpers.dart';

/// Plays the first question of a solo game in fake time: waits [before],
/// optionally pauses for [pausedFor] and waits [after], then answers it
/// correctly. Returns the points earned.
int pointsAfter({
  required Duration before,
  Duration? pausedFor,
  Duration after = Duration.zero,
}) {
  late int points;
  fakeAsync((async) {
    final start = DateTime(2026, 12, 8, 10);
    final vm = GameViewModel(
      quizRepository: FakeQuizRepository(),
      statsRepository: FakeStatsRepository(),
      clock: () => start.add(async.elapsed),
      random: Random(1),
    );
    vm.startWithQuestions(soloConfig(), makeQuestions(5));
    async.flushMicrotasks();

    async.elapse(before);
    if (pausedFor != null) {
      vm.pause();
      async.elapse(pausedFor);
      vm.resume();
    }
    async.elapse(after);
    vm.selectAnswer(vm.currentQuestion!.correctAnswer);
    points = vm.lastOutcome!.points;

    vm.dispose();
    async.flushMicrotasks();
  });
  return points;
}

/// Pumps the game screen with a started solo game, plus a Home route for
/// quitting. The vm's clock follows the test's fake time.
Future<GameViewModel> _pumpGame(WidgetTester tester) async {
  setWindowSize(tester, const Size(360, 640));
  final vm = GameViewModel(
    quizRepository: FakeQuizRepository(),
    statsRepository: FakeStatsRepository(),
    clock: () => tester.binding.clock.now(),
    random: Random(1),
  );
  expect(await vm.startWithQuestions(soloConfig(), makeQuestions(5)), isTrue);
  final router = GoRouter(
    initialLocation: AppRoutes.game,
    routes: [
      GoRoute(path: AppRoutes.game, builder: (_, _) => const GameView()),
      GoRoute(
        path: AppRoutes.home,
        builder: (_, _) => const Scaffold(body: Text('Home screen')),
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

/// Lets the overlay / dialog animations finish without running the whole
/// countdown (pumpAndSettle would never settle while the timer ticks).
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump();
}

Future<void> _cleanUp(WidgetTester tester, GameViewModel vm) async {
  await tester.pumpWidget(const SizedBox());
  vm.dispose();
}

void main() {
  group('pause keeps the remaining time', () {
    test('time spent paused does not count as time taken', () {
      const before = Duration(seconds: 3);
      const after = Duration(seconds: 2);

      final withoutPause = pointsAfter(before: before + after);
      final withPause = pointsAfter(
        before: before,
        pausedFor: const Duration(minutes: 2),
        after: after,
      );

      expect(withPause, withoutPause);
      // A slower answer earns less, so the check above is meaningful.
      expect(
        pointsAfter(before: const Duration(seconds: 12)),
        lessThan(withoutPause),
      );
    });

    test('a long pause never times the question out', () {
      fakeAsync((async) {
        final start = DateTime(2026, 12, 8, 10);
        final vm = GameViewModel(
          quizRepository: FakeQuizRepository(),
          statsRepository: FakeStatsRepository(),
          clock: () => start.add(async.elapsed),
          random: Random(1),
        );
        vm.startWithQuestions(soloConfig(), makeQuestions(5));
        async.flushMicrotasks();

        async.elapse(const Duration(seconds: 18));
        vm.pause();
        async.elapse(const Duration(minutes: 10));

        expect(vm.isAnswered, isFalse);
        expect(vm.secondsLeft, 2);

        vm.resume();
        async.elapse(const Duration(seconds: 1));
        expect(vm.isAnswered, isFalse);
        expect(vm.secondsLeft, 1);

        async.elapse(const Duration(seconds: 2));
        expect(vm.isAnswered, isTrue);
        expect(vm.lastOutcome!.timedOut, isTrue);

        vm.dispose();
        async.flushMicrotasks();
      });
    });

    test('pause and resume are ignored when they do not apply', () {
      fakeAsync((async) {
        final start = DateTime(2026, 12, 8, 10);
        final vm = GameViewModel(
          quizRepository: FakeQuizRepository(),
          statsRepository: FakeStatsRepository(),
          clock: () => start.add(async.elapsed),
          random: Random(1),
        );

        // No game yet.
        vm.pause();
        expect(vm.isPaused, isFalse);

        vm.startWithQuestions(soloConfig(), makeQuestions(5));
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 4));

        // Resume without a pause keeps the running countdown.
        vm.resume();
        expect(vm.secondsLeft, 16);

        // A second pause keeps the first stored time.
        vm.pause();
        async.elapse(const Duration(seconds: 5));
        vm.pause();
        expect(vm.secondsLeft, 16);

        // Quitting clears the pause.
        vm.quit();
        expect(vm.isPaused, isFalse);
        expect(vm.hasGame, isFalse);

        vm.dispose();
        async.flushMicrotasks();
      });
    });
  });

  group('pause overlay', () {
    testWidgets('hides the question and shows the seconds left', (
      tester,
    ) async {
      final vm = await _pumpGame(tester);
      final question = vm.currentQuestion!.text;
      await tester.pump(const Duration(seconds: 3));

      await tester.tap(find.byTooltip('Pause'));
      await _settle(tester);

      expect(vm.isPaused, isTrue);
      expect(find.byType(PauseOverlay), findsOneWidget);
      expect(find.text('Game paused'), findsOneWidget);
      expect(find.text('17 seconds left on this question.'), findsOneWidget);
      expect(find.text(question), findsNothing);
      expect(find.text(vm.currentQuestion!.correctAnswer), findsNothing);

      // The countdown stays frozen while paused.
      await tester.pump(const Duration(seconds: 30));
      expect(vm.secondsLeft, 17);
      expect(vm.isAnswered, isFalse);
      expect(tester.takeException(), isNull);
      await _cleanUp(tester, vm);
    });

    testWidgets('Resume brings the question back with the same time', (
      tester,
    ) async {
      final vm = await _pumpGame(tester);
      final question = vm.currentQuestion!.text;
      await tester.pump(const Duration(seconds: 5));

      await tester.tap(find.byTooltip('Pause'));
      await _settle(tester);
      await tester.pump(const Duration(seconds: 20));

      await tester.tap(find.widgetWithText(FilledButton, 'Resume'));
      await _settle(tester);

      expect(vm.isPaused, isFalse);
      expect(find.byType(PauseOverlay), findsNothing);
      expect(find.text(question), findsOneWidget);
      expect(vm.secondsLeft, 15);
      expect(vm.questionNumber, 1);
      await _cleanUp(tester, vm);
    });

    testWidgets('Quit game asks first, then ends the game', (tester) async {
      final vm = await _pumpGame(tester);
      await tester.tap(find.byTooltip('Pause'));
      await _settle(tester);

      // "Keep playing" stays paused on the same question.
      await tester.tap(find.widgetWithText(OutlinedButton, 'Quit game'));
      await _settle(tester);
      expect(find.text('Quit game?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Keep playing'));
      await _settle(tester);
      expect(find.text('Quit game?'), findsNothing);
      expect(vm.isPaused, isTrue);
      expect(find.byType(PauseOverlay), findsOneWidget);

      // "Quit" ends the game and goes Home.
      await tester.tap(find.widgetWithText(OutlinedButton, 'Quit game'));
      await _settle(tester);
      await tester.tap(find.widgetWithText(TextButton, 'Quit'));
      await _settle(tester);

      expect(vm.hasGame, isFalse);
      expect(vm.isPaused, isFalse);
      expect(find.text('Home screen'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _cleanUp(tester, vm);
    });
  });
}
