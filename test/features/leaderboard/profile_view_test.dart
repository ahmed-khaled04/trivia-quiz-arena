import 'dart:async';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/core/router/app_router.dart';
import 'package:quiz_arena/core/router/app_routes.dart';
import 'package:quiz_arena/core/theme/app_theme.dart';
import 'package:quiz_arena/data/mock/mock_challenge_repository.dart';
import 'package:quiz_arena/data/mock/mock_data.dart';
import 'package:quiz_arena/data/mock/mock_quiz_repository.dart';
import 'package:quiz_arena/data/models/category_accuracy.dart';
import 'package:quiz_arena/data/models/match_result.dart';
import 'package:quiz_arena/data/models/player.dart';
import 'package:quiz_arena/data/repositories/auth_repository.dart';
import 'package:quiz_arena/data/repositories/challenge_repository.dart';
import 'package:quiz_arena/data/repositories/player_stats_repository.dart';
import 'package:quiz_arena/features/game/view_models/game_view_model.dart';
import 'package:quiz_arena/features/game/views/game_view.dart';
import 'package:quiz_arena/features/leaderboard/views/challenge_details_view.dart';
import 'package:quiz_arena/features/leaderboard/view_models/profile_stats.dart';
import 'package:quiz_arena/features/leaderboard/views/profile_view.dart';
import 'package:quiz_arena/features/leaderboard/widgets/accuracy_chart.dart';
import 'package:quiz_arena/features/leaderboard/widgets/challenge_tile.dart';
import 'package:quiz_arena/features/leaderboard/widgets/match_history_tile.dart';
import 'package:quiz_arena/features/leaderboard/widgets/profile_stats_row.dart';
import 'package:quiz_arena/features/results/views/match_details_view.dart';
import 'package:quiz_arena/features/results/widgets/results_summary_card.dart';
import 'package:quiz_arena/features/settings/views/settings_view.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/test_app.dart';

const _player = Player(
  id: 'p1',
  nickname: 'QuizNinja',
  totalScore: 18450,
  gamesPlayed: 42,
  correctAnswers: 286,
  totalAnswers: 400,
  bestStreakDays: 12,
);

/// Answers instantly; throws while [fail] is set and counts the loads.
class _FakeStatsRepository implements PlayerStatsRepository {
  bool fail = false;
  int loads = 0;

  @override
  Future<List<CategoryAccuracy>> getCategoryAccuracy() async {
    loads++;
    if (fail) throw Exception('offline');
    return const [
      CategoryAccuracy(categoryName: 'History', correct: 30, total: 50),
    ];
  }

  @override
  Future<List<MatchResult>> getMatchHistory() async {
    if (fail) throw Exception('offline');
    return const [];
  }

  @override
  Future<MatchResult?> getMatch(String id) => throw UnimplementedError();

  @override
  Future<void> saveMatch(MatchResult result) async {}
}

/// A game whose saves the test controls: [finish] stands for a finished
/// game whose match is being saved.
class _FakeGame extends GameViewModel {
  _FakeGame(PlayerStatsRepository stats)
    : super(quizRepository: MockQuizRepository(), statsRepository: stats);

  Future<void>? _save;

  @override
  Future<void>? get pendingSave => _save;

  void finish(Future<void> save) {
    _save = save;
    notifyListeners();
  }
}

/// Just the Profile tab in the app shell, with [stats] as the stats source
/// and, when given, [game] as the running game.
Future<void> _openWithStats(
  WidgetTester tester,
  PlayerStatsRepository stats, {
  GameViewModel? game,
}) async {
  final router = createAppRouter(initialLocation: AppRoutes.profile);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<AuthRepository>.value(
          value: FakeAuthRepository(initialPlayer: _player),
        ),
        Provider<PlayerStatsRepository>.value(value: stats),
        Provider<ChallengeRepository>(create: (_) => MockChallengeRepository()),
        if (game != null) ChangeNotifierProvider.value(value: game),
      ],
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

/// The divider between Profile's two columns (the navigation rail of the
/// app shell has its own).
final _profileDivider = find.descendant(
  of: find.byType(ProfileView),
  matching: find.byType(VerticalDivider),
);

/// The full app opened on the Profile tab with [player] signed in.
Future<void> _openProfile(WidgetTester tester, Player player) async {
  final settings = await testSettingsRepository();
  final router = createAppRouter(initialLocation: AppRoutes.profile);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    buildTestApp(
      settings,
      router: router,
      authRepository: FakeAuthRepository(initialPlayer: player),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the nickname and lifetime stats', (tester) async {
    setWindowSize(tester, const Size(390, 844));
    await _openProfile(tester, _player);

    // Worked out from the match history, not the player's stored stats.
    final stats = ProfileStats.fromHistory(MockData.matchHistory);
    expect(stats.gamesPlayed, isNot(_player.gamesPlayed));
    Finder inStats(String text) => find.descendant(
      of: find.byType(ProfileStatsRow),
      matching: find.text(text),
    );

    expect(find.byType(ProfileView), findsOneWidget);
    expect(find.text('QuizNinja'), findsOneWidget);
    expect(inStats('${stats.gamesPlayed}'), findsOneWidget);
    expect(inStats('${stats.totalScore}'), findsOneWidget);
    expect(inStats('${stats.accuracyPercent}%'), findsOneWidget);
    final days = stats.bestStreakDays;
    expect(inStats('$days ${days == 1 ? 'day' : 'days'}'), findsOneWidget);
    expect(find.text('Guest'), findsNothing);
  });

  testWidgets('shows a Guest badge for guest sessions', (tester) async {
    setWindowSize(tester, const Size(390, 844));
    await _openProfile(tester, FakeAuthRepository.guest);

    // Once as the nickname, once as the badge.
    expect(find.text('Guest'), findsNWidgets(2));
  });

  testWidgets('the Settings icon opens Settings', (tester) async {
    setWindowSize(tester, const Size(390, 844));
    await _openProfile(tester, _player);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();

    expect(find.byType(SettingsView), findsOneWidget);
  });

  testWidgets('fits a short landscape phone without overflow', (tester) async {
    setWindowSize(tester, const Size(780, 360));
    await _openProfile(tester, _player);

    expect(tester.takeException(), isNull);
    expect(find.text('QuizNinja'), findsOneWidget);
  });

  testWidgets('shows accuracy per category from the stats repository', (
    tester,
  ) async {
    setWindowSize(tester, const Size(390, 844));
    await _openProfile(tester, _player);

    await tester.scrollUntilVisible(find.byType(BarChart), 200);
    expect(find.byType(AccuracyChart), findsOneWidget);
    // From the mock repository: 52 / 64 correct in Science & Nature.
    await tester.scrollUntilVisible(find.text('Science & Nature'), 200);
    expect(find.text('81%'), findsOneWidget);
  });

  testWidgets('a failed stats load can be retried', (tester) async {
    setWindowSize(tester, const Size(390, 844));
    final stats = _FakeStatsRepository()..fail = true;
    await _openWithStats(tester, stats);

    // The nickname still shows; only the stats and chart failed.
    expect(find.text('QuizNinja'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Try again'), 200);
    expect(find.byType(BarChart), findsNothing);

    stats.fail = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(stats.loads, 2);
    expect(find.text('Try again'), findsNothing);
    expect(find.byType(BarChart), findsOneWidget);
  });

  testWidgets('reloads once a finished game has been saved', (tester) async {
    setWindowSize(tester, const Size(390, 844));
    final stats = _FakeStatsRepository();
    final game = _FakeGame(stats);
    addTearDown(game.dispose);
    await _openWithStats(tester, stats, game: game);
    expect(stats.loads, 1);

    final save = Completer<void>();
    game.finish(save.future);
    await tester.pumpAndSettle();
    // Not before the match is in the database.
    expect(stats.loads, 1);

    save.complete();
    // Past the mock challenges' network delay.
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(stats.loads, 2);

    // Nothing new saved: no more reloads.
    game.notifyListeners();
    await tester.pumpAndSettle();
    expect(stats.loads, 2);
  });

  testWidgets('a game saved before Profile opened is not loaded twice', (
    tester,
  ) async {
    setWindowSize(tester, const Size(390, 844));
    final stats = _FakeStatsRepository();
    final game = _FakeGame(stats)..finish(Future<void>.value());
    addTearDown(game.dispose);

    await _openWithStats(tester, stats, game: game);

    expect(stats.loads, 1);
  });

  testWidgets('lists received and sent challenges', (tester) async {
    setWindowSize(tester, const Size(390, 844));
    await _openProfile(tester, _player);

    // From the mock repository: PixelPirate's pending challenge is the
    // newest received one.
    await tester.scrollUntilVisible(find.text('From PixelPirate'), 300);
    expect(find.text('Your turn'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('To TriviaQueen'), 300);
    expect(find.text('Waiting'), findsOneWidget);
    expect(find.byType(ChallengeTile), findsWidgets);
  });

  testWidgets('tapping a challenge opens its details, full screen', (
    tester,
  ) async {
    setWindowSize(tester, const Size(390, 844));
    await _openProfile(tester, _player);

    await tester.scrollUntilVisible(find.text('From PixelPirate'), 300);
    await tester.tap(find.text('From PixelPirate'));
    await tester.pumpAndSettle();

    expect(find.byType(ChallengeDetailsView), findsOneWidget);
    expect(find.text('Your turn'), findsOneWidget);
    // Above the shell: no bottom navigation bar.
    expect(find.byType(NavigationBar), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(ProfileView), findsOneWidget);
  });

  testWidgets("Play starts a game with the challenge's questions", (
    tester,
  ) async {
    setWindowSize(tester, const Size(390, 844));
    await _openProfile(tester, _player);

    // From the mock repository: PixelPirate's pending challenge, 10 medium
    // Video Games questions.
    await tester.scrollUntilVisible(find.text('From PixelPirate'), 300);
    await tester.tap(find.text('From PixelPirate'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Play challenge'));
    // Past the mock network delay; the game's timer never lets it settle.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(GameView), findsOneWidget);
    final game = tester.element(find.byType(GameView)).read<GameViewModel>();
    expect(game.config?.mode.name, 'challenge');
    expect(game.config?.categoryName, 'Entertainment: Video Games');
    expect(game.totalQuestions, 10);
    game.quit(); // stops the countdown timer
    await tester.pumpAndSettle();
  });

  testWidgets('lists past matches under Match history', (tester) async {
    setWindowSize(tester, const Size(390, 844));
    await _openProfile(tester, _player);

    await tester.scrollUntilVisible(find.text('Match history'), 300);
    // From the mock repository: the newest match is a hard Science:
    // Computers solo game.
    await tester.scrollUntilVisible(find.byType(MatchHistoryTile).first, 300);
    expect(
      find.descendant(
        of: find.byType(MatchHistoryTile).first,
        matching: find.text('Science: Computers'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('tapping a past match opens its details, full screen', (
    tester,
  ) async {
    setWindowSize(tester, const Size(390, 844));
    await _openProfile(tester, _player);

    // From the mock repository: the newest match is a hard Science:
    // Computers solo game worth 560 points.
    await tester.scrollUntilVisible(find.text('Match history'), 300);
    await tester.scrollUntilVisible(find.byType(MatchHistoryTile).first, 300);
    await tester.tap(find.byType(MatchHistoryTile).first);
    await tester.pumpAndSettle();

    expect(find.byType(MatchDetailsView), findsOneWidget);
    expect(find.byType(ResultsSummaryCard), findsOneWidget);
    expect(find.text('Science: Computers'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('results-score'))).data,
      '560',
    );
    // Above the shell: no bottom navigation bar.
    expect(find.byType(NavigationBar), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(ProfileView), findsOneWidget);
  });

  group('wide layout', () {
    testWidgets('on a tablet, stats and chart sit left of challenges and '
        'history', (tester) async {
      setWindowSize(tester, const Size(1024, 768));
      await _openProfile(tester, _player);

      final statsX = tester.getCenter(find.text('Games played')).dx;
      final chartX = tester.getCenter(find.text('Accuracy by category')).dx;
      final challengesX = tester.getCenter(find.text('Challenges')).dx;
      expect(chartX, lessThan(challengesX));
      expect(statsX, lessThan(challengesX));
      expect(_profileDivider, findsOneWidget);

      // Match history is in the right column, under Challenges.
      await tester.scrollUntilVisible(
        find.text('Match history'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(
        tester.getCenter(find.text('Match history')).dx,
        closeTo(challengesX, 1),
      );
    });

    testWidgets('a failed load shows one Try again, on the right', (
      tester,
    ) async {
      setWindowSize(tester, const Size(1024, 768));
      final stats = _FakeStatsRepository()..fail = true;
      await _openWithStats(tester, stats);

      expect(find.text('Try again'), findsOneWidget);
      expect(
        tester.getCenter(find.text('Try again')).dx,
        greaterThan(tester.getCenter(find.text('QuizNinja')).dx),
      );

      stats.fail = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(find.text('Challenges'), findsOneWidget);
      expect(find.byType(BarChart), findsOneWidget);
    });

    testWidgets('rotating keeps the loaded data without reloading', (
      tester,
    ) async {
      setWindowSize(tester, const Size(390, 844));
      final stats = _FakeStatsRepository();
      await _openWithStats(tester, stats);
      expect(stats.loads, 1);

      setWindowSize(tester, const Size(844, 390));
      await tester.pumpAndSettle();

      expect(_profileDivider, findsOneWidget);
      expect(find.text('Challenges'), findsOneWidget);
      expect(stats.loads, 1);
      expect(tester.takeException(), isNull);
    });
  });
}
