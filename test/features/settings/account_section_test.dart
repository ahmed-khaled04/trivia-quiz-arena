import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/router/app_router.dart';
import 'package:quiz_arena/core/router/app_routes.dart';
import 'package:quiz_arena/data/models/player.dart';
import 'package:quiz_arena/features/auth/views/login_view.dart';
import 'package:quiz_arena/features/settings/views/settings_view.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/test_app.dart';

const _player = Player(
  id: 'p1',
  nickname: 'tester',
  email: 'tester@example.com',
);

Future<void> _pumpSettings(
  WidgetTester tester,
  FakeAuthRepository repository,
) async {
  setWindowSize(tester, const Size(400, 800));
  final router = createAppRouter(initialLocation: AppRoutes.settings);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    buildTestApp(
      await testSettingsRepository(),
      router: router,
      authRepository: repository,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the signed-in player and signs out to login', (
    tester,
  ) async {
    final repository = FakeAuthRepository(initialPlayer: _player);
    await _pumpSettings(tester, repository);

    expect(find.text('Account'), findsOneWidget);
    expect(find.text('tester'), findsOneWidget);
    expect(find.text('tester@example.com'), findsOneWidget);
    expect(find.text('Guest'), findsNothing);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    expect(repository.calls, ['signOut']);
    expect(find.byType(LoginView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows a guest badge for guests', (tester) async {
    await _pumpSettings(
      tester,
      FakeAuthRepository(initialPlayer: FakeAuthRepository.guest),
    );

    expect(find.text('Guest'), findsNWidgets(2));
    expect(find.text('Playing as a guest'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
  });

  testWidgets('a failed sign-out shows the error and stays on Settings', (
    tester,
  ) async {
    final repository = FakeAuthRepository(initialPlayer: _player)
      ..error = Exception('No connection.');
    await _pumpSettings(tester, repository);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    expect(find.text('No connection.'), findsOneWidget);
    expect(find.byType(SettingsView), findsOneWidget);
    expect(find.text('tester'), findsOneWidget);
  });

  testWidgets('hides the section when no one is signed in', (tester) async {
    await _pumpSettings(tester, FakeAuthRepository());

    expect(find.text('Account'), findsNothing);
    expect(find.text('Sign out'), findsNothing);
    expect(find.text('Appearance'), findsOneWidget);
  });
}
