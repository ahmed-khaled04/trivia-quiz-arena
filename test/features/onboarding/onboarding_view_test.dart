import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:quiz_arena/core/router/app_router.dart';
import 'package:quiz_arena/core/router/app_routes.dart';
import 'package:quiz_arena/features/auth/views/login_view.dart';
import 'package:quiz_arena/features/home/views/home_view.dart';
import 'package:quiz_arena/features/onboarding/views/onboarding_view.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/test_app.dart';

void main() {
  testWidgets('named route shows all slides and updates the page indicator', (
    tester,
  ) async {
    final router = await _pumpOnboarding(tester);

    expect(
      router.namedLocation(AppRoutes.onboardingName),
      AppRoutes.onboarding,
    );
    expect(find.byType(OnboardingView), findsOneWidget);
    expect(find.byType(PageView), findsOneWidget);
    expect(find.text('Play Solo').hitTestable(), findsOneWidget);
    expect(find.byIcon(Icons.person_rounded).hitTestable(), findsOneWidget);
    expect(find.bySemanticsLabel('Page 1 of 3'), findsOneWidget);

    await tester.fling(find.byType(PageView), const Offset(-320, 0), 900);
    await tester.pumpAndSettle();

    expect(find.text('Pass & Play').hitTestable(), findsOneWidget);
    expect(find.byIcon(Icons.groups_rounded).hitTestable(), findsOneWidget);
    expect(find.bySemanticsLabel('Page 2 of 3'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Next'));
    await tester.pumpAndSettle();

    expect(find.text('Challenge Friends').hitTestable(), findsOneWidget);
    expect(find.byIcon(Icons.bolt_rounded).hitTestable(), findsOneWidget);
    expect(find.bySemanticsLabel('Page 3 of 3'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Get Started'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Next'), findsNothing);

    await tester.fling(find.byType(PageView), const Offset(320, 0), 900);
    await tester.pumpAndSettle();
    expect(find.text('Pass & Play').hitTestable(), findsOneWidget);
    expect(find.bySemanticsLabel('Page 2 of 3'), findsOneWidget);
  });

  for (final (action, player) in [
    ('Skip', null),
    ('Get Started', null),
    ('Skip', FakeAuthRepository.player),
    ('Get Started', FakeAuthRepository.guest),
  ]) {
    testWidgets('$action routes ${player?.nickname ?? 'signed-out players'}', (
      tester,
    ) async {
      final auth = FakeAuthRepository(initialPlayer: player);
      final router = await _pumpOnboarding(tester, auth: auth);
      if (action == 'Get Started') {
        for (var i = 0; i < 2; i++) {
          await tester.tap(find.widgetWithText(FilledButton, 'Next'));
          await tester.pumpAndSettle();
        }
      }

      await tester.tap(find.text(action));
      await tester.pumpAndSettle();

      expect(find.byType(OnboardingView), findsNothing);
      expect(
        router.routeInformationProvider.value.uri.path,
        player == null ? AppRoutes.login : AppRoutes.home,
      );
      expect(
        find.byType(LoginView),
        player == null ? findsOneWidget : findsNothing,
      );
      expect(
        find.byType(HomeView),
        player == null ? findsNothing : findsOneWidget,
      );
      expect(router.canPop(), isFalse);
      expect(auth.currentPlayer, player);
      expect(auth.calls, isEmpty);
    });
  }

  for (final (mode, brightness) in [
    (ThemeMode.light, Brightness.light),
    (ThemeMode.dark, Brightness.dark),
  ]) {
    for (final (label, size) in [
      ('compact', const Size(320, 420)),
      ('wide', const Size(1024, 768)),
      ('short landscape', const Size(640, 240)),
      ('narrow landscape', const Size(560, 240)),
    ]) {
      testWidgets('$label layout remains usable in ${mode.name} mode', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.4;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _pumpOnboarding(tester, size: size, themeMode: mode);

        final title = find.text('Play Solo');
        await tester.ensureVisible(title);
        await tester.pumpAndSettle();
        expect(title.hitTestable(), findsOneWidget);
        expect(Theme.of(tester.element(title)).brightness, brightness);
        expect(
          find.widgetWithText(TextButton, 'Skip').hitTestable(),
          findsOneWidget,
        );
        expect(
          find.widgetWithText(FilledButton, 'Next').hitTestable(),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('keeps the selected slide when rotating in both directions', (
    tester,
  ) async {
    await _pumpOnboarding(tester, size: const Size(360, 700));
    await tester.tap(find.widgetWithText(FilledButton, 'Next'));
    await tester.pumpAndSettle();

    for (final size in const [Size(700, 360), Size(360, 700)]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();

      expect(find.text('Pass & Play').hitTestable(), findsOneWidget);
      expect(find.bySemanticsLabel('Page 2 of 3'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}

Future<GoRouter> _pumpOnboarding(
  WidgetTester tester, {
  Size size = const Size(390, 800),
  FakeAuthRepository? auth,
  ThemeMode themeMode = ThemeMode.light,
}) async {
  setWindowSize(tester, size);
  final repository = await testSettingsRepository();
  await repository.saveThemeMode(themeMode);
  final router = createAppRouter(initialLocation: AppRoutes.onboarding);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    buildTestApp(repository, router: router, authRepository: auth),
  );
  await tester.pumpAndSettle();
  return router;
}
