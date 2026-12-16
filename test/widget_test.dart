import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/router/app_router.dart';
import 'package:quiz_arena/core/router/app_routes.dart';
import 'package:quiz_arena/data/repositories/settings_repository.dart';
import 'package:quiz_arena/features/auth/view_models/auth_view_model.dart';
import 'package:quiz_arena/features/auth/views/login_view.dart';
import 'package:quiz_arena/features/auth/views/splash_view.dart';
import 'package:quiz_arena/features/home/views/home_view.dart';
import 'package:quiz_arena/features/onboarding/views/onboarding_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_auth_repository.dart';
import 'helpers/test_app.dart';

/// Counts how often the splash asks whether a session exists; the splash
/// does this exactly once per navigation decision.
class _CountingAuthViewModel extends AuthViewModel {
  _CountingAuthViewModel(super.repository);

  int signedInChecks = 0;

  @override
  bool get isSignedIn {
    signedInChecks++;
    return super.isSignedIn;
  }
}

void main() {
  testWidgets('app starts on the splash screen', (tester) async {
    await tester.pumpWidget(buildTestApp(await testSettingsRepository()));
    await tester.pump();

    expect(find.byType(SplashView), findsOneWidget);
    expect(find.text('Quiz Arena'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('splash advances to login exactly once, on time, even when '
      'rotated mid-animation', (tester) async {
    setWindowSize(tester, const Size(400, 800));
    // Provider creates the view-model lazily, on the splash's first read.
    _CountingAuthViewModel? auth;
    final settings = await testSettingsRepository();
    await settings.markOnboardingSeen();
    await tester.pumpWidget(
      buildTestApp(
        settings,
        createAuthViewModel: (repository) =>
            auth = _CountingAuthViewModel(repository),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    // "Rotate" half-way through, then rotate back.
    setWindowSize(tester, const Size(800, 400));
    await tester.pump(const Duration(milliseconds: 400));
    setWindowSize(tester, const Size(400, 800));
    await tester.pump(const Duration(milliseconds: 400));

    // 1.8 s in: a restarted animation would also still be running here, so
    // only the checks below tell the two apart.
    expect(find.byType(SplashView), findsOneWidget);
    expect(auth?.signedInChecks ?? 0, 0);

    // 2.0 s in: navigates now, i.e. rotation did not restart the timer.
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(find.byType(LoginView), findsOneWidget);
    expect(find.byType(SplashView), findsNothing);

    // Well past a (wrongly) restarted 2 s run: still exactly one decision.
    // go() to the same route is a no-op in go_router, so the number of
    // navigation decisions is counted where the splash makes them.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(auth?.signedInChecks, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('first launch goes through onboarding and login to guest Home', (
    tester,
  ) async {
    setWindowSize(tester, const Size(400, 800));
    await tester.pumpWidget(buildTestApp(await testSettingsRepository()));

    await tester.pump(SplashView.duration);
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingView), findsOneWidget);
    expect(find.byType(LoginView), findsNothing);

    await tester.tap(find.widgetWithText(TextButton, 'Skip'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginView), findsOneWidget);
    await tester.ensureVisible(find.text('Continue as guest'));
    await tester.tap(find.text('Continue as guest'));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
  });

  testWidgets('incomplete onboarding returns on restart until it is saved', (
    tester,
  ) async {
    setWindowSize(tester, const Size(400, 800));
    final settings = await testSettingsRepository();
    await tester.pumpWidget(buildTestApp(settings));

    await tester.pump(const Duration(seconds: 1));
    tester.view.physicalSize = const Size(800, 400);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(SplashView), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingView), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Next'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Page 2 of 3'), findsOneWidget);
    expect(settings.hasSeenOnboarding(), isFalse);

    final reopened = await _reloadSettings(tester);
    await tester.pumpWidget(buildTestApp(reopened));
    await tester.pump(SplashView.duration);
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingView), findsOneWidget);
    expect(find.bySemanticsLabel('Page 1 of 3'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Skip'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginView), findsOneWidget);
    expect(reopened.hasSeenOnboarding(), isTrue);

    final completed = await _reloadSettings(tester);
    await tester.pumpWidget(buildTestApp(completed));
    await tester.pump(SplashView.duration);
    await tester.pumpAndSettle();
    expect(find.byType(LoginView), findsOneWidget);
    expect(find.byType(OnboardingView), findsNothing);
  });

  testWidgets('splash waits for the saved session, then opens Home', (
    tester,
  ) async {
    final settings = await testSettingsRepository();
    await settings.markOnboardingSeen();
    final auth = FakeAuthRepository()
      ..savedPlayer = FakeAuthRepository.player
      ..hold();
    await tester.pumpWidget(buildTestApp(settings, authRepository: auth));
    await tester.pump(SplashView.duration);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(SplashView), findsOneWidget);

    auth.release();
    await tester.pumpAndSettle();
    expect(find.byType(HomeView), findsOneWidget);
    expect(find.byType(LoginView), findsNothing);
  });

  testWidgets('splash opens Login when the session cannot be restored', (
    tester,
  ) async {
    final settings = await testSettingsRepository();
    await settings.markOnboardingSeen();
    final auth = FakeAuthRepository(error: Exception('broken'));
    await tester.pumpWidget(buildTestApp(settings, authRepository: auth));
    await tester.pump(SplashView.duration);
    await tester.pumpAndSettle();

    expect(find.byType(LoginView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final player in [FakeAuthRepository.player, FakeAuthRepository.guest]) {
    testWidgets('returning ${player.nickname} goes from Splash to Home', (
      tester,
    ) async {
      final settings = await testSettingsRepository();
      await settings.markOnboardingSeen();
      final auth = FakeAuthRepository(initialPlayer: player);
      await tester.pumpWidget(buildTestApp(settings, authRepository: auth));
      await tester.pump(SplashView.duration);
      await tester.pumpAndSettle();

      expect(find.byType(HomeView), findsOneWidget);
      expect(find.byType(OnboardingView), findsNothing);
      expect(auth.currentPlayer, player);
    });
  }

  testWidgets('signing out keeps onboarding completed on restart', (
    tester,
  ) async {
    final settings = await testSettingsRepository();
    await settings.markOnboardingSeen();
    final auth = FakeAuthRepository(initialPlayer: FakeAuthRepository.player);
    late AuthViewModel viewModel;
    await tester.pumpWidget(
      buildTestApp(
        settings,
        authRepository: auth,
        createAuthViewModel: (repository) =>
            viewModel = AuthViewModel(repository),
      ),
    );
    await tester.pump(SplashView.duration);
    await tester.pumpAndSettle();

    expect(await viewModel.signOut(), isTrue);
    expect(settings.hasSeenOnboarding(), isTrue);

    final reopened = await _reloadSettings(tester);
    await tester.pumpWidget(buildTestApp(reopened, authRepository: auth));
    await tester.pump(SplashView.duration);
    await tester.pumpAndSettle();

    expect(find.byType(LoginView), findsOneWidget);
    expect(find.byType(OnboardingView), findsNothing);
    expect(reopened.hasSeenOnboarding(), isTrue);
  });

  testWidgets('wide layout uses a navigation rail and keeps the tab', (
    tester,
  ) async {
    setWindowSize(tester, const Size(400, 800));
    final router = createAppRouter(initialLocation: AppRoutes.home);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      buildTestApp(await testSettingsRepository(), router: router),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Packs'));
    await tester.pumpAndSettle();

    // "Rotate" to landscape.
    setWindowSize(tester, const Size(800, 400));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Question packs'), findsOneWidget);
  });

  testWidgets('theme choice is applied and saved', (tester) async {
    final repository = await testSettingsRepository();
    final router = createAppRouter(initialLocation: AppRoutes.settings);
    addTearDown(router.dispose);
    await tester.pumpWidget(buildTestApp(repository, router: router));
    await tester.pumpAndSettle();

    // Starts on "system" when nothing is saved.
    expect(repository.loadThemeMode(), ThemeMode.system);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
    expect(repository.loadThemeMode(), ThemeMode.dark);
  });

  testWidgets('navigation rail does not overflow on a short landscape window', (
    tester,
  ) async {
    // The labelled rail needs ~264 dp unscrolled, so 240 dp would overflow.
    setWindowSize(tester, const Size(640, 240));
    final router = createAppRouter(initialLocation: AppRoutes.home);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      buildTestApp(await testSettingsRepository(), router: router),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<SettingsRepository> _reloadSettings(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  final prefs = await SharedPreferences.getInstance();
  await prefs.reload();
  return SharedPrefsSettingsRepository(prefs);
}
