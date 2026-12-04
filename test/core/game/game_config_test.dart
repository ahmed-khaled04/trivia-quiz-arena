import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/game/game_config.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/data/models/game_mode.dart';

GameConfig cfg({
  GameMode mode = GameMode.solo,
  int count = 10,
  List<String> players = const ['You'],
}) => GameConfig(
  mode: mode,
  categoryName: 'Any',
  difficulty: Difficulty.easy,
  questionCount: count,
  playerNames: players,
);

void main() {
  test('constants match the spec', () {
    expect(GameConfig.minQuestions, 5);
    expect(GameConfig.maxQuestions, 50);
    expect(GameConfig.minPlayers, 2);
    expect(GameConfig.maxPlayers, 4);
  });

  test('default solo config is valid', () {
    final c = cfg();
    expect(c.validationError, isNull);
    expect(c.isValid, isTrue);
  });

  group('question count', () {
    test('boundaries 5 and 50 are valid', () {
      expect(cfg(count: 5).isValid, isTrue);
      expect(cfg(count: 50).isValid, isTrue);
    });
    test('4, 51, 0 and negative are invalid', () {
      for (final n in [4, 51, 0, -1]) {
        final c = cfg(count: n);
        expect(c.isValid, isFalse, reason: '$n');
        expect(c.validationError, isNotNull);
      }
    });
  });

  group('player names', () {
    test('empty or blank names are invalid', () {
      for (final n in ['', '   ']) {
        expect(cfg(players: [n]).isValid, isFalse, reason: "'$n'");
      }
      expect(
        cfg(mode: GameMode.passAndPlay, players: ['Sara', ' ']).isValid,
        isFalse,
      );
    });
    test('duplicates are detected case-insensitively and trimmed', () {
      expect(
        cfg(mode: GameMode.passAndPlay, players: [' Sara', 'sara']).isValid,
        isFalse,
      );
      expect(
        cfg(mode: GameMode.passAndPlay, players: ['Sara', 'SARA ']).isValid,
        isFalse,
      );
    });
    test('distinct names are valid', () {
      expect(
        cfg(mode: GameMode.passAndPlay, players: ['Sara', 'Sam']).isValid,
        isTrue,
      );
    });
  });

  group('player count', () {
    test('pass-and-play accepts 2 to 4 players', () {
      for (final names in [
        ['A', 'B'],
        ['A', 'B', 'C'],
        ['A', 'B', 'C', 'D'],
      ]) {
        expect(
          cfg(mode: GameMode.passAndPlay, players: names).validationError,
          isNull,
        );
      }
    });
    test('pass-and-play rejects 1 and 5 players', () {
      expect(cfg(mode: GameMode.passAndPlay, players: ['A']).isValid, isFalse);
      expect(
        cfg(
          mode: GameMode.passAndPlay,
          players: ['A', 'B', 'C', 'D', 'E'],
        ).isValid,
        isFalse,
      );
    });
    test('other modes require exactly one player', () {
      for (final m in [
        GameMode.solo,
        GameMode.challenge,
        GameMode.customPack,
      ]) {
        expect(cfg(mode: m).isValid, isTrue, reason: '$m');
        expect(
          cfg(mode: m, players: ['A', 'B']).isValid,
          isFalse,
          reason: '$m',
        );
      }
    });
  });
}
