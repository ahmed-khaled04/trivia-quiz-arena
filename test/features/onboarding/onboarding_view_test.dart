import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:quiz_arena/core/router/app_router.dart';
import 'package:quiz_arena/core/router/app_routes.dart';
import 'package:quiz_arena/data/repositories/settings_repository.dart';
import 'package:quiz_arena/features/auth/views/login_view.dart';
import 'package:quiz_arena/features/home/views/home_view.dart';
import 'package:quiz_arena/features/onboarding/views/onboarding_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/test_app.dart';

void main() {
  testWidgets('named route shows all slides and updates the page indicator', (
    tester,
  ) async {
    final settings = await testSettingsRepository();
    final router = await _pumpOnboarding(tester, settings: settings);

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
    expect(settings.hasSeenOnboarding(), isFalse);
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
      final settings = await testSettingsRepository();
      final router = await _pumpOnboarding(
        tester,
        auth: auth,
        settings: settings,
      );
      if (action == 'Get Started') {
        for (var i = 0; i < 2; i++) {
          await tester.tap(find.widgetWithText(FilledButton, 'Next'));
          await tester.pumpAndSettle();
        }
      }

      expect(settings.hasSeenOnboarding(), isFalse);
      await tester.tap(find.text(action));
      await tester.pumpAndSettle();

      expect(settings.hasSeenOnboarding(), isTrue);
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

  testWidgets('a failed save stays on the same slide and can be retried', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final save = Completer<void>();
    final settings = _ControlledSettingsRepository(
      await SharedPreferences.getInstance(),
    )..pendingSave = save.future;
    final router = await _pumpOnboarding(tester, settings: settings);
    await tester.tap(find.widgetWithText(FilledButton, 'Next'));
    await tester.pumpAndSettle();

    final skip = find.widgetWithText(TextButton, 'Skip');
    await tester.tap(skip);
    await tester.pump();
    expect(tester.widget<TextButton>(skip).onPressed, isNull);

    save.completeError(StateError('Storage unavailable'));
    await tester.pumpAndSettle();
    expect(find.text("Couldn't save onboarding. Try again."), findsOneWidget);
    expect(find.bySemanticsLabel('Page 2 of 3'), findsOneWidget);
    expect(
      router.routeInformationProvider.value.uri.path,
      AppRoutes.onboarding,
    );
    expect(settings.hasSeenOnboarding(), isFalse);
    expect(tester.widget<TextButton>(skip).onPressed, isNotNull);

    settings.pendingSave = null;
    await tester.tap(skip.hitTestable());
    await tester.pumpAndSettle();
    expect(find.byType(LoginView), findsOneWidget);
    expect(settings.hasSeenOnboarding(), isTrue);
    expect(settings.attempts, 2);
  });

  testWidgets('rapid completion presses across rotation navigate once', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final save = Completer<void>();
    final settings = _ControlledSettingsRepository(
      await SharedPreferences.getInstance(),
    )..pendingSave = save.future;
    final router = await _pumpOnboarding(tester, settings: settings);
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.widgetWithText(FilledButton, 'Next'));
      await tester.pumpAndSettle();
    }

    final paths = <String>[];
    router.routeInformationProvider.addListener(() {
      paths.add(router.routeInformationProvider.value.uri.path);
    });
    final skip = find.widgetWithText(TextButton, 'Skip');
    final finish = find.widgetWithText(FilledButton, 'Get Started');

    await tester.tap(finish);
    await tester.tap(skip);
    await tester.pump();
    tester.view.physicalSize = const Size(800, 390);
    await tester.pumpAndSettle();

    expect(settings.attempts, 1);
    expect(paths, isEmpty);
    expect(settings.hasSeenOnboarding(), isFalse);
    expect(find.bySemanticsLabel('Page 3 of 3'), findsOneWidget);
    expect(tester.widget<TextButton>(skip).onPressed, isNull);
    expect(tester.widget<FilledButton>(finish).onPressed, isNull);

    save.complete();
    await tester.pumpAndSettle();
    expect(paths, [AppRoutes.login]);
    expect(find.byType(LoginView), findsOneWidget);
    expect(settings.hasSeenOnboarding(), isTrue);
    expect(settings.attempts, 1);
  });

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
  SettingsRepository? settings,
  ThemeMode themeMode = ThemeMode.light,
}) async {
  setWindowSize(tester, size);
  final repository = settings ?? await testSettingsRepository();
  await repository.saveThemeMode(themeMode);
  final router = createAppRouter(initialLocation: AppRoutes.onboarding);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    buildTestApp(repository, router: router, authRepository: auth),
  );
  await tester.pumpAndSettle();
  return router;
}

class _ControlledSettingsRepository extends SharedPrefsSettingsRepository {
  _ControlledSettingsRepository(super.prefs);

  Future<void>? pendingSave;
  int attempts = 0;

  @override
  Future<void> markOnboardingSeen() async {
    attempts++;
    final pending = pendingSave;
    if (pending != null) await pending;
    await super.markOnboardingSeen();
  }
}
