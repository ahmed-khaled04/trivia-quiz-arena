import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/router/app_router.dart';
import 'package:quiz_arena/core/router/app_routes.dart';
import 'package:quiz_arena/data/models/player.dart';
import 'package:quiz_arena/features/auth/views/upgrade_account_view.dart';
import 'package:quiz_arena/features/settings/views/settings_view.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/test_app.dart';

Future<FakeAuthRepository> _pumpUpgrade(
  WidgetTester tester, {
  Player? player = FakeAuthRepository.guest,
}) async {
  setWindowSize(tester, const Size(400, 1000));
  final repository = FakeAuthRepository(initialPlayer: player);
  final router = createAppRouter(initialLocation: AppRoutes.upgradeAccount);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    buildTestApp(
      await testSettingsRepository(),
      router: router,
      authRepository: repository,
    ),
  );
  await tester.pumpAndSettle();
  return repository;
}

Finder get _fields => find.byType(TextFormField);
Finder get _createButton => find.widgetWithText(FilledButton, 'Create account');

Future<void> _fillAndSubmit(
  WidgetTester tester, {
  String nickname = '',
  String email = '',
  String password = '',
  String confirm = '',
}) async {
  await tester.enterText(_fields.at(0), nickname);
  await tester.enterText(_fields.at(1), email);
  await tester.enterText(_fields.at(2), password);
  await tester.enterText(_fields.at(3), confirm);
  await tester.ensureVisible(_createButton);
  await tester.pumpAndSettle();
  await tester.tap(_createButton);
}

void main() {
  testWidgets('shows the create-account form to guests', (tester) async {
    await _pumpUpgrade(tester);

    expect(find.byType(UpgradeAccountView), findsOneWidget);
    expect(find.text('Create your account'), findsOneWidget);
    expect(
      find.text('Keep your score, streaks and progress from this guest game.'),
      findsOneWidget,
    );
    expect(_fields, findsNWidgets(4));
    expect(_createButton, findsOneWidget);
  });

  group('validation', () {
    testWidgets('empty fields', (tester) async {
      final repository = await _pumpUpgrade(tester);

      await _fillAndSubmit(tester);
      await tester.pumpAndSettle();

      expect(find.text('Please choose a nickname'), findsOneWidget);
      expect(find.text('Please enter your email'), findsOneWidget);
      expect(find.text('Please enter your password'), findsOneWidget);
      expect(find.text('Please confirm your password'), findsOneWidget);
      expect(repository.calls, isEmpty);
    });

    testWidgets('badly formatted values', (tester) async {
      final repository = await _pumpUpgrade(tester);

      await _fillAndSubmit(
        tester,
        nickname: 'quiz kid!',
        email: 'kid@nowhere',
        password: '12345',
        confirm: '54321',
      );
      await tester.pumpAndSettle();

      expect(find.text('Use only letters, digits and _'), findsOneWidget);
      expect(find.text('Please enter a valid email'), findsOneWidget);
      expect(
        find.text('Password must be at least 6 characters'),
        findsOneWidget,
      );
      expect(find.text('Passwords do not match'), findsOneWidget);
      expect(repository.calls, isEmpty);
    });

    testWidgets('a nickname that is too short', (tester) async {
      final repository = await _pumpUpgrade(tester);

      await _fillAndSubmit(
        tester,
        nickname: 'ab',
        email: 'kid@example.com',
        password: 'secret1',
        confirm: 'secret1',
      );
      await tester.pumpAndSettle();

      expect(find.text('Nickname must be 3-15 characters'), findsOneWidget);
      expect(repository.calls, isEmpty);
    });
  });

  group('creating the account', () {
    testWidgets('shows a spinner, keeps the guest id and goes to Settings', (
      tester,
    ) async {
      final repository = await _pumpUpgrade(tester);

      repository.hold();
      await _fillAndSubmit(
        tester,
        nickname: 'quiz_kid',
        email: 'kid@example.com',
        password: 'secret1',
        confirm: 'secret1',
      );
      await tester.pump();

      expect(find.bySemanticsLabel('Loading'), findsOneWidget);

      repository.release();
      await tester.pumpAndSettle();

      expect(repository.calls, ['upgradeGuest']);
      final player = repository.currentPlayer!;
      expect(player.id, FakeAuthRepository.guest.id);
      expect(player.isGuest, isFalse);
      expect(player.nickname, 'quiz_kid');
      expect(player.email, 'kid@example.com');
      expect(
        find.text('Account created. Your progress is saved.'),
        findsOneWidget,
      );
      expect(find.byType(SettingsView), findsOneWidget);
    });

    testWidgets('a rejected email shows the error and keeps the input', (
      tester,
    ) async {
      final repository = await _pumpUpgrade(tester);
      repository.error = Exception('This email is already used.');

      await _fillAndSubmit(
        tester,
        nickname: 'quiz_kid',
        email: 'used@example.com',
        password: 'secret1',
        confirm: 'secret1',
      );
      await tester.pumpAndSettle();

      expect(find.text('This email is already used.'), findsOneWidget);
      expect(find.byType(UpgradeAccountView), findsOneWidget);
      expect(find.text('used@example.com'), findsOneWidget);
      expect(repository.currentPlayer?.isGuest, isTrue);
    });
  });

  group('not a guest', () {
    testWidgets('a signed-in player is told they already have an account', (
      tester,
    ) async {
      await _pumpUpgrade(tester, player: FakeAuthRepository.player);

      expect(find.text('You already have an account.'), findsOneWidget);
      expect(_fields, findsNothing);
    });

    testWidgets('a signed-out visitor is asked to continue as guest', (
      tester,
    ) async {
      await _pumpUpgrade(tester, player: null);

      expect(
        find.text('Continue as a guest first, then create your account here.'),
        findsOneWidget,
      );
      expect(_fields, findsNothing);
    });
  });
}
