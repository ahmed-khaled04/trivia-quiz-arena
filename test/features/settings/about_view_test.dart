import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/constants/app_brand.dart';
import 'package:quiz_arena/core/router/app_router.dart';
import 'package:quiz_arena/core/router/app_routes.dart';
import 'package:quiz_arena/data/models/settings_preferences.dart';
import 'package:quiz_arena/features/auth/widgets/app_logo.dart';
import 'package:quiz_arena/features/settings/views/about_view.dart';
import 'package:quiz_arena/features/settings/views/settings_view.dart';

import '../../helpers/test_app.dart';

const _sourceUrl = 'https://opentdb.com/api_config.php';
const _licenseUrl = 'https://creativecommons.org/licenses/by-sa/4.0/';

Finder _sourceLink(String url) => find.byWidgetPredicate(
  (widget) => widget is SelectableText && widget.data == url,
);

void main() {
  testWidgets('Settings opens About and Back preserves its preferences', (
    tester,
  ) async {
    setWindowSize(tester, const Size(400, 800));
    final settings = await testSettingsRepository();
    await settings.saveThemeMode(ThemeMode.dark);
    await settings.saveLanguage(SettingsLanguage.arabic);
    await settings.saveNotificationPrefs({
      NotificationPreference.streakReminders,
    });
    final router = createAppRouter(initialLocation: AppRoutes.settings);
    addTearDown(router.dispose);
    await tester.pumpWidget(buildTestApp(settings, router: router));
    await tester.pumpAndSettle();

    expect(router.namedLocation(AppRoutes.aboutName), AppRoutes.about);
    final entry = find.widgetWithText(ListTile, 'About');
    await tester.ensureVisible(entry);
    await tester.tap(entry.hitTestable());
    await tester.pumpAndSettle();

    expect(find.byType(AboutView), findsOneWidget);
    expect(find.widgetWithText(AppBar, 'About'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.byType(AboutView), findsNothing);
    expect(find.byType(SettingsView), findsOneWidget);
    expect(settings.loadThemeMode(), ThemeMode.dark);
    expect(settings.loadLanguage(), SettingsLanguage.arabic);
    expect(settings.loadNotificationPrefs(), {
      NotificationPreference.streakReminders,
    });
  });

  testWidgets('renders the app identity, manifest version, team and sources', (
    tester,
  ) async {
    setWindowSize(tester, const Size(440, 1200));
    rootBundle.evict('pubspec.yaml');
    final manifest = await tester.runAsync(
      () => rootBundle.loadString('pubspec.yaml'),
    );
    final version = manifest!
        .split('\n')
        .firstWhere((line) => line.startsWith('version:'))
        .split(':')
        .last
        .trim();
    await _openAbout(tester, assetBundle: _ManifestBundle(manifest));

    expect(find.byType(AppLogo), findsOneWidget);
    expect(find.text(AppBrand.name), findsOneWidget);
    expect(find.text(AppBrand.tagline), findsOneWidget);
    expect(find.text('Version $version'), findsOneWidget);
    expect(
      find.textContaining('Quiz Arena is a timed trivia game'),
      findsOneWidget,
    );

    expect(find.text('Development team'), findsOneWidget);
    for (final credit in [
      '@ahmed-khaled04',
      'Saifeldin tamer Mohamed Elsayes',
      'Yousef Sameh',
    ]) {
      expect(find.text(credit), findsOneWidget);
    }
    expect(find.text('Open Trivia Database'), findsOneWidget);
    expect(find.textContaining('CC BY-SA 4.0'), findsOneWidget);
    expect(_sourceLink(_sourceUrl), findsOneWidget);
    expect(_sourceLink(_licenseUrl), findsOneWidget);
  });

  testWidgets('a direct About route has Settings underneath it', (
    tester,
  ) async {
    await _openAbout(tester);
    expect(find.byType(AboutView), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(SettingsView), findsOneWidget);
    expect(find.byType(AboutView), findsNothing);
  });

  for (final (mode, brightness) in [
    (ThemeMode.light, Brightness.light),
    (ThemeMode.dark, Brightness.dark),
  ]) {
    for (final (layout, size) in [
      ('compact', const Size(320, 480)),
      ('tablet portrait', const Size(800, 1024)),
      ('wide landscape', const Size(1024, 768)),
      ('short landscape', const Size(640, 240)),
    ]) {
      testWidgets('About scrolls in $layout in ${mode.name} mode', (
        tester,
      ) async {
        setWindowSize(tester, size);
        tester.platformDispatcher.textScaleFactorTestValue = 1.4;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _openAbout(tester, mode: mode);

        final list = find.byType(ListView);
        final scrollable = find
            .descendant(of: list, matching: find.byType(Scrollable))
            .first;
        final license = _sourceLink(_licenseUrl);
        await tester.scrollUntilVisible(license, 150, scrollable: scrollable);
        await tester.pumpAndSettle();

        expect(license.hitTestable(), findsOneWidget);
        expect(Theme.of(tester.element(license)).brightness, brightness);
        expect(tester.getSize(list).width, lessThanOrEqualTo(600));
        expect(tester.getCenter(list).dx, size.width / 2);
        expect(tester.takeException(), isNull);
      });
    }
  }
}

Future<void> _openAbout(
  WidgetTester tester, {
  ThemeMode mode = ThemeMode.light,
  AssetBundle? assetBundle,
}) async {
  final settings = await testSettingsRepository();
  await settings.saveThemeMode(mode);
  final router = createAppRouter(initialLocation: AppRoutes.about);
  addTearDown(router.dispose);
  final app = buildTestApp(settings, router: router);
  await tester.pumpWidget(
    DefaultAssetBundle(bundle: assetBundle ?? rootBundle, child: app),
  );
  await tester.pumpAndSettle();
}

class _ManifestBundle extends CachingAssetBundle {
  _ManifestBundle(this.manifest);

  final String manifest;

  @override
  Future<String> loadString(String key, {bool cache = true}) {
    if (key == 'pubspec.yaml') return SynchronousFuture(manifest);
    return rootBundle.loadString(key, cache: cache);
  }

  @override
  Future<ByteData> load(String key) => rootBundle.load(key);
}
