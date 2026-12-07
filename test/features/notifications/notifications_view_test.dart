import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/core/router/app_router.dart';
import 'package:quiz_arena/core/router/app_routes.dart';
import 'package:quiz_arena/core/router/app_shell.dart';
import 'package:quiz_arena/core/theme/app_theme.dart';
import 'package:quiz_arena/data/mock/mock_data.dart';
import 'package:quiz_arena/data/models/app_notification.dart';
import 'package:quiz_arena/features/home/views/home_view.dart';
import 'package:quiz_arena/features/leaderboard/views/leaderboard_view.dart';
import 'package:quiz_arena/features/leaderboard/views/profile_view.dart';
import 'package:quiz_arena/features/notifications/view_models/notifications_view_model.dart';
import 'package:quiz_arena/features/notifications/views/notifications_view.dart';
import 'package:quiz_arena/features/notifications/widgets/notification_tile.dart';

import '../../helpers/test_app.dart';

void main() {
  testWidgets('shows titles, bodies, type icons and readable status labels', (
    tester,
  ) async {
    setWindowSize(tester, const Size(430, 900));
    await _pumpNotifications(tester, MockData.notifications);

    expect(find.widgetWithText(AppBar, 'Notifications'), findsOneWidget);
    expect(find.byType(NotificationTile), findsNWidgets(4));
    for (final notification in MockData.notifications) {
      final tile = find.byKey(ValueKey(notification.id));
      expect(
        find.descendant(of: tile, matching: find.text(notification.title)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: tile, matching: find.text(notification.body)),
        findsOneWidget,
      );
    }
    for (final icon in [
      Icons.person_add_alt_1_rounded,
      Icons.emoji_events_outlined,
      Icons.today_rounded,
      Icons.local_fire_department_rounded,
    ]) {
      expect(find.byIcon(icon), findsOneWidget);
    }
    expect(
      find.bySemanticsLabel(RegExp(r'^Unread notification\b')),
      findsNWidgets(2),
    );
    expect(
      find.bySemanticsLabel(RegExp(r'^Read notification\b')),
      findsNWidgets(2),
    );
  });

  for (final (index, route, screen) in [
    (0, AppRoutes.profile, ProfileView),
    (1, AppRoutes.leaderboard, LeaderboardView),
    (2, AppRoutes.home, HomeView),
    (3, AppRoutes.home, HomeView),
  ]) {
    testWidgets(
      'notification $index opens $route and its read state survives',
      (tester) async {
        setWindowSize(tester, const Size(390, 844));
        final router = createAppRouter(initialLocation: AppRoutes.home);
        addTearDown(router.dispose);
        await tester.pumpWidget(
          buildTestApp(await testSettingsRepository(), router: router),
        );
        await tester.pumpAndSettle();

        final bell = find.byTooltip('Notifications');
        final notification = MockData.notifications[index];
        final tile = find.byKey(ValueKey(notification.id));
        await tester.tap(bell);
        await tester.pumpAndSettle();
        expect(
          tester.widget<NotificationTile>(tile).notification.isRead,
          notification.isRead,
        );

        await tester.tap(tile.hitTestable());
        await tester.tap(tile.hitTestable());
        await tester.pumpAndSettle();

        expect(router.routeInformationProvider.value.uri.path, route);
        expect(find.byType(screen), findsOneWidget);
        expect(find.byType(AppShell), findsOneWidget);
        expect(find.byType(NotificationsView), findsNothing);
        expect(router.canPop(), isFalse);

        if (route != AppRoutes.home) {
          await tester.tap(
            find.descendant(
              of: find.byType(NavigationBar),
              matching: find.text('Home'),
            ),
          );
          await tester.pumpAndSettle();
        }

        await tester.tap(bell);
        await tester.pumpAndSettle();
        for (final original in MockData.notifications) {
          final row = tester.widget<NotificationTile>(
            find.byKey(ValueKey(original.id)),
          );
          expect(
            row.notification.isRead,
            original.isRead || original.id == notification.id,
          );
        }

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(NotificationsView), findsNothing);
        expect(find.byType(HomeView), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('a missing destination leaves the notification list usable', (
    tester,
  ) async {
    final viewModel = NotificationsViewModel(MockData.notifications);
    addTearDown(viewModel.dispose);
    final router = GoRouter(
      initialLocation: AppRoutes.notifications,
      routes: [
        GoRoute(
          path: AppRoutes.notifications,
          builder: (_, _) => const NotificationsView(),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: viewModel,
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    final id = MockData.notifications.first.id;
    final row = find.byKey(ValueKey(id));
    expect(tester.widget<NotificationTile>(row).notification.isRead, isFalse);
    await tester.tap(row.hitTestable());
    await tester.pumpAndSettle();

    expect(tester.widget<NotificationTile>(row).notification.isRead, isTrue);
    expect(
      find.bySemanticsLabel(RegExp(r'^Unread notification\b')),
      findsOneWidget,
    );
    expect(
      find.text('This notification destination is unavailable.'),
      findsOneWidget,
    );
    expect(
      router.routeInformationProvider.value.uri.path,
      AppRoutes.notifications,
    );
    expect(tester.takeException(), isNull);
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('read and unread tiles have distinct styles in ${mode.name}', (
      tester,
    ) async {
      await _pumpNotifications(tester, MockData.notifications, mode: mode);
      final read = MockData.notifications.firstWhere((item) => item.isRead);
      final unread = MockData.notifications.firstWhere((item) => !item.isRead);

      Card cardFor(AppNotification item) => tester.widget<Card>(
        find.descendant(
          of: find.byKey(ValueKey(item.id)),
          matching: find.byType(Card),
        ),
      );

      final theme = Theme.of(tester.element(find.byKey(ValueKey(unread.id))));
      expect(
        theme.brightness,
        mode == ThemeMode.dark ? Brightness.dark : Brightness.light,
      );
      expect(cardFor(unread).color, theme.colorScheme.primaryContainer);
      expect(cardFor(read).color, isNot(theme.colorScheme.primaryContainer));
      expect(
        tester.widget<Text>(find.text(unread.title)).style?.fontWeight,
        FontWeight.w700,
      );
      expect(
        tester.widget<Text>(find.text(read.title)).style?.fontWeight,
        FontWeight.w500,
      );
    });
  }

  testWidgets('uses relative time for recent, hourly and daily alerts', (
    tester,
  ) async {
    final now = DateTime.utc(2026, 12, 7, 12);
    for (final (age, label) in [
      (const Duration(seconds: 30), 'Just now'),
      (const Duration(minutes: 1), '1 minute ago'),
      (const Duration(minutes: 12), '12 minutes ago'),
      (const Duration(hours: 2), '2 hours ago'),
      (const Duration(days: 1), '1 day ago'),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: NotificationTile(
              now: now,
              notification: AppNotification(
                id: 'notice',
                type: AppNotificationType.dailyChallengeReminder,
                title: 'Daily challenge',
                body: 'Play a round today.',
                timestamp: now.subtract(age),
              ),
            ),
          ),
        ),
      );
      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets('shows a friendly empty state', (tester) async {
    setWindowSize(tester, const Size(560, 240));
    await _pumpNotifications(tester, []);

    expect(find.widgetWithText(AppBar, 'Notifications'), findsOneWidget);
    expect(find.text('No notifications yet'), findsOneWidget);
    expect(
      find.text('Challenge updates and reminders will appear here.'),
      findsOneWidget,
    );
    expect(find.byType(NotificationTile), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final (label, size) in [
    ('compact portrait', const Size(320, 480)),
    ('tablet portrait', const Size(800, 1024)),
    ('tablet landscape', const Size(1024, 768)),
    ('short landscape', const Size(640, 240)),
  ]) {
    testWidgets(
      'the last notification is reachable on $label with large text',
      (tester) async {
        setWindowSize(tester, size);
        tester.platformDispatcher.textScaleFactorTestValue = 1.4;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _pumpNotifications(tester, MockData.notifications);

        final last = find.text(MockData.notifications.last.title);
        await tester.scrollUntilVisible(
          last,
          120,
          scrollable: find.byType(Scrollable),
        );
        await tester.pumpAndSettle();

        final list = find.byType(ListView);
        expect(last.hitTestable(), findsOneWidget);
        expect(tester.getSize(list).width, lessThanOrEqualTo(600));
        expect(tester.getCenter(list).dx, size.width / 2);
        expect(tester.takeException(), isNull);
      },
    );
  }
}

Future<void> _pumpNotifications(
  WidgetTester tester,
  List<AppNotification> notifications, {
  ThemeMode mode = ThemeMode.light,
}) async {
  await tester.pumpWidget(
    ChangeNotifierProvider(
      create: (_) => NotificationsViewModel(notifications),
      child: MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: mode,
        home: const NotificationsView(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
