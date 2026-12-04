import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/router/app_router.dart';
import 'package:quiz_arena/core/router/app_routes.dart';
import 'package:quiz_arena/data/repositories/auth_repository.dart';
import 'package:quiz_arena/features/auth/views/forgot_password_view.dart';
import 'package:quiz_arena/features/auth/views/login_view.dart';
import 'package:quiz_arena/features/auth/views/register_view.dart';
import 'package:quiz_arena/features/auth/widgets/brand_panel.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/test_app.dart';

Future<void> _openAt(
  WidgetTester tester,
  String location, {
  AuthRepository? authRepository,
}) async {
  final router = createAppRouter(initialLocation: location);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    buildTestApp(
      await testSettingsRepository(),
      router: router,
      authRepository: authRepository,
    ),
  );
  await tester.pumpAndSettle();
}

Finder _field(String hint) =>
    find.widgetWithText(TextFormField, hint, skipOffstage: false);

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
}

void main() {
  testWidgets('login shows validation errors on an empty submit', (
    tester,
  ) async {
    setWindowSize(tester, const Size(400, 800));
    await _openAt(tester, AppRoutes.login);

    await _tapVisible(tester, find.widgetWithText(FilledButton, 'Log in'));
    await tester.pumpAndSettle();

    expect(find.text('Please enter your email'), findsOneWidget);
    expect(find.text('Please enter your password'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('valid login opens home', (tester) async {
    setWindowSize(tester, const Size(400, 800));
    await _openAt(tester, AppRoutes.login);

    await tester.enterText(_field('Email'), 'player@quiz.com');
    await tester.enterText(_field('Password'), 'secret1');
    await _tapVisible(tester, find.widgetWithText(FilledButton, 'Log in'));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('typed text survives rotating between phone and wide layouts', (
    tester,
  ) async {
    setWindowSize(tester, const Size(400, 800));
    await _openAt(tester, AppRoutes.login);
    expect(find.byType(BrandPanel), findsNothing);

    await tester.enterText(_field('Email'), 'player@quiz.com');
    await tester.enterText(_field('Password'), 'secret1');

    setWindowSize(tester, const Size(800, 400));
    await tester.pumpAndSettle();

    expect(find.byType(BrandPanel), findsOneWidget);
    expect(find.text('player@quiz.com'), findsOneWidget);
    expect(tester.takeException(), isNull);

    setWindowSize(tester, const Size(400, 800));
    await tester.pumpAndSettle();
    expect(find.text('player@quiz.com'), findsOneWidget);
  });

  testWidgets('register validates nickname and password confirmation', (
    tester,
  ) async {
    setWindowSize(tester, const Size(400, 800));
    await _openAt(tester, AppRoutes.register);

    await tester.enterText(_field('Nickname'), 'a b');
    await tester.enterText(_field('Email'), 'player@quiz.com');
    await tester.enterText(_field('Password'), 'secret1');
    await tester.enterText(_field('Confirm password'), 'secret2');
    await _tapVisible(
      tester,
      find.widgetWithText(FilledButton, 'Create account'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Use only letters, digits and _'), findsOneWidget);
    expect(find.text('Passwords do not match'), findsOneWidget);

    await tester.enterText(_field('Nickname'), 'quiz_master');
    await tester.enterText(_field('Confirm password'), 'secret1');
    await _tapVisible(
      tester,
      find.widgetWithText(FilledButton, 'Create account'),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('forgot password shows a confirmation after sending', (
    tester,
  ) async {
    setWindowSize(tester, const Size(400, 800));
    await _openAt(tester, AppRoutes.forgotPassword);

    await tester.enterText(_field('Email'), 'player@quiz.com');
    await _tapVisible(
      tester,
      find.widgetWithText(FilledButton, 'Send reset link'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Check your inbox'), findsOneWidget);
    expect(find.text('player@quiz.com'), findsOneWidget);

    // The confirmation survives rotation.
    setWindowSize(tester, const Size(800, 400));
    await tester.pumpAndSettle();
    expect(find.text('Check your inbox'), findsOneWidget);

    await _tapVisible(tester, find.text('Back to login'));
    await tester.pumpAndSettle();
    expect(find.byType(ForgotPasswordView), findsNothing);
    expect(find.text('Welcome back'), findsOneWidget);
  });

  group('failures show a SnackBar and stay on the screen', () {
    testWidgets('login', (tester) async {
      setWindowSize(tester, const Size(400, 800));
      final repository = FakeAuthRepository(
        error: Exception('Invalid email or password.'),
      );
      await _openAt(tester, AppRoutes.login, authRepository: repository);

      await tester.enterText(_field('Email'), 'player@quiz.com');
      await tester.enterText(_field('Password'), 'secret1');
      await _tapVisible(tester, find.widgetWithText(FilledButton, 'Log in'));
      await tester.pump();

      expect(repository.calls, ['signIn']);
      expect(
        find.widgetWithText(SnackBar, 'Invalid email or password.'),
        findsOneWidget,
      );
      expect(find.byType(LoginView), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    });

    testWidgets('login as guest', (tester) async {
      setWindowSize(tester, const Size(400, 800));
      final repository = FakeAuthRepository(
        error: Exception('Guest mode is unavailable.'),
      );
      await _openAt(tester, AppRoutes.login, authRepository: repository);

      await _tapVisible(tester, find.text('Continue as guest'));
      await tester.pump();

      expect(
        find.widgetWithText(SnackBar, 'Guest mode is unavailable.'),
        findsOneWidget,
      );
      expect(find.byType(LoginView), findsOneWidget);
    });

    testWidgets('register', (tester) async {
      setWindowSize(tester, const Size(400, 800));
      final repository = FakeAuthRepository(
        error: Exception('That nickname is taken.'),
      );
      await _openAt(tester, AppRoutes.register, authRepository: repository);

      await tester.enterText(_field('Nickname'), 'quiz_master');
      await tester.enterText(_field('Email'), 'player@quiz.com');
      await tester.enterText(_field('Password'), 'secret1');
      await tester.enterText(_field('Confirm password'), 'secret1');
      await _tapVisible(
        tester,
        find.widgetWithText(FilledButton, 'Create account'),
      );
      await tester.pump();

      expect(repository.calls, ['register']);
      expect(
        find.widgetWithText(SnackBar, 'That nickname is taken.'),
        findsOneWidget,
      );
      expect(find.byType(RegisterView), findsOneWidget);
      // Typed input is kept so the player can fix it.
      expect(find.text('quiz_master'), findsOneWidget);
    });

    testWidgets('forgot password', (tester) async {
      setWindowSize(tester, const Size(400, 800));
      final repository = FakeAuthRepository(
        error: Exception('No account uses that email.'),
      );
      await _openAt(
        tester,
        AppRoutes.forgotPassword,
        authRepository: repository,
      );

      await tester.enterText(_field('Email'), 'player@quiz.com');
      await _tapVisible(
        tester,
        find.widgetWithText(FilledButton, 'Send reset link'),
      );
      await tester.pump();

      expect(repository.calls, ['sendPasswordReset']);
      expect(
        find.widgetWithText(SnackBar, 'No account uses that email.'),
        findsOneWidget,
      );
      expect(find.byType(ForgotPasswordView), findsOneWidget);
      expect(find.text('Check your inbox'), findsNothing);
    });
  });

  testWidgets('auth screens do not overflow on a short landscape window', (
    tester,
  ) async {
    setWindowSize(tester, const Size(640, 240));
    for (final location in [
      AppRoutes.splash,
      AppRoutes.login,
      AppRoutes.register,
      AppRoutes.forgotPassword,
    ]) {
      final router = createAppRouter(initialLocation: location);
      addTearDown(router.dispose);
      // A new key gives every screen a fresh app State (and router).
      await tester.pumpWidget(
        KeyedSubtree(
          key: ValueKey(location),
          child: buildTestApp(await testSettingsRepository(), router: router),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull, reason: location);
    }
  });
}
