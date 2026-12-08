import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/router/app_router.dart';
import 'package:quiz_arena/core/router/app_routes.dart';
import 'package:quiz_arena/data/models/player.dart';
import 'package:quiz_arena/features/auth/views/change_password_view.dart';
import 'package:quiz_arena/features/settings/views/settings_view.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/test_app.dart';

const _player = Player(id: 'p1', nickname: 'tester', email: 'a@b.co');

Future<FakeAuthRepository> _pumpChangePassword(
  WidgetTester tester, {
  Player? player = _player,
}) async {
  setWindowSize(tester, const Size(400, 900));
  final repository = FakeAuthRepository(initialPlayer: player);
  final router = createAppRouter(initialLocation: AppRoutes.changePassword);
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
Finder get _submitButton =>
    find.widgetWithText(FilledButton, 'Change password');

Future<void> _fillAndSubmit(
  WidgetTester tester, {
  String current = '',
  String newPassword = '',
  String confirm = '',
}) async {
  await tester.enterText(_fields.at(0), current);
  await tester.enterText(_fields.at(1), newPassword);
  await tester.enterText(_fields.at(2), confirm);
  await tester.ensureVisible(_submitButton);
  await tester.pumpAndSettle();
  await tester.tap(_submitButton);
}

String _text(WidgetTester tester, int index) => tester
    .widget<TextField>(
      find.descendant(of: _fields.at(index), matching: find.byType(TextField)),
    )
    .controller!
    .text;

void main() {
  testWidgets('shows three hidden password fields', (tester) async {
    await _pumpChangePassword(tester);

    expect(find.byType(ChangePasswordView), findsOneWidget);
    expect(_fields, findsNWidgets(3));
    for (final hint in [
      'Current password',
      'New password',
      'Confirm new password',
    ]) {
      expect(find.text(hint), findsOneWidget);
    }
    final obscured = tester
        .widgetList<TextField>(find.byType(TextField))
        .map((field) => field.obscureText);
    expect(obscured, [true, true, true]);
  });

  testWidgets('the eye button shows and hides a password', (tester) async {
    await _pumpChangePassword(tester);

    await tester.tap(find.byTooltip('Show password').first);
    await tester.pump();
    expect(
      tester.widget<TextField>(find.byType(TextField).first).obscureText,
      isFalse,
    );

    await tester.tap(find.byTooltip('Hide password').first);
    await tester.pump();
    expect(
      tester.widget<TextField>(find.byType(TextField).first).obscureText,
      isTrue,
    );
  });

  group('validation', () {
    testWidgets('empty fields', (tester) async {
      final repository = await _pumpChangePassword(tester);

      await _fillAndSubmit(tester);
      await tester.pumpAndSettle();

      expect(find.text('Please enter your password'), findsNWidgets(2));
      expect(find.text('Please confirm your password'), findsOneWidget);
      expect(repository.calls, isEmpty);
    });

    testWidgets('a new password shorter than 6 characters', (tester) async {
      final repository = await _pumpChangePassword(tester);

      await _fillAndSubmit(
        tester,
        current: 'secret1',
        newPassword: '12345',
        confirm: '12345',
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Password must be at least 6 characters'),
        findsOneWidget,
      );
      expect(repository.calls, isEmpty);
    });

    testWidgets('a new password equal to the current one', (tester) async {
      final repository = await _pumpChangePassword(tester);

      await _fillAndSubmit(
        tester,
        current: 'secret1',
        newPassword: 'secret1',
        confirm: 'secret1',
      );
      await tester.pumpAndSettle();

      expect(
        find.text('New password must be different from the current one'),
        findsOneWidget,
      );
      expect(repository.calls, isEmpty);
    });

    testWidgets('a confirmation that does not match', (tester) async {
      final repository = await _pumpChangePassword(tester);

      await _fillAndSubmit(
        tester,
        current: 'secret1',
        newPassword: 'secret2',
        confirm: 'secret3',
      );
      await tester.pumpAndSettle();

      expect(find.text('Passwords do not match'), findsOneWidget);
      expect(repository.calls, isEmpty);
    });
  });

  group('saving', () {
    testWidgets('shows a spinner, then confirms and goes to Settings', (
      tester,
    ) async {
      final repository = await _pumpChangePassword(tester);

      repository.hold();
      await _fillAndSubmit(
        tester,
        current: 'secret1',
        newPassword: 'secret2',
        confirm: 'secret2',
      );
      await tester.pump();

      expect(find.bySemanticsLabel('Loading'), findsOneWidget);

      repository.release();
      await tester.pumpAndSettle();

      expect(repository.calls, ['changePassword']);
      expect(find.text('Password changed'), findsOneWidget);
      expect(find.byType(SettingsView), findsOneWidget);
    });

    testWidgets('the keyboard Done key on the last field submits', (
      tester,
    ) async {
      final repository = await _pumpChangePassword(tester);

      await tester.enterText(_fields.at(0), 'secret1');
      await tester.enterText(_fields.at(1), 'secret2');
      await tester.enterText(_fields.at(2), 'secret2');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(repository.calls, ['changePassword']);
    });

    testWidgets('a wrong current password shows the error and keeps input', (
      tester,
    ) async {
      final repository = await _pumpChangePassword(tester);
      repository.error = Exception('Current password is incorrect.');

      await _fillAndSubmit(
        tester,
        current: 'wrong12',
        newPassword: 'secret2',
        confirm: 'secret2',
      );
      await tester.pumpAndSettle();

      expect(find.text('Current password is incorrect.'), findsOneWidget);
      expect(find.byType(ChangePasswordView), findsOneWidget);
      expect(_text(tester, 0), 'wrong12');
      expect(_text(tester, 1), 'secret2');
    });
  });

  testWidgets('guests see an explanation instead of the form', (tester) async {
    await _pumpChangePassword(tester, player: FakeAuthRepository.guest);

    expect(find.text("Guests don't have a password."), findsOneWidget);
    expect(find.text('Create an account to set one.'), findsOneWidget);
    expect(_fields, findsNothing);
    expect(_submitButton, findsNothing);
  });
}
