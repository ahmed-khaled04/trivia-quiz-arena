import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/core/router/app_router.dart';
import 'package:quiz_arena/core/router/app_routes.dart';
import 'package:quiz_arena/core/theme/app_theme.dart';
import 'package:quiz_arena/data/mock/mock_challenge_repository.dart';
import 'package:quiz_arena/data/models/category_accuracy.dart';
import 'package:quiz_arena/data/models/match_result.dart';
import 'package:quiz_arena/data/models/player.dart';
import 'package:quiz_arena/data/repositories/auth_repository.dart';
import 'package:quiz_arena/data/repositories/challenge_repository.dart';
import 'package:quiz_arena/data/repositories/player_stats_repository.dart';
import 'package:quiz_arena/features/leaderboard/views/profile_view.dart';
import 'package:quiz_arena/features/leaderboard/widgets/accuracy_chart.dart';
import 'package:quiz_arena/features/leaderboard/widgets/challenge_tile.dart';
import 'package:quiz_arena/features/leaderboard/widgets/match_history_tile.dart';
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
  Future<void> saveMatch(MatchResult result) async {}
}

/// Just the Profile tab in the app shell, with [stats] as the stats source.
Future<void> _openWithStats(
  WidgetTester tester,
  PlayerStatsRepository stats,
) async {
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
      ],
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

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

    expect(find.byType(ProfileView), findsOneWidget);
    expect(find.text('QuizNinja'), findsOneWidget);
    expect(find.text('42'), findsOneWidget);
    expect(find.text('18450'), findsOneWidget);
    expect(find.text('72%'), findsOneWidget);
    expect(find.text('12 days'), findsOneWidget);
    expect(find.text('Guest'), findsNothing);
  });

  testWidgets('shows a Guest badge for guest sessions', (tester) async {
    setWindowSize(tester, const Size(390, 844));
    await _openProfile(tester, FakeAuthRepository.guest);

    // Once as the nickname, once as the badge.
    expect(find.text('Guest'), findsNWidgets(2));
    expect(find.text('0 days'), findsOneWidget);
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

    // The player's own stats still show; only the chart failed.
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
}
