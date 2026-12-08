import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/core/game/achievements.dart';
import 'package:quiz_arena/core/router/app_router.dart';
import 'package:quiz_arena/core/router/app_routes.dart';
import 'package:quiz_arena/core/theme/app_theme.dart';
import 'package:quiz_arena/data/mock/mock_data.dart';
import 'package:quiz_arena/data/repositories/auth_repository.dart';
import 'package:quiz_arena/data/repositories/player_stats_repository.dart';
import 'package:quiz_arena/data/repositories/quiz_repository.dart';
import 'package:quiz_arena/features/leaderboard/views/achievements_view.dart';
import 'package:quiz_arena/features/leaderboard/views/profile_view.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/test_app.dart';
import 'achievements_fakes.dart';

/// The app's mock repositories with the sample player signed in.
Future<void> _pumpApp(
  WidgetTester tester,
  Size size, {
  String location = AppRoutes.achievements,
}) async {
  setWindowSize(tester, size);
  final router = createAppRouter(initialLocation: location);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    buildTestApp(
      await testSettingsRepository(),
      router: router,
      authRepository: FakeAuthRepository(initialPlayer: MockData.currentPlayer),
    ),
  );
  await tester.pumpAndSettle();
}

/// The badges the sample data should unlock, worked out with the rules.
AchievementStats get _mockStats => AchievementStats.fromHistory(
  MockData.matchHistory,
  gamesPlayed: MockData.currentPlayer.gamesPlayed,
  categoryNames: MockData.categories.map((c) => c.name),
);

Finder _card(String title) => find.bySemanticsLabel(RegExp('^$title, '));

void main() {
  testWidgets('shows the summary and every badge from the sample data', (
    tester,
  ) async {
    await _pumpApp(tester, const Size(400, 900));
    final stats = _mockStats;
    final unlocked = unlockedAchievements(stats).length;

    expect(find.byType(AchievementsView), findsOneWidget);
    expect(find.text('Achievements'), findsOneWidget);
    expect(find.text('$unlocked of 5 unlocked'), findsOneWidget);

    for (final achievement in Achievements.all) {
      final card = _card(achievement.title);
      await tester.scrollUntilVisible(card, 120);
      final label = achievement.isUnlocked(stats)
          ? '${achievement.title}, unlocked. ${achievement.goal}'
          : '${achievement.title}, locked, ${achievement.current(stats)} of '
                '${achievement.target(stats)}. ${achievement.goal}';
      expect(find.bySemanticsLabel(label), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('locked badges show a lock, their goal and progress', (
    tester,
  ) async {
    await _pumpApp(tester, const Size(400, 900));
    final stats = _mockStats;
    // The sample player has played 42 games but not every category.
    final explorer = Achievements.explorer;
    expect(explorer.isUnlocked(stats), isFalse);

    await tester.scrollUntilVisible(find.text(explorer.goal), 120);
    expect(find.text(explorer.goal), findsOneWidget);
    expect(
      find.text('${explorer.current(stats)} / ${explorer.target(stats)}'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.lock_outline_rounded), findsWidgets);
  });

  testWidgets('unlocked badges show a check and "Unlocked"', (tester) async {
    await _pumpApp(tester, const Size(400, 900));
    final unlocked = unlockedAchievements(_mockStats);
    expect(unlocked, isNotEmpty);

    expect(find.byIcon(Icons.check_circle_rounded), findsWidgets);
    expect(find.text('Unlocked'), findsWidgets);
  });

  testWidgets('tablet shows three badges per row, phone one', (tester) async {
    await _pumpApp(tester, const Size(1000, 1200));
    final first = tester.getRect(_card(Achievements.firstWin.title));
    final second = tester.getRect(_card(Achievements.onFire.title));
    final third = tester.getRect(_card(Achievements.perfectGame.title));
    final fourth = tester.getRect(_card(Achievements.dedicated.title));
    expect(second.top, first.top);
    expect(third.top, first.top);
    expect(fourth.top, greaterThan(first.top));
    expect(third.right, lessThanOrEqualTo(1000 - (1000 - 900) / 2 + 1));

    tester.view.physicalSize = const Size(400, 900);
    await tester.pumpAndSettle();
    final phoneFirst = tester.getRect(_card(Achievements.firstWin.title));
    final phoneSecond = tester.getRect(_card(Achievements.onFire.title));
    expect(phoneSecond.top, greaterThan(phoneFirst.bottom - 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.4;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pumpApp(tester, const Size(320, 640));

    await tester.scrollUntilVisible(_card(Achievements.explorer.title), 150);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a failed load shows the error and Retry reloads', (
    tester,
  ) async {
    setWindowSize(tester, const Size(400, 800));
    final stats = FakeStatsRepository([testMatch('ccccc')])
      ..error = Exception('offline');
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AuthRepository>.value(
            value: FakeAuthRepository(initialPlayer: FakeAuthRepository.player),
          ),
          Provider<PlayerStatsRepository>.value(value: stats),
          Provider<QuizRepository>.value(value: FakeQuizRepository()),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const AchievementsView(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text("Couldn't load your achievements. Please try again."),
      findsOneWidget,
    );

    stats.error = null;
    await tester.tap(find.widgetWithText(FilledButton, 'Retry'));
    await tester.pumpAndSettle();

    expect(find.text('3 of 5 unlocked'), findsOneWidget);
    expect(stats.historyCalls, 2);
  });

  testWidgets('the trophy on Profile opens Achievements and back returns', (
    tester,
  ) async {
    await _pumpApp(tester, const Size(400, 900), location: AppRoutes.profile);
    expect(find.byType(ProfileView), findsOneWidget);

    await tester.tap(find.byTooltip('Achievements'));
    await tester.pumpAndSettle();
    expect(find.byType(AchievementsView), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(AchievementsView), findsNothing);
    expect(find.byType(ProfileView), findsOneWidget);
  });
}
