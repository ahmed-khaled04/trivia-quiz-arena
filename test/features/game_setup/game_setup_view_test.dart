import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/core/router/app_routes.dart';
import 'package:quiz_arena/core/theme/app_theme.dart';
import 'package:quiz_arena/core/widgets/voice_command_button.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/data/models/game_mode.dart';
import 'package:quiz_arena/data/remote/api_exception.dart';
import 'package:quiz_arena/data/repositories/pack_repository.dart';
import 'package:quiz_arena/data/repositories/quiz_repository.dart';
import 'package:quiz_arena/data/repositories/settings_repository.dart';
import 'package:quiz_arena/features/game/view_models/game_view_model.dart';
import 'package:quiz_arena/features/game_setup/views/game_setup_view.dart';
import 'package:quiz_arena/features/game_setup/widgets/category_chip.dart';
import 'package:quiz_arena/features/game_setup/widgets/question_count_picker.dart';
import 'package:quiz_arena/features/game_setup/widgets/pack_tile.dart';

import '../../helpers/test_app.dart';
import 'setup_fakes.dart';

/// The setup screen on its own route, with fake repositories and a fake
/// GameViewModel; `/game` shows a marker text.
Widget _app(
  GameMode mode,
  FakeGameViewModel game, {
  FakeQuizRepository? quiz,
  FakePackRepository? packs,
}) {
  final router = GoRouter(
    initialLocation: AppRoutes.setupFor(mode),
    routes: [
      GoRoute(
        path: AppRoutes.setup,
        builder: (_, state) => GameSetupView(
          mode: GameMode.fromName(
            state.uri.queryParameters[AppRoutes.modeParam],
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.game,
        builder: (_, _) => const Scaffold(body: Text('GAME SCREEN')),
      ),
    ],
  );
  addTearDown(router.dispose);
  return MultiProvider(
    providers: [
      Provider<QuizRepository>.value(value: quiz ?? FakeQuizRepository()),
      Provider<PackRepository>.value(value: packs ?? FakePackRepository()),
      Provider<SettingsRepository>.value(value: FakeSettingsRepository()),
      ChangeNotifierProvider<GameViewModel>.value(value: game),
    ],
    child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
  );
}

final _fields = find.byType(TextField);
final _start = find.widgetWithText(FilledButton, 'Start game');

String _fieldText(WidgetTester tester, int index) =>
    tester.widget<TextField>(_fields.at(index)).controller!.text;

bool _startEnabled(WidgetTester tester) =>
    tester.widget<FilledButton>(_start).onPressed != null;

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.pumpAndSettle();
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('app bar title follows the mode', (tester) async {
    for (final (mode, title) in [
      (GameMode.solo, 'Solo game'),
      (GameMode.passAndPlay, 'Pass & Play'),
      (GameMode.challenge, 'Challenge a friend'),
      (GameMode.customPack, 'Custom pack'),
    ]) {
      await tester.pumpWidget(_app(mode, FakeGameViewModel()));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: find.byType(AppBar), matching: find.text(title)),
        findsOneWidget,
      );
    }
  });

  testWidgets('solo shows categories after loading', (tester) async {
    setWindowSize(tester, const Size(390, 844));
    await tester.pumpWidget(_app(GameMode.solo, FakeGameViewModel()));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();

    expect(find.byType(CategoryChip), findsNWidgets(4));
    expect(find.text('Any category'), findsOneWidget);
    expect(find.text('Geography'), findsOneWidget);
    // API prefixes are dropped on the tile.
    expect(find.text('Computers'), findsOneWidget);
    // Compact: the whole category section fits in about a third of the
    // screen.
    final chips = find.byType(CategoryChip);
    final top = tester.getTopLeft(chips.first).dy;
    final bottom = tester.getBottomLeft(chips.last).dy;
    expect(bottom - top, lessThan(844 / 3));
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('a category load error offers a retry', (tester) async {
    final quiz = FakeQuizRepository(fail: true);
    await tester.pumpWidget(
      _app(GameMode.solo, FakeGameViewModel(), quiz: quiz),
    );
    await tester.pumpAndSettle();

    expect(find.text("Couldn't load categories. Please try again."), findsOne);
    quiz.fail = false;
    await _tap(tester, find.text('Try again'));
    expect(find.text('Geography'), findsOneWidget);
  });

  testWidgets('a category load error shows the reason from the API', (
    tester,
  ) async {
    final quiz = FakeQuizRepository(fail: true)
      ..error = const RateLimitException();
    await tester.pumpWidget(
      _app(GameMode.solo, FakeGameViewModel(), quiz: quiz),
    );
    await tester.pumpAndSettle();

    expect(find.text(const RateLimitException().message), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('solo Start keeps the chosen config after the voice sheet', (
    tester,
  ) async {
    setWindowSize(tester, const Size(390, 844));
    final game = FakeGameViewModel();
    await tester.pumpWidget(_app(GameMode.solo, game));
    await tester.pumpAndSettle();

    await _tap(tester, find.text('Geography'));
    await _tap(tester, find.widgetWithText(ChoiceChip, 'Hard'));
    await _tap(tester, find.byKey(QuestionCountPicker.quickPickKey(20)));

    final mic = find.descendant(
      of: find.byType(AppBar),
      matching: find.byType(VoiceCommandButton),
    );
    await tester.tap(mic);
    await tester.pumpAndSettle();
    expect(find.text('Listening…'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Close'));
    await tester.pumpAndSettle();
    expect(find.text('Listening…'), findsNothing);
    expect(find.byType(GameSetupView), findsOneWidget);
    expect(game.startedConfigs, isEmpty);

    await tester.tap(_start);
    await tester.pump();
    // Spinner in the button while the game loads.
    expect(
      find.descendant(
        of: _start,
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );
    await tester.pumpAndSettle();

    final config = game.startedConfigs.single;
    expect(config.mode, GameMode.solo);
    expect(config.categoryId, 22);
    expect(config.categoryName, 'Geography');
    expect(config.difficulty, Difficulty.hard);
    expect(config.questionCount, 20);
    expect(find.text('GAME SCREEN'), findsOneWidget);
  });

  testWidgets('the slider moves the count in steps of 5', (tester) async {
    setWindowSize(tester, const Size(390, 844));
    final game = FakeGameViewModel();
    await tester.pumpWidget(_app(GameMode.solo, game));
    await tester.pumpAndSettle();

    final slider = tester.widget<Slider>(find.byType(Slider));
    expect(slider.min, 5);
    expect(slider.max, 50);
    // 9 divisions → only 5, 10, 15 … 50 can be chosen.
    expect(slider.divisions, 9);

    // Dragging to the far right lands on 50.
    await tester.drag(find.byType(Slider), const Offset(1000, 0));
    await tester.pumpAndSettle();

    await tester.tap(_start);
    await tester.pumpAndSettle();
    expect(game.startedConfigs.single.questionCount, 50);
  });

  testWidgets('a failed start shows the error in a SnackBar', (tester) async {
    final game = FakeGameViewModel()..succeed = false;
    await tester.pumpWidget(_app(GameMode.solo, game));
    await tester.pumpAndSettle();

    await tester.tap(_start);
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('No questions found.'), findsOneWidget);
    expect(find.text('GAME SCREEN'), findsNothing);
  });

  group('pass and play', () {
    testWidgets('shows 2 name fields and can add up to 4', (tester) async {
      setWindowSize(tester, const Size(390, 844));
      await tester.pumpWidget(_app(GameMode.passAndPlay, FakeGameViewModel()));
      await tester.pumpAndSettle();

      expect(_fields, findsNWidgets(2));
      await _tap(tester, find.text('Add player'));
      await _tap(tester, find.text('Add player'));
      expect(_fields, findsNWidgets(4));
      expect(find.text('Add player'), findsNothing);

      await _tap(tester, find.byTooltip('Remove player 2'));
      expect(_fields, findsNWidgets(3));
      expect(_fieldText(tester, 1), 'Player 3');
    });

    testWidgets('a duplicate name shows an error and does not start', (
      tester,
    ) async {
      setWindowSize(tester, const Size(390, 844));
      final game = FakeGameViewModel();
      await tester.pumpWidget(_app(GameMode.passAndPlay, game));
      await tester.pumpAndSettle();

      await tester.enterText(_fields.at(0), 'Sara');
      await tester.enterText(_fields.at(1), 'SARA');
      await tester.pumpAndSettle();

      expect(find.text('Name already used'), findsOneWidget);
      expect(find.text('Player names must be different.'), findsOneWidget);
      expect(_startEnabled(tester), isFalse);
      await tester.tap(_start);
      await tester.pumpAndSettle();
      expect(game.startedConfigs, isEmpty);

      await tester.enterText(_fields.at(1), 'Omar');
      await tester.pumpAndSettle();
      expect(find.text('Name already used'), findsNothing);
      await tester.tap(_start);
      await tester.pumpAndSettle();
      expect(game.startedConfigs.single.playerNames, ['Sara', 'Omar']);
    });

    testWidgets('typed names survive a rotation', (tester) async {
      setWindowSize(tester, const Size(360, 640));
      await tester.pumpWidget(_app(GameMode.passAndPlay, FakeGameViewModel()));
      await tester.pumpAndSettle();

      await _tap(tester, find.text('Add player'));
      await tester.enterText(_fields.at(0), 'Sara');
      await tester.enterText(_fields.at(2), 'Lina');
      // Let the focused field finish scrolling itself into view.
      await tester.pumpAndSettle();
      await _tap(tester, find.widgetWithText(ChoiceChip, 'Easy'));

      setWindowSize(tester, const Size(640, 360));
      await tester.pumpAndSettle();
      expect(_fields, findsNWidgets(3));
      expect(_fieldText(tester, 0), 'Sara');
      expect(_fieldText(tester, 1), 'Player 2');
      expect(_fieldText(tester, 2), 'Lina');
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Easy'))
            .selected,
        isTrue,
      );

      setWindowSize(tester, const Size(360, 640));
      await tester.pumpAndSettle();
      expect(_fieldText(tester, 0), 'Sara');
      expect(_fieldText(tester, 2), 'Lina');
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('challenge validates the friend nickname', (tester) async {
    final game = FakeGameViewModel();
    await tester.pumpWidget(_app(GameMode.challenge, game));
    await tester.pumpAndSettle();

    expect(_startEnabled(tester), isFalse);
    await tester.enterText(_fields, 'ab');
    await tester.pumpAndSettle();
    expect(find.text('Nickname must be 3-15 characters'), findsWidgets);
    expect(_startEnabled(tester), isFalse);

    await tester.enterText(_fields, 'WiseOwl');
    await tester.pumpAndSettle();
    expect(_startEnabled(tester), isTrue);
    await tester.tap(_start);
    await tester.pumpAndSettle();
    expect(game.startedConfigs.single.mode, GameMode.challenge);
  });

  group('custom pack', () {
    testWidgets('lists packs and starts with the pack questions', (
      tester,
    ) async {
      setWindowSize(tester, const Size(390, 844));
      final game = FakeGameViewModel();
      await tester.pumpWidget(_app(GameMode.customPack, game));
      await tester.pumpAndSettle();

      expect(find.byType(PackTile), findsNWidgets(2));
      expect(find.text('My packs'), findsOneWidget);
      expect(find.text('Shared packs'), findsOneWidget);
      expect(find.text('6 questions'), findsOneWidget);
      expect(find.text('WiseOwl'), findsOneWidget);
      expect(find.byType(Slider), findsNothing);
      // Packs have no difficulty, so the picker is hidden.
      expect(find.widgetWithText(ChoiceChip, 'Hard'), findsNothing);
      expect(_startEnabled(tester), isFalse);

      await _tap(tester, find.text('Pack mine'));
      await tester.tap(_start);
      await tester.pumpAndSettle();

      final config = game.startedConfigs.single;
      expect(config.mode, GameMode.customPack);
      expect(config.categoryName, 'Pack mine');
      expect(config.questionCount, 6);
      expect(game.startedQuestions, hasLength(6));
      expect(game.startedQuestions!.first.id, 'mine-q0');
      expect(find.text('GAME SCREEN'), findsOneWidget);
    });

    testWidgets('explains why a small pack cannot be played', (tester) async {
      final packs = FakePackRepository(mine: [testPack('tiny', 3)], shared: []);
      await tester.pumpWidget(
        _app(GameMode.customPack, FakeGameViewModel(), packs: packs),
      );
      await tester.pumpAndSettle();

      await _tap(tester, find.text('Pack tiny'));
      expect(find.textContaining('only 3 questions'), findsOneWidget);
      expect(_startEnabled(tester), isFalse);
    });

    testWidgets('shows an empty state without packs', (tester) async {
      final packs = FakePackRepository(mine: [], shared: []);
      await tester.pumpWidget(
        _app(GameMode.customPack, FakeGameViewModel(), packs: packs),
      );
      await tester.pumpAndSettle();

      expect(find.text('No packs yet'), findsOneWidget);
    });
  });

  for (final size in const [
    Size(360, 640),
    Size(640, 360),
    Size(800, 400),
    Size(1024, 768),
  ]) {
    for (final mode in GameMode.values) {
      testWidgets('no overflow in ${mode.name} at $size', (tester) async {
        setWindowSize(tester, size);
        await tester.pumpWidget(_app(mode, FakeGameViewModel()));
        await tester.pumpAndSettle();

        if (mode == GameMode.passAndPlay) {
          await _tap(tester, find.text('Add player'));
          await _tap(tester, find.text('Add player'));
          // Long name and an error message under a field.
          await tester.enterText(_fields.at(0), 'AVeryLongNameXX');
          await tester.enterText(_fields.at(1), 'averylongnamexx');
          await tester.pumpAndSettle();
        }
        expect(tester.takeException(), isNull);
        expect(_start, findsOneWidget);
        expect(find.byType(VoiceCommandButton).hitTestable(), findsOneWidget);
      });
    }
  }
}
