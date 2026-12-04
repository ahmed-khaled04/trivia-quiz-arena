import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/app.dart';
import 'package:quiz_arena/core/router/app_router.dart';
import 'package:quiz_arena/core/router/app_routes.dart';
import 'package:quiz_arena/data/repositories/settings_repository.dart';
import 'package:quiz_arena/features/settings/view_models/theme_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SettingsRepository> _repository() async {
  SharedPreferences.setMockInitialValues({});
  return SharedPrefsSettingsRepository(await SharedPreferences.getInstance());
}

Widget _app(SettingsRepository repository, {GoRouter? router}) {
  return ChangeNotifierProvider(
    create: (_) => ThemeViewModel(repository),
    child: QuizArenaApp(router: router),
  );
}

/// Sets the test window size (logical pixels) and restores it afterwards.
void _setWindowSize(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('app starts on the splash screen', (tester) async {
    await tester.pumpWidget(_app(await _repository()));
    await tester.pump();

    expect(find.text('Quiz Arena'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('splash -> login -> guest opens the home tab with a bottom bar', (
    tester,
  ) async {
    _setWindowSize(tester, const Size(400, 800));
    await tester.pumpWidget(_app(await _repository()));

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue as guest'));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
  });

  testWidgets('wide layout uses a navigation rail and keeps the tab', (
    tester,
  ) async {
    _setWindowSize(tester, const Size(400, 800));
    final router = createAppRouter(initialLocation: AppRoutes.home);
    addTearDown(router.dispose);
    await tester.pumpWidget(_app(await _repository(), router: router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Packs'));
    await tester.pumpAndSettle();

    // "Rotate" to landscape.
    _setWindowSize(tester, const Size(800, 400));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Question packs'), findsOneWidget);
  });

  testWidgets('theme choice is applied and saved', (tester) async {
    final repository = await _repository();
    final router = createAppRouter(initialLocation: AppRoutes.settings);
    addTearDown(router.dispose);
    await tester.pumpWidget(_app(repository, router: router));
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
    _setWindowSize(tester, const Size(640, 240));
    final router = createAppRouter(initialLocation: AppRoutes.home);
    addTearDown(router.dispose);
    await tester.pumpWidget(_app(await _repository(), router: router));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
