import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/router/app_router.dart';
import 'package:quiz_arena/core/router/app_routes.dart';
import 'package:quiz_arena/data/models/settings_preferences.dart';
import 'package:quiz_arena/data/repositories/settings_repository.dart';
import 'package:quiz_arena/features/settings/views/settings_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_app.dart';

void main() {
  testWidgets('preferences survive navigation and app restart', (tester) async {
    setWindowSize(tester, const Size(400, 800));
    final repository = await testSettingsRepository();
    final router = createAppRouter(initialLocation: AppRoutes.settings);
    addTearDown(router.dispose);
    await tester.pumpWidget(buildTestApp(repository, router: router));
    await tester.pumpAndSettle();

    final dropdown = find.byType(DropdownMenu<SettingsLanguage>);
    final languageField = find.descendant(
      of: dropdown,
      matching: find.byType(TextField),
    );
    String selectedLanguage() =>
        tester.widget<TextField>(languageField).controller!.text;

    const notificationLabels = [
      'Challenge notifications',
      'Challenge results',
      'Daily challenge reminders',
      'Streak reminders',
    ];
    final notificationTiles = [
      for (final label in notificationLabels)
        find.widgetWithText(SwitchListTile, label),
    ];
    Iterable<bool> notificationValues() => notificationTiles.map(
      (tile) => tester.widget<SwitchListTile>(tile).value,
    );

    expect(selectedLanguage(), 'English');
    expect(notificationValues(), [false, false, false, false]);

    await tester.tap(languageField);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arabic').hitTestable());
    await tester.pumpAndSettle();
    expect(selectedLanguage(), 'Arabic');
    expect(notificationValues(), [false, false, false, false]);

    for (final (index, tile) in notificationTiles.indexed) {
      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(notificationValues(), [
        for (var i = 0; i < notificationTiles.length; i++) i <= index,
      ]);
    }

    await tester.tap(notificationTiles[1]);
    await tester.pumpAndSettle();
    expect(notificationValues(), [true, false, true, true]);
    expect(selectedLanguage(), 'Arabic');

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(SettingsView))).brightness,
      Brightness.dark,
    );
    expect(repository.loadThemeMode(), ThemeMode.dark);
    expect(selectedLanguage(), 'Arabic');
    expect(notificationValues(), [true, false, true, true]);

    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(SettingsView))).brightness,
      Brightness.light,
    );
    expect(repository.loadThemeMode(), ThemeMode.light);

    router.go(AppRoutes.profile);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();

    expect(selectedLanguage(), 'Arabic');
    expect(notificationValues(), [true, false, true, true]);

    await tester.pumpWidget(const SizedBox.shrink());
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final reopened = SharedPrefsSettingsRepository(prefs);
    final restartedRouter = createAppRouter(
      initialLocation: AppRoutes.settings,
    );
    addTearDown(restartedRouter.dispose);
    await tester.pumpWidget(buildTestApp(reopened, router: restartedRouter));
    await tester.pumpAndSettle();

    expect(selectedLanguage(), 'Arabic');
    expect(notificationValues(), [true, false, true, true]);
    expect(reopened.loadThemeMode(), ThemeMode.light);
    expect(tester.takeException(), isNull);
  });

  testWidgets('compact Settings scrolls to the last switch with large text', (
    tester,
  ) async {
    setWindowSize(tester, const Size(320, 420));
    tester.platformDispatcher.textScaleFactorTestValue = 1.4;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final router = createAppRouter(initialLocation: AppRoutes.settings);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      buildTestApp(await testSettingsRepository(), router: router),
    );
    await tester.pumpAndSettle();

    expect(tester.getSize(find.byType(ListView)).width, 320);
    final streak = find.widgetWithText(SwitchListTile, 'Streak reminders');
    expect(streak.hitTestable(), findsNothing);

    final scrollable = _settingsScrollable;
    final position = tester.state<ScrollableState>(scrollable).position;
    expect(position.maxScrollExtent, greaterThan(0));
    await tester.scrollUntilVisible(streak, 150, scrollable: scrollable);
    await tester.pumpAndSettle();

    expect(position.pixels, greaterThan(0));
    expect(streak.hitTestable(), findsOneWidget);
    await tester.tap(streak);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(streak).value, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tablet Settings centers a 600 dp column in either orientation', (
    tester,
  ) async {
    setWindowSize(tester, const Size(900, 1200));
    final router = createAppRouter(initialLocation: AppRoutes.settings);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      buildTestApp(await testSettingsRepository(), router: router),
    );
    await tester.pumpAndSettle();

    final list = find.byType(ListView);
    expect(tester.getSize(list).width, 600);
    expect(tester.getCenter(list).dx, 450);

    tester.view.physicalSize = const Size(1200, 900);
    await tester.pumpAndSettle();

    expect(tester.getSize(list).width, 600);
    expect(tester.getCenter(list).dx, 600);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'phone rotation preserves Settings and keeps landscape scrollable',
    (tester) async {
      setWindowSize(tester, const Size(390, 820));
      final router = createAppRouter(initialLocation: AppRoutes.settings);
      addTearDown(router.dispose);
      await tester.pumpWidget(
        buildTestApp(await testSettingsRepository(), router: router),
      );
      await tester.pumpAndSettle();

      final dropdown = find.byType(DropdownMenu<SettingsLanguage>);
      final languageField = find.descendant(
        of: dropdown,
        matching: find.byType(TextField),
      );
      await tester.tap(languageField);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Arabic').hitTestable());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Challenge notifications'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Daily challenge reminders'));
      await tester.pumpAndSettle();
      final darkTheme = find.text('Dark');
      await tester.ensureVisible(darkTheme);
      await tester.tap(darkTheme.hitTestable());
      await tester.pumpAndSettle();

      void expectLanguageAndTheme() {
        expect(
          tester.widget<TextField>(languageField).controller!.text,
          'Arabic',
        );
        expect(
          Theme.of(tester.element(find.byType(SettingsView))).brightness,
          Brightness.dark,
        );
      }

      void expectNotificationChoices() {
        expect(
          tester
              .widgetList<SwitchListTile>(find.byType(SwitchListTile))
              .map((tile) => tile.value),
          [true, false, true, false],
        );
      }

      final list = find.byType(ListView);
      final streak = find.widgetWithText(SwitchListTile, 'Streak reminders');
      expectLanguageAndTheme();
      expectNotificationChoices();

      tester.view.physicalSize = const Size(820, 390);
      await tester.pumpAndSettle();
      expect(tester.getSize(list).width, 600);
      expect(tester.getCenter(list).dx, 410);
      expectLanguageAndTheme();
      expectNotificationChoices();

      tester.view.physicalSize = const Size(560, 320);
      await tester.pumpAndSettle();
      expect(tester.getSize(list).width, 560);
      expectLanguageAndTheme();
      await tester.scrollUntilVisible(
        streak,
        120,
        scrollable: _settingsScrollable,
      );
      await tester.pumpAndSettle();
      expect(streak.hitTestable(), findsOneWidget);
      expectNotificationChoices();

      tester.view.physicalSize = const Size(390, 820);
      await tester.pumpAndSettle();
      expect(tester.getSize(list).width, 390);
      expectLanguageAndTheme();
      expectNotificationChoices();
      expect(tester.takeException(), isNull);
    },
  );
}

Finder get _settingsScrollable => find.byWidgetPredicate(
  (widget) =>
      widget is Scrollable && widget.axisDirection == AxisDirection.down,
);
