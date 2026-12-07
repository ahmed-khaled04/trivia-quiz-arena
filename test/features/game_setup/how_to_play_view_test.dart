import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:quiz_arena/core/game/game_config.dart';
import 'package:quiz_arena/core/game/scoring_rules.dart';
import 'package:quiz_arena/core/router/app_router.dart';
import 'package:quiz_arena/core/router/app_routes.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/data/models/game_mode.dart';
import 'package:quiz_arena/features/game_setup/views/game_setup_view.dart';
import 'package:quiz_arena/features/game_setup/views/how_to_play_view.dart';
import 'package:quiz_arena/features/game_setup/widgets/category_chip.dart';
import 'package:quiz_arena/features/game_setup/widgets/question_count_picker.dart';
import 'package:quiz_arena/features/home/views/home_view.dart';

import '../../helpers/test_app.dart';

void main() {
  testWidgets('direct guide route returns to setup for the requested mode', (
    tester,
  ) async {
    final router = createAppRouter(
      initialLocation: '${AppRoutes.howToPlay}?mode=customPack',
    );
    await _pumpApp(tester, router);
    expect(router.namedLocation(AppRoutes.howToPlayName), AppRoutes.howToPlay);
    expect(find.widgetWithText(AppBar, 'How to play'), findsOneWidget);
    expect(find.byType(HowToPlayView), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(HowToPlayView), findsNothing);
    expect(
      tester.widget<GameSetupView>(find.byType(GameSetupView)).mode,
      GameMode.customPack,
    );
  });

  testWidgets(
    'setup help preserves choices, player names, and app bar actions',
    (tester) async {
      setWindowSize(tester, const Size(1024, 960));
      final router = createAppRouter(initialLocation: AppRoutes.home);
      await _pumpApp(tester, router);
      await _tap(tester, find.text(GameMode.passAndPlay.label));

      final category = find.byType(CategoryChip).at(1);
      final hard = find.widgetWithText(ChoiceChip, Difficulty.hard.label);
      final count = find.byKey(QuestionCountPicker.quickPickKey(20));
      final players = find.byType(TextField);
      await _tap(tester, category);
      await _tap(tester, hard);
      await _tap(tester, count);
      await tester.enterText(players.at(0), 'Yousef');
      await tester.enterText(players.at(1), 'Saif');
      await tester.pumpAndSettle();

      final help = find.byTooltip('How to play');
      expect(help.hitTestable(), findsOneWidget);
      await _tap(tester, help);
      expect(find.byType(HowToPlayView), findsOneWidget);

      await _tap(tester, find.byType(BackButton));
      expect(find.byType(GameSetupView), findsOneWidget);
      expect(tester.widget<CategoryChip>(category).selected, isTrue);
      expect(tester.widget<ChoiceChip>(hard).selected, isTrue);
      expect(tester.widget<Slider>(find.byType(Slider)).value, 20);
      expect(
        tester
            .widgetList<TextField>(players)
            .map((field) => field.controller!.text),
        ['Yousef', 'Saif'],
      );

      await _tap(tester, find.byTooltip('Voice command'));
      expect(find.text('Listening…'), findsOneWidget);
      await _tap(tester, find.widgetWithText(TextButton, 'Close'));
      expect(find.byType(GameSetupView), findsOneWidget);
      expect(find.text('Listening…'), findsNothing);

      await _tap(tester, find.byType(BackButton));
      expect(find.byType(HomeView), findsOneWidget);
    },
  );

  testWidgets('the guide describes the available modes and setup limits', (
    tester,
  ) async {
    setWindowSize(tester, const Size(440, 950));
    await _pumpGuide(tester);
    expect(find.text('Game modes'), findsOneWidget);
    final modes = find.text(
      GameMode.values.map((mode) => mode.label).join(' · '),
    );
    expect(modes, findsOneWidget);

    final setup = find.textContaining(
      '${GameConfig.minQuestions}–${GameConfig.maxQuestions} questions',
    );
    await _scrollTo(tester, setup);
    for (final difficulty in Difficulty.values) {
      expect(tester.widget<Text>(setup).data, contains(difficulty.label));
    }
    expect(tester.widget<Text>(setup).data, contains('Any category'));
  });

  testWidgets(
    'the guide displays the scoring and timer values from the rules',
    (tester) async {
      const rules = ScoringRules();
      setWindowSize(tester, const Size(430, 740));
      await _pumpGuide(tester);

      final scoring = find.textContaining('${rules.basePoints} base points');
      await _scrollTo(tester, scoring);
      expect(
        tester.widget<Text>(scoring).data,
        contains('then apply the streak'),
      );
      await _scrollTo(
        tester,
        find.textContaining('${rules.maxTimeBonus} extra points'),
      );
      final streak = find.textContaining(
        '${rules.streakStepPercent} percentage points',
      );
      await _scrollTo(tester, streak);
      expect(
        tester.widget<Text>(streak).data,
        contains('${rules.maxMultiplierPercent}%'),
      );
      await _scrollTo(
        tester,
        find.text('A wrong answer or timeout resets your streak.'),
      );
      await _scrollTo(
        tester,
        find.textContaining('${rules.questionDuration.inSeconds} seconds'),
      );
    },
  );

  testWidgets('the guide explains lifelines, multiplayer, and pack rules', (
    tester,
  ) async {
    setWindowSize(tester, const Size(390, 740));
    await _pumpGuide(tester);
    for (final detail in [
      '50/50 removes two wrong answers',
      'Skip ends the question for 0 points and keeps your streak',
      'each lifeline once per player',
      '${GameConfig.minPlayers}–${GameConfig.maxPlayers} players',
      'answers the same set of questions',
      'same highest score share the win',
      'start a local round using the solo rules',
      'Sending challenges to friends is planned for a later milestone',
      'My packs or Shared packs',
      'at least ${GameConfig.minQuestions} questions',
    ]) {
      await _scrollTo(tester, find.textContaining(detail));
    }
    expect(
      find.textContaining('up to ${GameConfig.maxQuestions} questions'),
      findsOneWidget,
    );
  });

  for (final (mode, brightness) in [
    (ThemeMode.light, Brightness.light),
    (ThemeMode.dark, Brightness.dark),
  ]) {
    for (final size in [
      const Size(320, 480),
      const Size(800, 1024),
      const Size(1024, 768),
      const Size(640, 240),
    ]) {
      testWidgets('the guide scrolls at $size in ${mode.name} mode', (
        tester,
      ) async {
        setWindowSize(tester, size);
        tester.platformDispatcher.textScaleFactorTestValue = 1.4;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _pumpGuide(tester, themeMode: mode);

        final end = find.textContaining('from the pack in order');
        await _scrollTo(tester, end);
        final list = find.byType(ListView);
        expect(Theme.of(tester.element(end)).brightness, brightness);
        expect(tester.getSize(list).width, lessThanOrEqualTo(600));
        expect(tester.getCenter(list).dx, size.width / 2);
        expect(tester.takeException(), isNull);
      });
    }
  }
}

Future<void> _pumpGuide(
  WidgetTester tester, {
  ThemeMode themeMode = ThemeMode.light,
}) => _pumpApp(
  tester,
  createAppRouter(initialLocation: AppRoutes.howToPlay),
  themeMode: themeMode,
);

Future<void> _pumpApp(
  WidgetTester tester,
  GoRouter router, {
  ThemeMode themeMode = ThemeMode.light,
}) async {
  addTearDown(router.dispose);
  final settings = await testSettingsRepository();
  await settings.saveThemeMode(themeMode);
  await tester.pumpWidget(buildTestApp(settings, router: router));
  // Setup can still be loading underneath the guide with its ticker muted.
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  final scrollable = find.descendant(
    of: find.byType(HowToPlayView),
    matching: find.byType(Scrollable),
  );
  await tester.scrollUntilVisible(finder, 130, scrollable: scrollable);
  await tester.pumpAndSettle();
  expect(finder.hitTestable(), findsOneWidget);
}
