import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/router/app_router.dart';
import 'package:quiz_arena/core/router/app_routes.dart';
import 'package:quiz_arena/data/models/player.dart';
import 'package:quiz_arena/features/leaderboard/views/profile_view.dart';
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
}
