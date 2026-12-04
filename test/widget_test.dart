import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/router/app_router.dart';
import 'package:quiz_arena/core/router/app_routes.dart';
import 'package:quiz_arena/features/auth/view_models/auth_view_model.dart';
import 'package:quiz_arena/features/auth/views/login_view.dart';
import 'package:quiz_arena/features/auth/views/splash_view.dart';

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
    await tester.pumpWidget(
      buildTestApp(
        await testSettingsRepository(),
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

  testWidgets('splash -> login -> guest opens the home tab with a bottom bar', (
    tester,
  ) async {
    setWindowSize(tester, const Size(400, 800));
    await tester.pumpWidget(buildTestApp(await testSettingsRepository()));

    await tester.pump(SplashView.duration);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue as guest'));
    await tester.tap(find.text('Continue as guest'));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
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
