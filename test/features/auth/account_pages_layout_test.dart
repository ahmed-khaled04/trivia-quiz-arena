import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/router/app_router.dart';
import 'package:quiz_arena/core/router/app_routes.dart';
import 'package:quiz_arena/data/models/player.dart';
import 'package:quiz_arena/features/auth/views/change_password_view.dart';
import 'package:quiz_arena/features/auth/views/edit_profile_view.dart';
import 'package:quiz_arena/features/auth/widgets/brand_panel.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/test_app.dart';

const _player = Player(id: 'p1', nickname: 'tester', email: 'a@b.co');

Future<void> _pumpPage(WidgetTester tester, String location, Size size) async {
  setWindowSize(tester, size);
  final router = createAppRouter(initialLocation: location);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    buildTestApp(
      await testSettingsRepository(),
      router: router,
      authRepository: FakeAuthRepository(initialPlayer: _player),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final (name, location, page) in [
    ('Edit profile', AppRoutes.editProfile, EditProfileView),
    ('Change password', AppRoutes.changePassword, ChangePasswordView),
  ]) {
    group(name, () {
      testWidgets('phone shows the form without the brand panel', (
        tester,
      ) async {
        await _pumpPage(tester, location, const Size(400, 800));

        expect(find.byType(page), findsOneWidget);
        expect(find.byType(BrandPanel), findsNothing);
        // The page title (Change password also has a button with it).
        expect(find.text(name), findsWidgets);
        expect(find.byType(BackButton), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('tablet shows the brand panel beside the form', (
        tester,
      ) async {
        await _pumpPage(tester, location, const Size(900, 1200));

        expect(find.byType(BrandPanel), findsOneWidget);
        final panel = tester.getRect(find.byType(BrandPanel));
        final form = tester.getRect(find.byType(Form));
        expect(panel.left, 0);
        expect(panel.width, 450);
        expect(form.left, greaterThanOrEqualTo(panel.right));
        expect(form.width, lessThanOrEqualTo(440));
        expect(find.byType(BackButton), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    });
  }

  testWidgets('rotating Edit profile keeps the typed nickname and avatar', (
    tester,
  ) async {
    await _pumpPage(tester, AppRoutes.editProfile, const Size(400, 800));

    await tester.enterText(find.byType(TextFormField), 'new_name');
    await tester.tap(find.byTooltip('Rocket'));
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(800, 400);
    await tester.pumpAndSettle();

    expect(find.byType(BrandPanel), findsOneWidget);
    expect(find.text('new_name'), findsOneWidget);
    expect(find.bySemanticsLabel('Rocket avatar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('rotating Change password keeps fields and errors', (
    tester,
  ) async {
    await _pumpPage(tester, AppRoutes.changePassword, const Size(400, 800));

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'secret1');
    await tester.enterText(fields.at(1), '123');
    await tester.tap(find.widgetWithText(FilledButton, 'Change password'));
    await tester.pumpAndSettle();
    expect(find.text('Password must be at least 6 characters'), findsOneWidget);

    tester.view.physicalSize = const Size(800, 400);
    await tester.pumpAndSettle();

    expect(find.byType(BrandPanel), findsOneWidget);
    expect(find.text('Password must be at least 6 characters'), findsOneWidget);
    final current = tester.widget<TextField>(
      find.descendant(of: fields.at(0), matching: find.byType(TextField)),
    );
    expect(current.controller!.text, 'secret1');
    expect(tester.takeException(), isNull);
  });
}
