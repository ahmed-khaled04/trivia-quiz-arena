import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/router/app_router.dart';
import 'package:quiz_arena/core/router/app_routes.dart';
import 'package:quiz_arena/data/models/player.dart';
import 'package:quiz_arena/features/auth/views/change_password_view.dart';
import 'package:quiz_arena/features/auth/views/edit_profile_view.dart';
import 'package:quiz_arena/features/auth/views/login_view.dart';
import 'package:quiz_arena/features/auth/views/upgrade_account_view.dart';
import 'package:quiz_arena/features/settings/views/settings_view.dart';
import 'package:quiz_arena/features/settings/widgets/account_section.dart';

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

/// Scrolls the filled button labelled [label] into view and taps it; the
/// account pages scroll on small phones.
Future<void> _tapButton(WidgetTester tester, String label) async {
  final button = find.widgetWithText(FilledButton, label);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
}

/// Taps the Sign out row, then the matching button in the confirmation
/// dialog ("Sign out" or "Cancel").
Future<void> _signOutAndAnswer(WidgetTester tester, String answer) async {
  await tester.tap(find.text('Sign out'));
  await tester.pumpAndSettle();
  expect(find.text('Sign out?'), findsOneWidget);
  await tester.tap(
    find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(TextButton, answer),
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
    expect(find.text('Create an account to save your progress'), findsNothing);

    await _signOutAndAnswer(tester, 'Sign out');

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
    expect(
      find.text('Create an account to save your progress'),
      findsOneWidget,
    );
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Sign out'), findsNothing);
    expect(find.text('Edit profile'), findsNothing);
    expect(find.text('Change password'), findsNothing);
  });

  testWidgets('a failed sign-out shows the error and stays on Settings', (
    tester,
  ) async {
    final repository = FakeAuthRepository(initialPlayer: _player)
      ..error = Exception('No connection.');
    await _pumpSettings(tester, repository);

    await _signOutAndAnswer(tester, 'Sign out');

    expect(find.text('No connection.'), findsOneWidget);
    expect(find.byType(SettingsView), findsOneWidget);
    expect(find.text('tester'), findsOneWidget);
  });

  testWidgets('cancelling the confirmation keeps the player signed in', (
    tester,
  ) async {
    final repository = FakeAuthRepository(initialPlayer: _player);
    await _pumpSettings(tester, repository);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Sign out?'), findsOneWidget);
    expect(find.text('You can sign back in at any time.'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Sign out?'), findsNothing);
    expect(repository.calls, isEmpty);
    expect(find.byType(SettingsView), findsOneWidget);
    expect(find.text('tester'), findsOneWidget);
  });

  testWidgets('tapping outside the confirmation does not sign out', (
    tester,
  ) async {
    final repository = FakeAuthRepository(initialPlayer: _player);
    await _pumpSettings(tester, repository);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(find.text('Sign out?'), findsNothing);
    expect(repository.calls, isEmpty);
    expect(find.text('tester'), findsOneWidget);
  });

  testWidgets('guests tap Sign in to open login without signing out', (
    tester,
  ) async {
    final repository = FakeAuthRepository(
      initialPlayer: FakeAuthRepository.guest,
    );
    await _pumpSettings(tester, repository);

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Sign out?'), findsNothing);
    expect(repository.calls, isEmpty);
    expect(find.byType(LoginView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Edit profile opens the page with the current nickname', (
    tester,
  ) async {
    await _pumpSettings(tester, FakeAuthRepository(initialPlayer: _player));

    await tester.tap(find.text('Edit profile'));
    await tester.pumpAndSettle();

    expect(find.byType(EditProfileView), findsOneWidget);
    final field = tester.widget<TextField>(
      find.descendant(
        of: find.byType(EditProfileView),
        matching: find.byType(TextField),
      ),
    );
    expect(field.controller!.text, 'tester');

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(SettingsView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('saving a new nickname updates the account card', (tester) async {
    final repository = FakeAuthRepository(initialPlayer: _player);
    await _pumpSettings(tester, repository);

    await tester.tap(find.text('Edit profile'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '  quiz_master ');
    await _tapButton(tester, 'Save');
    await tester.pumpAndSettle();

    expect(repository.calls, ['updateProfile']);
    expect(find.text('Profile saved'), findsOneWidget);
    expect(find.byType(SettingsView), findsOneWidget);
    expect(find.text('quiz_master'), findsOneWidget);
    expect(find.text('tester'), findsNothing);
  });

  testWidgets('picking an avatar and saving shows it on the account card', (
    tester,
  ) async {
    final repository = FakeAuthRepository(initialPlayer: _player);
    await _pumpSettings(tester, repository);

    // No avatar yet: the card shows the nickname initial.
    expect(
      find.descendant(
        of: find.byType(AccountSection),
        matching: find.text('T'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Edit profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Rocket'));
    await tester.pumpAndSettle();

    expect(
      tester.getSemantics(find.bySemanticsLabel('Rocket').last),
      isSemantics(
        label: 'Rocket',
        isButton: true,
        isSelected: true,
        hasTapAction: true,
      ),
    );
    // The preview at the top shows the picked avatar.
    expect(find.bySemanticsLabel('Rocket avatar'), findsOneWidget);

    await _tapButton(tester, 'Save');
    await tester.pumpAndSettle();

    expect(repository.currentPlayer?.avatarId, 'rocket');
    expect(find.byType(SettingsView), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AccountSection),
        matching: find.byIcon(Icons.rocket_launch_rounded),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('an invalid nickname shows the rule and is not saved', (
    tester,
  ) async {
    final repository = FakeAuthRepository(initialPlayer: _player);
    await _pumpSettings(tester, repository);

    await tester.tap(find.text('Edit profile'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), 'ab');
    await _tapButton(tester, 'Save');
    await tester.pumpAndSettle();
    expect(find.text('Nickname must be 3-15 characters'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '');
    await _tapButton(tester, 'Save');
    await tester.pumpAndSettle();
    expect(find.text('Please choose a nickname'), findsOneWidget);

    expect(repository.calls, isEmpty);
    expect(find.byType(EditProfileView), findsOneWidget);
  });

  testWidgets('a failed save shows the error and stays on the page', (
    tester,
  ) async {
    final repository = FakeAuthRepository(initialPlayer: _player);
    await _pumpSettings(tester, repository);
    await tester.tap(find.text('Edit profile'));
    await tester.pumpAndSettle();

    repository.error = Exception('Nickname is already taken.');
    await tester.enterText(find.byType(TextFormField), 'quiz_master');
    await _tapButton(tester, 'Save');
    await tester.pumpAndSettle();

    expect(find.text('Nickname is already taken.'), findsOneWidget);
    expect(find.byType(EditProfileView), findsOneWidget);
  });

  Future<void> fillPasswords(
    WidgetTester tester, {
    required String current,
    required String newPassword,
    required String confirm,
  }) async {
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), current);
    await tester.enterText(fields.at(1), newPassword);
    await tester.enterText(fields.at(2), confirm);
    await _tapButton(tester, 'Change password');
    await tester.pumpAndSettle();
  }

  testWidgets('Change password saves a valid new password', (tester) async {
    final repository = FakeAuthRepository(initialPlayer: _player);
    await _pumpSettings(tester, repository);

    await tester.tap(find.text('Change password'));
    await tester.pumpAndSettle();
    expect(find.byType(ChangePasswordView), findsOneWidget);

    await fillPasswords(
      tester,
      current: 'secret1',
      newPassword: 'secret2',
      confirm: 'secret2',
    );

    expect(repository.calls, ['changePassword']);
    expect(find.text('Password changed'), findsOneWidget);
    expect(find.byType(SettingsView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Change password shows validation errors and does not save', (
    tester,
  ) async {
    final repository = FakeAuthRepository(initialPlayer: _player);
    await _pumpSettings(tester, repository);
    await tester.tap(find.text('Change password'));
    await tester.pumpAndSettle();

    await fillPasswords(tester, current: '', newPassword: '123', confirm: '1');
    expect(find.text('Please enter your password'), findsOneWidget);
    expect(find.text('Password must be at least 6 characters'), findsOneWidget);
    expect(find.text('Passwords do not match'), findsOneWidget);

    await fillPasswords(
      tester,
      current: 'secret1',
      newPassword: 'secret1',
      confirm: 'secret1',
    );
    expect(
      find.text('New password must be different from the current one'),
      findsOneWidget,
    );

    expect(repository.calls, isEmpty);
    expect(find.byType(ChangePasswordView), findsOneWidget);
  });

  testWidgets('a wrong current password shows the error', (tester) async {
    final repository = FakeAuthRepository(initialPlayer: _player);
    await _pumpSettings(tester, repository);
    await tester.tap(find.text('Change password'));
    await tester.pumpAndSettle();

    repository.error = Exception('Current password is incorrect.');
    await fillPasswords(
      tester,
      current: 'secret9',
      newPassword: 'secret2',
      confirm: 'secret2',
    );

    expect(find.text('Current password is incorrect.'), findsOneWidget);
    expect(find.byType(ChangePasswordView), findsOneWidget);
  });

  testWidgets('a guest creates an account and keeps playing as it', (
    tester,
  ) async {
    final repository = FakeAuthRepository(
      initialPlayer: FakeAuthRepository.guest,
    );
    await _pumpSettings(tester, repository);

    // The guest banner at the top of Settings opens the upgrade page.
    expect(
      find.text('Create an account to save your progress'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pumpAndSettle();
    expect(find.byType(UpgradeAccountView), findsOneWidget);
    expect(find.text('Create your account'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'quiz_kid');
    await tester.enterText(fields.at(1), 'kid@example.com');
    await tester.enterText(fields.at(2), 'secret1');
    await tester.enterText(fields.at(3), 'secret1');
    await _tapButton(tester, 'Create account');
    await tester.pumpAndSettle();

    expect(repository.calls, ['upgradeGuest']);
    expect(
      find.text('Account created. Your progress is saved.'),
      findsOneWidget,
    );
    expect(find.byType(SettingsView), findsOneWidget);
    expect(find.text('quiz_kid'), findsOneWidget);
    expect(find.text('kid@example.com'), findsOneWidget);
    expect(find.text('Guest'), findsNothing);
    expect(find.text('Sign out'), findsOneWidget);
    // A real account no longer gets the guest banner.
    expect(find.text('Create an account to save your progress'), findsNothing);
    expect(find.text('Create account'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the upgrade form validates before creating the account', (
    tester,
  ) async {
    final repository = FakeAuthRepository(
      initialPlayer: FakeAuthRepository.guest,
    );
    await _pumpSettings(tester, repository);
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'ab');
    await tester.enterText(fields.at(1), 'not-an-email');
    await tester.enterText(fields.at(2), '123');
    await tester.enterText(fields.at(3), '456');
    await _tapButton(tester, 'Create account');
    await tester.pumpAndSettle();

    expect(find.text('Nickname must be 3-15 characters'), findsOneWidget);
    expect(find.text('Please enter a valid email'), findsOneWidget);
    expect(find.text('Password must be at least 6 characters'), findsOneWidget);
    expect(find.text('Passwords do not match'), findsOneWidget);
    expect(repository.calls, isEmpty);
  });

  testWidgets('the guest banner fits a small phone with large text', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.4;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    setWindowSize(tester, const Size(320, 640));
    final router = createAppRouter(initialLocation: AppRoutes.settings);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      buildTestApp(
        await testSettingsRepository(),
        router: router,
        authRepository: FakeAuthRepository(
          initialPlayer: FakeAuthRepository.guest,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Create an account to save your progress'),
      findsOneWidget,
    );
    expect(find.widgetWithText(FilledButton, 'Create account'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('hides the section when no one is signed in', (tester) async {
    await _pumpSettings(tester, FakeAuthRepository());

    expect(find.text('Account'), findsNothing);
    expect(find.text('Sign out'), findsNothing);
    expect(find.text('Appearance'), findsOneWidget);
  });
}
