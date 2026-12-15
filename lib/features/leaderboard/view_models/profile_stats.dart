import '../../../data/models/match_result.dart';

/// The lifetime stats Profile shows, worked out from the player's saved
/// matches on this device.
class ProfileStats {
  const ProfileStats({
    this.gamesPlayed = 0,
    this.totalScore = 0,
    this.correctAnswers = 0,
    this.totalAnswers = 0,
    this.bestStreakDays = 0,
  });

  /// The stats of [history], in any order.
  ///
  /// Each match counts the saved player's answers and score (in
  /// pass-and-play that is the first player). Days are calendar days in the
  /// device's time zone.
  factory ProfileStats.fromHistory(Iterable<MatchResult> history) {
    var games = 0;
    var score = 0;
    var correct = 0;
    var answers = 0;
    final days = <DateTime>{};
    for (final match in history) {
      games++;
      score += match.totalScore;
      correct += match.correctCount;
      answers += match.answers.length;
      days.add(_day(match.playedAt));
    }
    return ProfileStats(
      gamesPlayed: games,
      totalScore: score,
      correctAnswers: correct,
      totalAnswers: answers,
      bestStreakDays: _longestRun(days),
    );
  }

  /// No games yet.
  static const empty = ProfileStats();

  final int gamesPlayed;
  final int totalScore;
  final int correctAnswers;
  final int totalAnswers;

  /// The most days in a row with at least one finished game.
  final int bestStreakDays;

  /// Share of correct answers as a whole percentage, e.g. 72; 0 when
  /// nothing was answered.
  int get accuracyPercent =>
      totalAnswers == 0 ? 0 : (correctAnswers * 100 / totalAnswers).round();

  static DateTime _day(DateTime time) {
    final local = time.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  static int _longestRun(Set<DateTime> days) {
    final sorted = days.toList()..sort();
    var best = 0;
    var run = 0;
    DateTime? previous;
    for (final day in sorted) {
      // The next calendar day, built from the date so a daylight saving
      // change (a 23 or 25 hour day) does not break the run.
      final next = previous == null
          ? null
          : DateTime(previous.year, previous.month, previous.day + 1);
      run = day == next ? run + 1 : 1;
      if (run > best) best = run;
      previous = day;
    }
    return best;
  }

  @override
  bool operator ==(Object other) =>
      other is ProfileStats &&
      other.gamesPlayed == gamesPlayed &&
      other.totalScore == totalScore &&
      other.correctAnswers == correctAnswers &&
      other.totalAnswers == totalAnswers &&
      other.bestStreakDays == bestStreakDays;

  @override
  int get hashCode => Object.hash(
    gamesPlayed,
    totalScore,
    correctAnswers,
    totalAnswers,
    bestStreakDays,
  );

  @override
  String toString() =>
      'ProfileStats(games: $gamesPlayed, score: $totalScore, '
      'correct: $correctAnswers/$totalAnswers, bestStreak: $bestStreakDays)';
}
