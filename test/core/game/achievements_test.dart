import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/game/achievements.dart';
import 'package:quiz_arena/data/models/answer_record.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/data/models/game_mode.dart';
import 'package:quiz_arena/data/models/match_result.dart';
import 'package:quiz_arena/data/models/question.dart';

const _question = Question(
  id: 'q',
  category: 'Science',
  difficulty: Difficulty.easy,
  text: 'Q?',
  correctAnswer: 'a',
  incorrectAnswers: ['b', 'c', 'd'],
);

const _categories = ['Science', 'History', 'Sports'];

var _nextId = 0;

/// A match whose answers follow [pattern]: c = correct, w = wrong,
/// s = skipped, t = timed out.
MatchResult _match(
  String pattern, {
  GameMode mode = GameMode.solo,
  String category = 'Science',
}) => MatchResult(
  id: 'm${_nextId++}',
  mode: mode,
  category: category,
  difficulty: Difficulty.easy,
  playedAt: DateTime(2026, 12, 1),
  totalScore: 0,
  answers: [
    for (final step in pattern.split(''))
      AnswerRecord(
        question: _question,
        chosenAnswer: switch (step) {
          'c' => 'a',
          'w' => 'b',
          _ => null,
        },
        isCorrect: step == 'c',
        timeTaken: const Duration(seconds: 5),
        pointsEarned: step == 'c' ? 100 : 0,
        skipped: step == 's',
      ),
  ],
);

AchievementStats _stats(
  List<MatchResult> history, {
  int gamesPlayed = 0,
  Iterable<String> categories = _categories,
}) => AchievementStats.fromHistory(
  history,
  gamesPlayed: gamesPlayed,
  categoryNames: categories,
);

List<String> _unlockedIds(AchievementStats stats) =>
    unlockedAchievements(stats).map((a) => a.id).toList();

void main() {
  group('Achievements.all', () {
    test('has the five badges with unique ids', () {
      final ids = Achievements.all.map((a) => a.id).toList();

      expect(ids, [
        'first_win',
        'streak_5',
        'perfect_game',
        'games_25',
        'all_categories',
      ]);
      expect(ids.toSet().length, ids.length);
      for (final achievement in Achievements.all) {
        expect(achievement.title, isNotEmpty);
        expect(achievement.goal, isNotEmpty);
      }
    });

    test('a new player has earned nothing', () {
      final stats = _stats(const []);

      expect(unlockedAchievements(stats), isEmpty);
      expect(Achievements.dedicated.current(stats), 0);
      expect(Achievements.explorer.target(stats), 3);
    });
  });

  group('first win', () {
    test('half of the answers right counts as a win', () {
      expect(AchievementStats.isWin(_match('ccww')), isTrue);
      expect(_unlockedIds(_stats([_match('ccww')])), contains('first_win'));
    });

    test('fewer than half right is not a win', () {
      expect(AchievementStats.isWin(_match('cwww')), isFalse);
      expect(AchievementStats.isWin(_match('ctss')), isFalse);
      expect(
        _unlockedIds(_stats([_match('cwww')])),
        isNot(contains('first_win')),
      );
    });

    test('pass-and-play and empty games never count', () {
      expect(
        AchievementStats.isWin(_match('cccc', mode: GameMode.passAndPlay)),
        isFalse,
      );
      expect(AchievementStats.isWin(_match('')), isFalse);
    });

    test('challenge and custom pack wins count', () {
      final stats = _stats([
        _match('ccw', mode: GameMode.challenge),
        _match('cc', mode: GameMode.customPack, category: 'My pack'),
      ]);

      expect(stats.wins, 2);
    });
  });

  group('5-answer streak', () {
    test('five correct answers in a row unlock it', () {
      final stats = _stats([_match('wccccc')]);

      expect(stats.bestAnswerStreak, 5);
      expect(_unlockedIds(stats), contains('streak_5'));
    });

    test('a wrong or timed-out answer breaks the run', () {
      expect(AchievementStats.longestAnswerStreak(_match('ccccwcccc')), 4);
      expect(AchievementStats.longestAnswerStreak(_match('cccctcccc')), 4);
    });

    test('a skip keeps the run going, like in the game', () {
      expect(AchievementStats.longestAnswerStreak(_match('ccsccc')), 5);
    });

    test('runs do not carry over between games', () {
      final stats = _stats([_match('ccc'), _match('ccc')]);

      expect(stats.bestAnswerStreak, 3);
      expect(Achievements.onFire.current(stats), 3);
      expect(_unlockedIds(stats), isNot(contains('streak_5')));
    });
  });

  group('perfect game', () {
    test('every answer right unlocks it', () {
      final stats = _stats([_match('cwc'), _match('ccc')]);

      expect(stats.perfectGames, 1);
      expect(_unlockedIds(stats), contains('perfect_game'));
    });

    test('a skipped question is not perfect', () {
      expect(AchievementStats.isPerfect(_match('ccs')), isFalse);
      expect(AchievementStats.isPerfect(_match('')), isFalse);
    });
  });

  group('25 games played', () {
    test('uses the lifetime count when it is larger than the history', () {
      final stats = _stats([_match('w')], gamesPlayed: 25);

      expect(stats.gamesPlayed, 25);
      expect(_unlockedIds(stats), contains('games_25'));
    });

    test('uses the history length when it is larger', () {
      final stats = _stats([for (var i = 0; i < 3; i++) _match('w')]);

      expect(stats.gamesPlayed, 3);
    });

    test('24 games show progress but stay locked', () {
      final stats = _stats(const [], gamesPlayed: 24);

      expect(Achievements.dedicated.current(stats), 24);
      expect(Achievements.dedicated.target(stats), 25);
      expect(Achievements.dedicated.isUnlocked(stats), isFalse);
    });

    test('progress never goes above the target', () {
      final stats = _stats(const [], gamesPlayed: 42);

      expect(Achievements.dedicated.current(stats), 25);
    });
  });

  group('every category played', () {
    test('needs a game in each category', () {
      final twoOfThree = _stats([
        _match('w', category: 'Science'),
        _match('w', category: 'History'),
        _match('w', category: 'Science'),
      ]);
      expect(Achievements.explorer.current(twoOfThree), 2);
      expect(_unlockedIds(twoOfThree), isNot(contains('all_categories')));

      final all = _stats([
        for (final category in _categories) _match('w', category: category),
      ]);
      expect(_unlockedIds(all), contains('all_categories'));
    });

    test('custom packs and unknown categories do not count', () {
      final stats = _stats([
        _match('c', category: 'Science'),
        _match('c', category: 'History'),
        _match('c', mode: GameMode.customPack, category: 'Sports'),
        _match('c', category: 'Cooking'),
      ]);

      expect(stats.categoriesPlayed, {'Science', 'History'});
      expect(_unlockedIds(stats), isNot(contains('all_categories')));
    });

    test('stays locked when there are no categories to play', () {
      final stats = _stats([_match('c')], categories: const []);

      expect(Achievements.explorer.target(stats), 0);
      expect(Achievements.explorer.isUnlocked(stats), isFalse);
    });
  });

  test('unlockedAchievements keeps the page order', () {
    final stats = _stats([
      for (final category in _categories) _match('ccccc', category: category),
    ], gamesPlayed: 30);

    expect(_unlockedIds(stats), [
      'first_win',
      'streak_5',
      'perfect_game',
      'games_25',
      'all_categories',
    ]);
  });
}
