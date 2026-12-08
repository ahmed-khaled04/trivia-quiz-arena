import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/core/router/app_router.dart';
import 'package:quiz_arena/core/router/app_routes.dart';
import 'package:quiz_arena/core/theme/app_theme.dart';
import 'package:quiz_arena/data/models/leaderboard_entry.dart';
import 'package:quiz_arena/data/repositories/leaderboard_repository.dart';
import 'package:quiz_arena/features/leaderboard/views/leaderboard_view.dart';
import 'package:quiz_arena/features/leaderboard/widgets/leaderboard_tile.dart';
import 'package:quiz_arena/features/leaderboard/widgets/podium.dart';

import '../../helpers/test_app.dart';

List<LeaderboardEntry> _board(List<int> scores, {int? currentAt}) => [
  for (var i = 0; i < scores.length; i++)
    LeaderboardEntry(
      rank: i + 1,
      playerId: 'p$i',
      nickname: 'Player $i',
      score: scores[i],
      isCurrentPlayer: i == currentAt,
    ),
];

/// Answers instantly; throws while [fail] is set and counts the loads.
class _FakeLeaderboardRepository implements LeaderboardRepository {
  bool fail = false;
  int loads = 0;
  List<LeaderboardEntry> global = _board([5000, 4000, 3000], currentAt: 2);

  @override
  Future<List<LeaderboardEntry>> getGlobalLeaderboard() async {
    loads++;
    if (fail) throw Exception('offline');
    return global;
  }

  @override
  Future<List<LeaderboardEntry>> getWeeklyLeaderboard() async {
    if (fail) throw Exception('offline');
    return _board([700, 600], currentAt: 0);
  }
}

/// The Leaderboard tab inside the real app shell, so the test also covers
/// the switch from bottom bar (phone) to navigation rail (wide).
Widget _app(LeaderboardRepository repository) {
  final router = createAppRouter(initialLocation: AppRoutes.leaderboard);
  addTearDown(router.dispose);
  return Provider<LeaderboardRepository>.value(
    value: repository,
    child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
  );
}

int _selectedTab(WidgetTester tester) =>
    DefaultTabController.of(tester.element(find.byType(TabBar))).index;

void main() {
  testWidgets('shows the global ranking and the player rank', (tester) async {
    setWindowSize(tester, const Size(390, 844));
    await tester.pumpWidget(_app(_FakeLeaderboardRepository()));
    await tester.pumpAndSettle();

    expect(find.byType(LeaderboardView), findsOneWidget);
    expect(find.text('5000'), findsOneWidget);
    expect(find.text('Your rank: #3'), findsOneWidget);
  });

  testWidgets('top 3 on the podium, the rest as tiles', (tester) async {
    final repository = _FakeLeaderboardRepository()
      ..global = _board([5000, 4000, 3000, 2000, 1000], currentAt: 3);
    setWindowSize(tester, const Size(390, 844));
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.byType(Podium), findsOneWidget);
    expect(find.byType(LeaderboardTile), findsNWidgets(2));
    // The current player (4th) is a highlighted tile, not on the podium.
    final myTile = find.ancestor(
      of: find.text('Player 3'),
      matching: find.byType(LeaderboardTile),
    );
    expect(myTile, findsOneWidget);
    expect(
      find.descendant(of: myTile, matching: find.text('You')),
      findsOneWidget,
    );
  });

  testWidgets('the Weekly tab shows the weekly ranking', (tester) async {
    setWindowSize(tester, const Size(390, 844));
    await tester.pumpWidget(_app(_FakeLeaderboardRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Weekly'));
    await tester.pumpAndSettle();

    expect(find.text('700'), findsOneWidget);
    expect(find.text('5000'), findsNothing);
    expect(find.text('Your rank: #1'), findsOneWidget);
  });

  testWidgets('rotating keeps the Weekly tab without reloading', (
    tester,
  ) async {
    final repository = _FakeLeaderboardRepository();
    setWindowSize(tester, const Size(390, 844));
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Weekly'));
    await tester.pumpAndSettle();

    // Landscape: the shell swaps the bottom bar for a navigation rail.
    setWindowSize(tester, const Size(844, 390));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(_selectedTab(tester), 1);
    expect(find.text('700'), findsOneWidget);
    expect(repository.loads, 1);
  });

  group('wide layout', () {
    final tenPlayers = _board([
      for (var i = 10; i > 0; i--) i * 100,
    ], currentAt: 3);

    testWidgets('tablet shows the podium left of the list', (tester) async {
      final repository = _FakeLeaderboardRepository()..global = tenPlayers;
      setWindowSize(tester, const Size(1024, 768));
      await tester.pumpWidget(_app(repository));
      await tester.pumpAndSettle();

      expect(find.byType(VerticalDivider), findsWidgets);
      final podium = tester.getRect(find.byType(Podium));
      final firstTile = tester.getRect(find.byType(LeaderboardTile).first);
      expect(podium.right, lessThanOrEqualTo(firstTile.left));
      // Side by side: the first tile starts near the top, not below the
      // podium.
      expect(firstTile.top, lessThan(podium.bottom));
    });

    testWidgets('says so when only the top 3 are ranked', (tester) async {
      setWindowSize(tester, const Size(1024, 768));
      await tester.pumpWidget(_app(_FakeLeaderboardRepository()));
      await tester.pumpAndSettle();

      expect(find.byType(LeaderboardTile), findsNothing);
      expect(
        find.text('Only the top 3 are on the board so far.'),
        findsOneWidget,
      );
    });

    testWidgets('fits a short landscape phone without overflow', (
      tester,
    ) async {
      final repository = _FakeLeaderboardRepository()..global = tenPlayers;
      setWindowSize(tester, const Size(780, 360));
      await tester.pumpWidget(_app(repository));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(Podium), findsOneWidget);
      expect(find.byType(LeaderboardTile), findsWidgets);
    });
  });

  testWidgets('shows an error with a retry button that reloads', (
    tester,
  ) async {
    final repository = _FakeLeaderboardRepository()..fail = true;
    setWindowSize(tester, const Size(390, 844));
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text('Try again'), findsOneWidget);

    repository.fail = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Try again'), findsNothing);
    expect(find.text('5000'), findsOneWidget);
  });
}
