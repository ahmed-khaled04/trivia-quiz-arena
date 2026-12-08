// Achievement rules: which badges a player has earned from their stats.
//
// Pure Dart (no Flutter), like the rest of `core/game`, so the rules are easy
// to unit test. The Achievements page maps each badge id to an icon.

import '../../data/models/game_mode.dart';
import '../../data/models/match_result.dart';

/// The numbers the achievement rules look at.
class AchievementStats {
  const AchievementStats({
    this.gamesPlayed = 0,
    this.wins = 0,
    this.bestAnswerStreak = 0,
    this.perfectGames = 0,
    this.categoriesPlayed = const {},
    this.totalCategories = 0,
  });

  /// Builds the stats from the player's match [history].
  ///
  /// [gamesPlayed] is the player's lifetime game count (the history may only
  /// hold recent games); the larger of it and the history length is used.
  /// [categoryNames] are the quiz categories the "every category" badge asks
  /// for; categories outside it (such as custom pack titles) are ignored.
  factory AchievementStats.fromHistory(
    List<MatchResult> history, {
    int gamesPlayed = 0,
    Iterable<String> categoryNames = const [],
  }) {
    final categories = categoryNames.toSet();
    var wins = 0;
    var bestStreak = 0;
    var perfectGames = 0;
    final played = <String>{};

    for (final match in history) {
      if (isWin(match)) wins++;
      if (isPerfect(match)) perfectGames++;
      final streak = longestAnswerStreak(match);
      if (streak > bestStreak) bestStreak = streak;
      if (match.mode != GameMode.customPack &&
          categories.contains(match.category)) {
        played.add(match.category);
      }
    }

    return AchievementStats(
      gamesPlayed: gamesPlayed > history.length ? gamesPlayed : history.length,
      wins: wins,
      bestAnswerStreak: bestStreak,
      perfectGames: perfectGames,
      categoriesPlayed: played,
      totalCategories: categories.length,
    );
  }

  final int gamesPlayed;

  /// Finished games that count as a win (see [isWin]).
  final int wins;

  /// Longest run of correct answers inside one game.
  final int bestAnswerStreak;

  /// Games with every question answered correctly.
  final int perfectGames;

  /// Quiz categories the player has finished at least one game in.
  final Set<String> categoriesPlayed;

  /// How many quiz categories exist.
  final int totalCategories;

  /// A game is won when at least half of the answers are correct.
  ///
  /// Pass-and-play games never count: they are shared on one device and the
  /// saved result does not say which player is the signed-in one.
  static bool isWin(MatchResult match) =>
      match.mode != GameMode.passAndPlay &&
      match.answers.isNotEmpty &&
      match.correctCount * 2 >= match.answers.length;

  /// Every question answered correctly (a skipped one is not correct).
  static bool isPerfect(MatchResult match) =>
      match.answers.isNotEmpty && match.answers.every((a) => a.isCorrect);

  /// Longest run of correct answers in [match]. Like the game engine, a
  /// skipped question leaves the run unchanged, while a wrong or timed-out
  /// answer ends it.
  static int longestAnswerStreak(MatchResult match) {
    var current = 0;
    var best = 0;
    for (final answer in match.answers) {
      if (answer.skipped) continue;
      current = answer.isCorrect ? current + 1 : 0;
      if (current > best) best = current;
    }
    return best;
  }
}

/// One badge: its goal and how far the player is towards it.
class Achievement {
  const Achievement({
    required this.id,
    required this.title,
    required this.goal,
    required this.progressOf,
    required this.targetOf,
  });

  /// Stable id, e.g. for icons and saved data; never change an existing one.
  final String id;
  final String title;

  /// What the player has to do, shown on locked badges.
  final String goal;

  /// Reads the player's raw progress from the stats.
  final int Function(AchievementStats stats) progressOf;

  /// Reads how many steps the badge needs from the stats.
  final int Function(AchievementStats stats) targetOf;

  /// How many steps are needed to unlock the badge.
  int target(AchievementStats stats) => targetOf(stats);

  /// Progress towards [target], never above it.
  int current(AchievementStats stats) {
    final value = progressOf(stats);
    final goal = target(stats);
    return value > goal ? goal : value;
  }

  /// True when the goal is reached. A badge with nothing to reach (target 0,
  /// e.g. no categories loaded) stays locked.
  bool isUnlocked(AchievementStats stats) {
    final goal = target(stats);
    return goal > 0 && progressOf(stats) >= goal;
  }
}

/// The badges players can earn.
abstract final class Achievements {
  static const winsNeeded = 1;
  static const streakNeeded = 5;
  static const perfectGamesNeeded = 1;
  static const gamesNeeded = 25;

  static final firstWin = Achievement(
    id: 'first_win',
    title: 'First win',
    goal: 'Win a game by getting at least half of the answers right',
    progressOf: (s) => s.wins,
    targetOf: (_) => winsNeeded,
  );

  static final onFire = Achievement(
    id: 'streak_5',
    title: 'On fire',
    goal: 'Answer $streakNeeded questions in a row correctly',
    progressOf: (s) => s.bestAnswerStreak,
    targetOf: (_) => streakNeeded,
  );

  static final perfectGame = Achievement(
    id: 'perfect_game',
    title: 'Perfect game',
    goal: 'Answer every question in a game correctly',
    progressOf: (s) => s.perfectGames,
    targetOf: (_) => perfectGamesNeeded,
  );

  static final dedicated = Achievement(
    id: 'games_25',
    title: 'Dedicated',
    goal: 'Play $gamesNeeded games',
    progressOf: (s) => s.gamesPlayed,
    targetOf: (_) => gamesNeeded,
  );

  static final explorer = Achievement(
    id: 'all_categories',
    title: 'Explorer',
    goal: 'Play a game in every category',
    progressOf: (s) => s.categoriesPlayed.length,
    targetOf: (s) => s.totalCategories,
  );

  /// Every badge, in the order the Achievements page shows them.
  static final all = <Achievement>[
    firstWin,
    onFire,
    perfectGame,
    dedicated,
    explorer,
  ];
}

/// The badges the player has earned, in [Achievements.all] order.
List<Achievement> unlockedAchievements(AchievementStats stats) => [
  for (final achievement in Achievements.all)
    if (achievement.isUnlocked(stats)) achievement,
];
