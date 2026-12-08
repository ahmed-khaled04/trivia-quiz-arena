import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/core/router/app_routes.dart';
import 'package:quiz_arena/core/theme/app_theme.dart';
import 'package:quiz_arena/data/models/category.dart';
import 'package:quiz_arena/data/models/category_accuracy.dart';
import 'package:quiz_arena/data/models/daily_challenge.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/data/models/game_mode.dart';
import 'package:quiz_arena/data/models/match_result.dart';
import 'package:quiz_arena/data/models/question.dart';
import 'package:quiz_arena/data/repositories/pack_repository.dart';
import 'package:quiz_arena/data/repositories/player_stats_repository.dart';
import 'package:quiz_arena/data/repositories/quiz_repository.dart';
import 'package:quiz_arena/data/repositories/settings_repository.dart';
import 'package:quiz_arena/features/game/view_models/game_view_model.dart';
import 'package:quiz_arena/features/game_setup/views/game_setup_view.dart';

import 'setup_fakes.dart';

/// Categories answer at once; questions wait for [fetch] to be completed.
class _SlowQuizRepository implements QuizRepository {
  final fetch = Completer<List<Question>>();
  int questionCalls = 0;

  @override
  Future<List<Category>> getCategories() async => testCategories;

  @override
  Future<List<Question>> getQuestions({
    int? categoryId,
    Difficulty? difficulty,
    int amount = 10,
  }) {
    questionCalls++;
    return fetch.future;
  }

  @override
  Future<DailyChallenge> getDailyChallenge() => throw UnimplementedError();
}

class _NoopStatsRepository implements PlayerStatsRepository {
  @override
  Future<List<MatchResult>> getMatchHistory() async => const [];

  @override
  Future<MatchResult?> getMatch(String id) async => null;

  @override
  Future<List<CategoryAccuracy>> getCategoryAccuracy() async => const [];

  @override
  Future<void> saveMatch(MatchResult result) async {}
}

final _questions = [
  for (var i = 0; i < 10; i++)
    Question(
      id: 'q$i',
      category: 'Geography',
      difficulty: Difficulty.medium,
      text: 'Question $i?',
      correctAnswer: 'A$i',
      incorrectAnswers: ['B$i', 'C$i', 'D$i'],
    ),
];

void main() {
  testWidgets('leaving Setup during the fetch does not start a hidden game', (
    tester,
  ) async {
    final quiz = _SlowQuizRepository();
    final game = GameViewModel(
      quizRepository: quiz,
      statsRepository: _NoopStatsRepository(),
    );
    addTearDown(game.dispose);
    final router = GoRouter(
      initialLocation: AppRoutes.home,
      routes: [
        GoRoute(
          path: AppRoutes.home,
          builder: (_, _) => const Scaffold(body: Text('HOME')),
        ),
        GoRoute(
          path: AppRoutes.setup,
          builder: (_, _) => const GameSetupView(mode: GameMode.solo),
        ),
        GoRoute(
          path: AppRoutes.game,
          builder: (_, _) => const Scaffold(body: Text('GAME SCREEN')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<QuizRepository>.value(value: quiz),
          Provider<PackRepository>.value(value: FakePackRepository()),
          Provider<SettingsRepository>.value(value: FakeSettingsRepository()),
          ChangeNotifierProvider<GameViewModel>.value(value: game),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    router.push(AppRoutes.setupFor(GameMode.solo));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Start game'));
    await tester.pump();
    expect(quiz.questionCalls, 1);
    expect(game.isLoading, isTrue);

    // Back out while the questions are still loading.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
    expect(game.isLoading, isFalse);

    quiz.fetch.complete(_questions);
    await tester.pumpAndSettle();

    expect(game.hasGame, isFalse);
    expect(game.phase, isNull);
    expect(find.text('GAME SCREEN'), findsNothing);

    // No ticker: time passing triggers no repaints of a hidden game.
    var notifications = 0;
    game.addListener(() => notifications++);
    await tester.pump(const Duration(seconds: 2));
    expect(notifications, 0);
    expect(tester.takeException(), isNull);
  });
}
