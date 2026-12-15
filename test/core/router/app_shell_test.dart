import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/core/router/app_router.dart';
import 'package:quiz_arena/core/router/app_routes.dart';
import 'package:quiz_arena/data/sync/connectivity_service.dart';
import 'package:quiz_arena/data/sync/sync_service.dart';
import 'package:quiz_arena/features/game_setup/views/game_setup_view.dart';
import 'package:quiz_arena/features/home/views/home_view.dart';
import 'package:quiz_arena/features/home/widgets/game_mode_tile.dart';

import '../../helpers/test_app.dart';

const _offline = [ConnectivityResult.none];
const _wifi = [ConnectivityResult.wifi];
const _waitingMessage =
    'You’re offline. Queued scores will wait until sync is available.';
const _reconnectMessage =
    'You’re offline. Scores will be queued to sync when you reconnect.';

class _Network implements Connectivity {
  _Network(this.initialCheck);

  final Future<List<ConnectivityResult>> initialCheck;
  final changes = StreamController<List<ConnectivityResult>>.broadcast();

  @override
  Future<List<ConnectivityResult>> checkConnectivity() => initialCheck;

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged => changes.stream;
}

class _RegisteredUploader implements PendingScoreUploader {
  @override
  Future<ScoreUploadResult> upload(PendingScore score) =>
      throw StateError('A status banner cannot upload scores.');
}

Finder get _banner => find.byIcon(Icons.cloud_off_outlined);

Future<GoRouter> _pumpShell(
  WidgetTester tester,
  _Network network, {
  ThemeMode themeMode = ThemeMode.light,
  bool hasUploader = false,
}) async {
  final router = createAppRouter(initialLocation: AppRoutes.home);
  addTearDown(router.dispose);
  addTearDown(network.changes.close);
  final settings = await testSettingsRepository();
  await settings.saveThemeMode(themeMode);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => ConnectivityService(connectivity: network),
        ),
        if (hasUploader)
          Provider<PendingScoreUploader>(create: (_) => _RegisteredUploader()),
      ],
      child: buildTestApp(settings, router: router),
    ),
  );
  return router;
}

void main() {
  testWidgets(
    'the banner stays hidden before and after an online startup check',
    (tester) async {
      setWindowSize(tester, const Size(390, 844));
      final check = Completer<List<ConnectivityResult>>();
      await _pumpShell(tester, _Network(check.future));
      await tester.pumpAndSettle();

      expect(_banner, findsNothing);

      check.complete(_wifi);
      await tester.pumpAndSettle();

      expect(_banner, findsNothing);
      expect(find.byType(HomeView), findsOneWidget);
    },
  );

  testWidgets('offline startup shows the banner only after confirmation', (
    tester,
  ) async {
    setWindowSize(tester, const Size(390, 844));
    final check = Completer<List<ConnectivityResult>>();
    await _pumpShell(tester, _Network(check.future));
    await tester.pumpAndSettle();

    expect(_banner, findsNothing);

    check.complete(_offline);
    await tester.pumpAndSettle();

    expect(find.text(_waitingMessage), findsOneWidget);
    expect(find.text(_reconnectMessage), findsNothing);
  });

  testWidgets('a failed startup check waits for a valid offline result', (
    tester,
  ) async {
    setWindowSize(tester, const Size(390, 844));
    final check = Completer<List<ConnectivityResult>>();
    final network = _Network(check.future);
    await _pumpShell(tester, network);
    check.completeError(StateError('Connectivity check failed'));
    await tester.pumpAndSettle();

    expect(_banner, findsNothing);

    network.changes.add(_offline);
    await tester.pumpAndSettle();

    expect(find.text(_waitingMessage), findsOneWidget);
  });

  testWidgets('the banner updates automatically and keeps the selected tab', (
    tester,
  ) async {
    setWindowSize(tester, const Size(390, 844));
    final network = _Network(Future.value(_wifi));
    final router = await _pumpShell(tester, network);
    await tester.pumpAndSettle();

    final navBar = find.byType(NavigationBar);
    await tester.tap(find.descendant(of: navBar, matching: find.text('Packs')));
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, AppRoutes.packs);

    network.changes.add(_offline);
    await tester.pumpAndSettle();
    expect(find.text(_waitingMessage), findsOneWidget);
    expect(tester.widget<NavigationBar>(navBar).selectedIndex, 2);

    network.changes.add([ConnectivityResult.ethernet]);
    await tester.pumpAndSettle();
    expect(_banner, findsNothing);
    expect(tester.widget<NavigationBar>(navBar).selectedIndex, 2);
    expect(router.routeInformationProvider.value.uri.path, AppRoutes.packs);
  });

  testWidgets('the compact offline shell still opens game setup', (
    tester,
  ) async {
    setWindowSize(tester, const Size(390, 844));
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 20);
    final router = await _pumpShell(tester, _Network(Future.value(_offline)));
    await tester.pumpAndSettle();

    final message = find.text(_waitingMessage);
    expect(tester.getTopLeft(message).dy, greaterThanOrEqualTo(24));
    expect(
      MediaQuery.paddingOf(tester.element(find.byType(HomeView))),
      EdgeInsets.zero,
    );
    expect(find.byType(NavigationBar), findsOneWidget);

    final mode = find.byType(GameModeTile).first;
    await tester.ensureVisible(mode);
    await tester.tap(mode);
    await tester.pumpAndSettle();
    expect(find.byType(GameSetupView), findsOneWidget);
    expect(router.canPop(), isTrue);
    expect(_banner, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an available uploader enables the reconnect message', (
    tester,
  ) async {
    setWindowSize(tester, const Size(390, 844));
    await _pumpShell(
      tester,
      _Network(Future.value(_offline)),
      hasUploader: true,
    );
    await tester.pumpAndSettle();

    expect(find.text(_reconnectMessage), findsOneWidget);
    expect(find.text(_waitingMessage), findsNothing);
  });

  testWidgets('the wide shell keeps its rail with dark theme and large text', (
    tester,
  ) async {
    setWindowSize(tester, const Size(1024, 768));
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final router = await _pumpShell(
      tester,
      _Network(Future.value(_offline)),
      themeMode: ThemeMode.dark,
    );
    await tester.pumpAndSettle();

    final rail = find.byType(NavigationRail);
    final message = find.text(_waitingMessage);
    expect(find.byType(NavigationBar), findsNothing);
    expect(tester.getRect(rail).right, lessThan(tester.getRect(message).left));
    expect(Theme.of(tester.element(message)).brightness, Brightness.dark);
    expect(find.bySemanticsLabel(_waitingMessage), findsOneWidget);
    final status = find.ancestor(
      of: message,
      matching: find.byWidgetPredicate(
        (widget) => widget is Semantics && widget.properties.liveRegion == true,
      ),
    );
    expect(status, findsOneWidget);

    final packs = find.descendant(of: rail, matching: find.text('Packs'));
    await tester.tap(packs);
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, AppRoutes.packs);
    expect(find.text(_waitingMessage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
