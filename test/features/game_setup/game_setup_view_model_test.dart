import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/game/game_config.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/data/models/game_mode.dart';
import 'package:quiz_arena/features/game_setup/view_models/game_setup_view_model.dart';

import 'setup_fakes.dart';

GameSetupViewModel _vm(
  GameMode mode, {
  FakeQuizRepository? quiz,
  FakePackRepository? packs,
}) => GameSetupViewModel(
  mode: mode,
  quizRepository: quiz ?? FakeQuizRepository(),
  packRepository: packs ?? FakePackRepository(),
);

void main() {
  group('loading', () {
    test('loads categories with a loading state', () async {
      final vm = _vm(GameMode.solo);
      addTearDown(vm.dispose);

      final future = vm.load();
      expect(vm.isLoading, isTrue);
      await future;

      expect(vm.isLoading, isFalse);
      expect(vm.loadError, isNull);
      expect(vm.categories, testCategories);
      expect(vm.selectedCategory, isNull);
    });

    test('reports a load error and recovers on retry', () async {
      final quiz = FakeQuizRepository(fail: true);
      final vm = _vm(GameMode.solo, quiz: quiz);
      addTearDown(vm.dispose);

      await vm.load();
      expect(vm.loadError, isNotNull);
      expect(vm.categories, isEmpty);

      quiz.fail = false;
      await vm.retry();
      expect(vm.loadError, isNull);
      expect(vm.categories, hasLength(3));
    });

    test('concurrent loads share one request', () async {
      final quiz = FakeQuizRepository();
      final vm = _vm(GameMode.solo, quiz: quiz);
      addTearDown(vm.dispose);

      await Future.wait([vm.load(), vm.retry()]);
      expect(quiz.categoryCalls, 1);
    });

    test('custom-pack mode loads my packs and shared packs', () async {
      final vm = _vm(GameMode.customPack);
      addTearDown(vm.dispose);

      await vm.load();
      expect(vm.myPacks.single.id, 'mine');
      expect(vm.sharedPacks.single.id, 'shared');
      expect(vm.selectedPack, isNull);
    });
  });

  group('defaults and selections', () {
    test('defaults: any category, medium, 10 questions, 2 players', () {
      final vm = _vm(GameMode.passAndPlay);
      addTearDown(vm.dispose);

      expect(vm.selectedCategory, isNull);
      expect(vm.difficulty, Difficulty.medium);
      expect(vm.questionCount, 10);
      expect(vm.playerNames, ['Player 1', 'Player 2']);
      expect(vm.validationError, isNull);
    });

    test('question count is clamped to the GameConfig limits', () {
      final vm = _vm(GameMode.solo);
      addTearDown(vm.dispose);

      vm.setQuestionCount(2);
      expect(vm.questionCount, GameConfig.minQuestions);
      vm.setQuestionCount(99);
      expect(vm.questionCount, GameConfig.maxQuestions);
    });
  });

  group('players', () {
    test('can add up to 4 and remove down to 2', () {
      final vm = _vm(GameMode.passAndPlay);
      addTearDown(vm.dispose);

      expect(vm.canRemovePlayer, isFalse);
      expect(vm.removePlayer(0), isFalse);

      expect(vm.addPlayer(), 'Player 3');
      expect(vm.addPlayer(), 'Player 4');
      expect(vm.canAddPlayer, isFalse);
      expect(vm.addPlayer(), isNull);
      expect(vm.playerCount, GameConfig.maxPlayers);

      expect(vm.removePlayer(1), isTrue);
      expect(vm.playerNames, ['Player 1', 'Player 3', 'Player 4']);
      expect(vm.removePlayer(0), isTrue);
      expect(vm.removePlayer(0), isFalse);
      expect(vm.playerCount, GameConfig.minPlayers);
    });

    test('added default names do not clash with existing ones', () {
      final vm = _vm(GameMode.passAndPlay)..setPlayerName(0, 'player 3');
      addTearDown(vm.dispose);

      expect(vm.addPlayer(), 'Player 4');
    });

    test('flags empty and case-insensitive duplicate names', () {
      final vm = _vm(GameMode.passAndPlay);
      addTearDown(vm.dispose);

      vm.setPlayerName(0, '  ');
      expect(vm.playerNameError(0), isNotNull);
      expect(vm.validationError, 'Player names cannot be empty.');

      vm.setPlayerName(0, 'Sara');
      vm.setPlayerName(1, ' sara ');
      expect(vm.playerNameError(0), isNull);
      expect(vm.playerNameError(1), 'Name already used');
      // The rule itself comes from GameConfig.
      expect(vm.validationError, 'Player names must be different.');

      vm.setPlayerName(1, 'Omar');
      expect(vm.validationError, isNull);
    });
  });

  group('custom pack', () {
    test('requires a pack', () async {
      final vm = _vm(GameMode.customPack);
      addTearDown(vm.dispose);
      await vm.load();

      expect(vm.validationError, contains('Pick a question pack'));
      vm.selectPack(vm.myPacks.first);
      expect(vm.validationError, isNull);
    });

    test('rejects packs with fewer than 5 questions', () async {
      final vm = _vm(
        GameMode.customPack,
        packs: FakePackRepository(mine: [testPack('tiny', 3)]),
      );
      addTearDown(vm.dispose);
      await vm.load();

      vm.selectPack(vm.myPacks.first);
      expect(vm.validationError, contains('only 3 questions'));
    });

    test('uses the pack size (clamped) and converts its questions', () async {
      final vm = _vm(
        GameMode.customPack,
        packs: FakePackRepository(mine: [testPack('big', 60)]),
      );
      addTearDown(vm.dispose);
      await vm.load();
      vm
        ..selectPack(vm.myPacks.first)
        ..setDifficulty(Difficulty.hard);

      final config = vm.buildConfig(const []);
      expect(config.mode, GameMode.customPack);
      expect(config.categoryId, isNull);
      expect(config.categoryName, 'Pack big');
      expect(config.questionCount, GameConfig.maxQuestions);
      expect(config.playerNames, [GameSetupViewModel.singlePlayerName]);

      final questions = vm.buildPackQuestions();
      expect(questions, hasLength(GameConfig.maxQuestions));
      expect(questions.first.id, 'big-q0');
      expect(questions.first.category, 'Pack big');
      // Packs ignore the difficulty picker (hidden in this mode).
      expect(config.difficulty, Difficulty.medium);
      expect(questions.first.difficulty, Difficulty.medium);
    });
  });

  group('challenge', () {
    test('requires a valid friend nickname', () {
      final vm = _vm(GameMode.challenge);
      addTearDown(vm.dispose);

      expect(vm.validationError, contains("friend's nickname"));
      expect(vm.friendNicknameError, isNull);

      vm.setFriendNickname('ab');
      expect(vm.friendNicknameError, isNotNull);
      expect(vm.validationError, vm.friendNicknameError);

      vm.setFriendNickname('bad name!');
      expect(vm.validationError, 'Use only letters, digits and _');

      vm.setFriendNickname('WiseOwl');
      expect(vm.friendNicknameError, isNull);
      expect(vm.validationError, isNull);
    });
  });

  group('buildConfig', () {
    test('solo with a category, difficulty and count', () async {
      final vm = _vm(GameMode.solo);
      addTearDown(vm.dispose);
      await vm.load();
      vm
        ..selectCategory(testCategories[1])
        ..setDifficulty(Difficulty.easy)
        ..setQuestionCount(20);

      final config = vm.buildConfig(const ['ignored', 'names']);
      expect(config.mode, GameMode.solo);
      expect(config.categoryId, 22);
      expect(config.categoryName, 'Geography');
      expect(config.difficulty, Difficulty.easy);
      expect(config.questionCount, 20);
      expect(config.playerNames, [GameSetupViewModel.singlePlayerName]);
      expect(config.isValid, isTrue);
    });

    test('any category has a null id', () {
      final vm = _vm(GameMode.challenge);
      addTearDown(vm.dispose);

      final config = vm.buildConfig(const []);
      expect(config.categoryId, isNull);
      expect(config.categoryName, GameSetupViewModel.anyCategoryName);
      expect(config.mode, GameMode.challenge);
    });

    test('pass-and-play uses the trimmed names in order', () {
      final vm = _vm(GameMode.passAndPlay);
      addTearDown(vm.dispose);

      final config = vm.buildConfig(const [' Sara ', 'Omar', 'Lina']);
      expect(config.mode, GameMode.passAndPlay);
      expect(config.playerNames, ['Sara', 'Omar', 'Lina']);
      expect(config.questionCount, 10);
      expect(config.isValid, isTrue);
    });
  });
}
