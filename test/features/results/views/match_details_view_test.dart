import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/router/app_router.dart';
import 'package:quiz_arena/core/router/app_routes.dart';
import 'package:quiz_arena/data/models/player.dart';
import 'package:quiz_arena/features/leaderboard/views/profile_view.dart';
import 'package:quiz_arena/features/results/views/match_details_view.dart';
import 'package:quiz_arena/features/results/views/mistakes_review_view.dart';
import 'package:quiz_arena/features/results/widgets/answer_review_sliver.dart';
import 'package:quiz_arena/features/results/widgets/answer_review_tile.dart';
import 'package:quiz_arena/features/results/widgets/results_summary_card.dart';

import '../../../helpers/fake_auth_repository.dart';
import '../../../helpers/test_app.dart';

/// The full app opened on Match Details for [matchId] (from the mock
/// history: m1 is a hard solo Science: Computers game with 4 of 5 right,
/// m2 a 3-player pass & play History game).
Future<void> _open(WidgetTester tester, String matchId) async {
  final settings = await testSettingsRepository();
  final router = createAppRouter(
    initialLocation: AppRoutes.matchDetailsFor(matchId),
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    buildTestApp(
      settings,
      router: router,
      authRepository: FakeAuthRepository(
        initialPlayer: const Player(id: 'p1', nickname: 'QuizNinja'),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('matchDetailsFor builds the path with the id', () {
    expect(AppRoutes.matchDetailsFor('m1'), '/match/m1');
    expect(AppRoutes.matchDetailsFor('a b'), '/match/a%20b');
  });

  testWidgets('shows the summary and answers of a past match', (tester) async {
    setWindowSize(tester, const Size(390, 844));
    await _open(tester, 'm1');

    expect(find.byType(MatchDetailsView), findsOneWidget);
    expect(find.textContaining('Played '), findsOneWidget);
    expect(find.byType(ResultsSummaryCard), findsOneWidget);
    expect(find.text('Final score'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('results-score'))).data,
      '560',
    );
    expect(find.text('Science: Computers'), findsOneWidget);
    expect(find.text('Hard'), findsOneWidget);
    expect(find.text('Solo'), findsOneWidget);
    expect(find.text('4/5'), findsOneWidget);
    // Not a pass & play game: no players list.
    expect(find.text('Players'), findsNothing);

    await tester.scrollUntilVisible(find.text('Answer review'), 300);
    expect(find.text('Review mistakes (1)'), findsOneWidget);
    // Built lazily: scroll on to the last of the 5 answers.
    await tester.scrollUntilVisible(find.text('Question 5'), 300);
    expect(find.byType(AnswerReviewTile), findsWidgets);
  });

  testWidgets('pass & play lists every player by score', (tester) async {
    setWindowSize(tester, const Size(390, 844));
    await _open(tester, 'm2');

    await tester.scrollUntilVisible(find.text('Players'), 300);
    expect(find.text('430 pts'), findsOneWidget);
    expect(find.text('Sara'), findsOneWidget);
    expect(find.text('Omar'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Sara')).dy,
      lessThan(tester.getTopLeft(find.text('Omar')).dy),
    );
  });

  testWidgets('Review mistakes opens them and comes back here', (tester) async {
    setWindowSize(tester, const Size(390, 844));
    await _open(tester, 'm1');

    await tester.scrollUntilVisible(find.text('Review mistakes (1)'), 300);
    await tester.tap(find.text('Review mistakes (1)'));
    await tester.pumpAndSettle();
    expect(find.byType(MistakesReviewView), findsOneWidget);
    // No game is running, so there is nothing to retry.
    expect(find.byIcon(Icons.replay_rounded), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(MistakesReviewView), findsNothing);
    expect(find.text('Review mistakes (1)'), findsOneWidget);
  });

  testWidgets('an unknown match says so; Go back opens Profile', (
    tester,
  ) async {
    setWindowSize(tester, const Size(390, 844));
    await _open(tester, 'nope');

    expect(find.text('Match not found'), findsOneWidget);
    expect(find.byType(ResultsSummaryCard), findsNothing);

    // Opened directly (e.g. a web refresh): nothing to pop.
    await tester.tap(find.text('Go back'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileView), findsOneWidget);
  });

  testWidgets('on a tablet the answers sit right of the summary', (
    tester,
  ) async {
    setWindowSize(tester, const Size(1024, 768));
    await _open(tester, 'm1');

    expect(
      find.descendant(
        of: find.byType(MatchDetailsView),
        matching: find.byType(VerticalDivider),
      ),
      findsOneWidget,
    );
    expect(
      tester.getCenter(find.byType(ResultsSummaryCard)).dx,
      lessThan(tester.getCenter(find.byType(AnswerReviewHeader)).dx),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('fits a short landscape phone without overflow', (tester) async {
    setWindowSize(tester, const Size(780, 360));
    await _open(tester, 'm2');

    expect(tester.takeException(), isNull);
    expect(find.byType(ResultsSummaryCard), findsOneWidget);
  });
}
