import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/theme/app_theme.dart';
import 'package:quiz_arena/core/widgets/voice_command_button.dart';

import '../../helpers/test_app.dart';

void main() {
  testWidgets('renders a microphone button with an accessible tooltip', (
    tester,
  ) async {
    await _pumpButton(tester);

    expect(find.byIcon(Icons.mic_none_rounded), findsOneWidget);
    expect(find.byTooltip('Voice command'), findsOneWidget);
    expect(
      tester.getSemantics(find.byType(IconButton)).getSemanticsData().tooltip,
      'Voice command',
    );
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets('opens the listening sheet and dismisses it with Close', (
    tester,
  ) async {
    await _pumpButton(tester);
    await tester.tap(find.byTooltip('Voice command'));
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.byIcon(Icons.mic_rounded), findsOneWidget);
    expect(find.text('Listening…'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Close'));
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byTooltip('Voice command').hitTestable(), findsOneWidget);
  });

  for (final (mode, brightness) in [
    (ThemeMode.light, Brightness.light),
    (ThemeMode.dark, Brightness.dark),
  ]) {
    for (final (layout, size, sheetWidth) in [
      ('compact', const Size(320, 640), 320.0),
      ('wide', const Size(1024, 600), 640.0),
      ('short landscape', const Size(640, 240), 640.0),
    ]) {
      testWidgets('listening sheet fits $layout in ${mode.name} mode', (
        tester,
      ) async {
        await _pumpButton(tester, size: size, themeMode: mode);
        await tester.tap(find.byTooltip('Voice command'));
        await tester.pumpAndSettle();

        final listening = find.text('Listening…');
        final close = find.widgetWithText(TextButton, 'Close');
        final content = find.byType(SingleChildScrollView);
        final theme = Theme.of(tester.element(listening));
        expect(theme.useMaterial3, isTrue);
        expect(theme.brightness, brightness);
        expect(
          tester.widget<Icon>(find.byIcon(Icons.mic_rounded)).color,
          theme.colorScheme.primary,
        );
        expect(tester.getSize(content).width, sheetWidth);
        expect(tester.getCenter(content).dx, size.width / 2);
        expect(listening.hitTestable(), findsOneWidget);
        expect(close.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}

Future<void> _pumpButton(
  WidgetTester tester, {
  Size size = const Size(400, 800),
  ThemeMode themeMode = ThemeMode.light,
}) async {
  setWindowSize(tester, size);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      home: const Scaffold(body: Center(child: VoiceCommandButton())),
    ),
  );
}
