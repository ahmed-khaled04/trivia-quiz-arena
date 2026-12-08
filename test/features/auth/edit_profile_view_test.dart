import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/router/app_router.dart';
import 'package:quiz_arena/core/router/app_routes.dart';
import 'package:quiz_arena/data/models/player.dart';
import 'package:quiz_arena/features/auth/views/edit_profile_view.dart';
import 'package:quiz_arena/features/settings/views/settings_view.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/test_app.dart';

const _player = Player(
  id: 'p1',
  nickname: 'tester',
  email: 'tester@example.com',
  avatarId: 'star',
);

Future<FakeAuthRepository> _pumpEditProfile(WidgetTester tester) async {
  setWindowSize(tester, const Size(400, 900));
  final repository = FakeAuthRepository(initialPlayer: _player);
  final router = createAppRouter(initialLocation: AppRoutes.editProfile);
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

Finder get _nicknameField => find.byType(TextFormField);
Finder get _saveButton => find.widgetWithText(FilledButton, 'Save');

Future<void> _tapSave(WidgetTester tester) async {
  await tester.ensureVisible(_saveButton);
  await tester.pumpAndSettle();
  await tester.tap(_saveButton);
}

String _fieldText(WidgetTester tester) => tester
    .widget<TextField>(
      find.descendant(of: _nicknameField, matching: find.byType(TextField)),
    )
    .controller!
    .text;

void main() {
  testWidgets('starts with the current nickname and avatar', (tester) async {
    await _pumpEditProfile(tester);

    expect(find.byType(EditProfileView), findsOneWidget);
    expect(_fieldText(tester), 'tester');
    expect(find.bySemanticsLabel('Star avatar'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Star').last),
      isSemantics(label: 'Star', isSelected: true),
    );
    expect(find.text('6/15'), findsOneWidget);
  });

  group('validation', () {
    for (final (input, message) in [
      ('', 'Please choose a nickname'),
      ('   ', 'Please choose a nickname'),
      ('ab', 'Nickname must be 3-15 characters'),
      ('quiz master', 'Use only letters, digits and _'),
      ('quiz-master!', 'Use only letters, digits and _'),
    ]) {
      testWidgets('"$input" shows "$message" and is not saved', (tester) async {
        final repository = await _pumpEditProfile(tester);

        await tester.enterText(_nicknameField, input);
        await _tapSave(tester);
        await tester.pumpAndSettle();

        expect(find.text(message), findsOneWidget);
        expect(repository.calls, isEmpty);
        expect(find.byType(EditProfileView), findsOneWidget);
      });
    }

    testWidgets('the field stops at 15 characters', (tester) async {
      await _pumpEditProfile(tester);

      await tester.enterText(_nicknameField, 'a_very_long_nickname_1');
      await tester.pump();

      expect(_fieldText(tester).length, 15);
      expect(find.text('15/15'), findsOneWidget);
    });
  });

  group('saving', () {
    testWidgets('shows a spinner, saves the trimmed nickname and avatar', (
      tester,
    ) async {
      final repository = await _pumpEditProfile(tester);

      await tester.enterText(_nicknameField, '  quiz_master  ');
      await tester.tap(find.byTooltip('Rocket'));
      await tester.pumpAndSettle();

      repository.hold();
      await _tapSave(tester);
      await tester.pump();

      // While saving, the label is swapped for a spinner and the button
      // ignores taps.
      expect(find.bySemanticsLabel('Loading'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );

      repository.release();
      await tester.pumpAndSettle();

      expect(repository.calls, ['updateProfile']);
      expect(repository.currentPlayer?.nickname, 'quiz_master');
      expect(repository.currentPlayer?.avatarId, 'rocket');
      expect(find.text('Profile saved'), findsOneWidget);
      // Opened directly (nothing to pop), so it goes to Settings.
      expect(find.byType(SettingsView), findsOneWidget);
    });

    testWidgets('saving only the nickname keeps the avatar', (tester) async {
      final repository = await _pumpEditProfile(tester);

      await tester.enterText(_nicknameField, 'new_name');
      await _tapSave(tester);
      await tester.pumpAndSettle();

      expect(repository.currentPlayer?.nickname, 'new_name');
      expect(repository.currentPlayer?.avatarId, 'star');
    });

    testWidgets('the keyboard Done key saves too', (tester) async {
      final repository = await _pumpEditProfile(tester);

      await tester.enterText(_nicknameField, 'done_key');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(repository.calls, ['updateProfile']);
      expect(repository.currentPlayer?.nickname, 'done_key');
    });

    testWidgets('a failed save shows the error and keeps the input', (
      tester,
    ) async {
      final repository = await _pumpEditProfile(tester);
      repository.error = Exception('Nickname is already taken.');

      await tester.enterText(_nicknameField, 'taken_name');
      await _tapSave(tester);
      await tester.pumpAndSettle();

      expect(find.text('Nickname is already taken.'), findsOneWidget);
      expect(find.byType(EditProfileView), findsOneWidget);
      expect(_fieldText(tester), 'taken_name');
      expect(tester.widget<FilledButton>(_saveButton).onPressed, isNotNull);
    });
  });
}
