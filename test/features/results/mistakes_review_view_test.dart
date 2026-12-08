import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/core/router/app_routes.dart';
import 'package:quiz_arena/core/theme/app_theme.dart';
import 'package:quiz_arena/data/models/answer_record.dart';
import 'package:quiz_arena/data/models/game_mode.dart';
import 'package:quiz_arena/data/models/question.dart';
import 'package:quiz_arena/features/game/view_models/game_view_model.dart';
import 'package:quiz_arena/features/results/views/mistakes_review_view.dart';

import '../../helpers/test_app.dart';
import '../game/game_test_helpers.dart';

final _questions = makeQuestions(5);

AnswerRecord _correct(Question q) => AnswerRecord(
  question: q,
  chosenAnswer: q.correctAnswer,
  isCorrect: true,
  timeTaken: const Duration(seconds: 4),
  pointsEarned: 150,
);

AnswerRecord _wrong(Question q) => AnswerRecord(
  question: q,
  chosenAnswer: q.incorrectAnswers.first,
  isCorrect: false,
  timeTaken: const Duration(seconds: 6),
  pointsEarned: 0,
);

AnswerRecord _timedOut(Question q) => AnswerRecord(
  question: q,
  chosenAnswer: null,
  isCorrect: false,
  timeTaken: const Duration(seconds: 20),
  pointsEarned: 0,
);

AnswerRecord _skipped(Question q) => AnswerRecord(
  question: q,
  chosenAnswer: null,
  isCorrect: false,
  timeTaken: const Duration(seconds: 2),
  pointsEarned: 0,
  skipped: true,
);

/// Q1 right, Q2 wrong, Q3 skipped, Q4 timed out, Q5 right: two mistakes.
final _mixed = [
  _correct(_questions[0]),
  _wrong(_questions[1]),
  _skipped(_questions[2]),
  _timedOut(_questions[3]),
  _correct(_questions[4]),
];

/// Pumps the Mistakes Review page for [answers]. When [finishedGame] is
/// true, the vm holds a game started with [soloConfig], as after a match.
Future<GameViewModel> _pumpReview(
  WidgetTester tester,
  List<AnswerRecord>? answers, {
  bool finishedGame = true,
}) async {
  setWindowSize(tester, const Size(400, 800));
  final vm = GameViewModel(
    quizRepository: FakeQuizRepository(),
    statsRepository: FakeStatsRepository(),
    clock: () => tester.binding.clock.now(),
    random: Random(1),
  );
  if (finishedGame) {
    expect(await vm.startWithQuestions(soloConfig(), _questions), isTrue);
  }
  final router = GoRouter(
    initialLocation: AppRoutes.mistakesReview,
    routes: [
      GoRoute(
        path: AppRoutes.results,
        builder: (_, _) => const Scaffold(body: Text('Results screen')),
        routes: [
          GoRoute(
            path: 'mistakes',
            builder: (_, _) => MistakesReviewView(answers: answers),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.game,
        builder: (_, _) => const Scaffold(body: Text('Game screen')),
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

Future<void> _cleanUp(WidgetTester tester, GameViewModel vm) async {
  await tester.pumpWidget(const SizedBox());
  vm.dispose();
}

void main() {
  group('isMistake', () {
    test(
      'wrong and timed-out answers are mistakes; right and skipped are not',
      () {
        expect(MistakesReviewView.isMistake(_correct(_questions[0])), isFalse);
        expect(MistakesReviewView.isMistake(_wrong(_questions[0])), isTrue);
        expect(MistakesReviewView.isMistake(_timedOut(_questions[0])), isTrue);
        expect(MistakesReviewView.isMistake(_skipped(_questions[0])), isFalse);
      },
    );
  });

  group('Mistakes Review page', () {
    testWidgets('lists only the missed questions with the right answers', (
      tester,
    ) async {
      final vm = await _pumpReview(tester, _mixed);

      expect(
        find.text('You missed 2 of 5 questions. Here are the right answers.'),
        findsOneWidget,
      );
      expect(find.text(_questions[1].text), findsOneWidget);
      expect(find.text(_questions[3].text), findsOneWidget);
      expect(find.text(_questions[0].text), findsNothing);
      expect(find.text(_questions[2].text), findsNothing);
      expect(find.text(_questions[4].text), findsNothing);

      expect(find.text('Wrong'), findsOneWidget);
      expect(find.text('Timed out'), findsOneWidget);
      // Shown as "Correct answer: …" rich text.
      for (final q in [_questions[1], _questions[3]]) {
        expect(
          find.textContaining(q.correctAnswer, findRichText: true),
          findsOneWidget,
        );
      }
      expect(find.text('Retry these (2)'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _cleanUp(tester, vm);
    });

    testWidgets('shows "No mistakes!" when every answer was right or skipped', (
      tester,
    ) async {
      final vm = await _pumpReview(tester, [
        _correct(_questions[0]),
        _skipped(_questions[1]),
      ]);

      expect(find.text('No mistakes!'), findsOneWidget);
      expect(find.textContaining('Retry these'), findsNothing);

      await tester.tap(find.text('Back to results'));
      await tester.pumpAndSettle();
      expect(find.text('Results screen'), findsOneWidget);
      await _cleanUp(tester, vm);
    });

    testWidgets('opened without answers shows no mistakes and no crash', (
      tester,
    ) async {
      final vm = await _pumpReview(tester, null);

      expect(find.text('No mistakes!'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _cleanUp(tester, vm);
    });

    testWidgets('hides Retry when the finished game is no longer known', (
      tester,
    ) async {
      final vm = await _pumpReview(tester, _mixed, finishedGame: false);

      expect(find.text(_questions[1].text), findsOneWidget);
      expect(find.textContaining('Retry these'), findsNothing);
      await _cleanUp(tester, vm);
    });
  });

  group('Retry these', () {
    testWidgets('starts a solo game with only the missed questions', (
      tester,
    ) async {
      final vm = await _pumpReview(tester, _mixed);

      await tester.tap(find.text('Retry these (2)'));
      await tester.pump();
      await tester.pump();

      expect(find.text('Game screen'), findsOneWidget);
      expect(vm.isPlaying, isTrue);
      expect(vm.config!.mode, GameMode.solo);
      expect(vm.config!.categoryName, soloConfig().categoryName);
      expect(vm.config!.difficulty, soloConfig().difficulty);
      expect(vm.totalQuestions, 2);

      // Play through and collect every question the new game asks.
      final asked = <String>{};
      while (vm.isPlaying) {
        asked.add(vm.currentQuestion!.id);
        vm.selectAnswer(vm.currentQuestion!.correctAnswer);
        vm.nextQuestion();
      }
      expect(asked, {_questions[1].id, _questions[3].id});
      await _cleanUp(tester, vm);
    });
  });
}
