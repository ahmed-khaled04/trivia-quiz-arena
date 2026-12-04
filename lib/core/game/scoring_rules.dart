/// Scoring constants and formulas for a Quiz Arena game.
class ScoringRules {
  const ScoringRules({
    this.basePoints = 100,
    this.maxTimeBonus = 50,
    this.streakStepPercent = 10,
    this.maxMultiplierPercent = 150,
    this.questionDuration = const Duration(seconds: 20),
  });

  /// Points for any correct answer.
  final int basePoints;

  /// Largest time bonus (answering instantly).
  final int maxTimeBonus;

  /// Multiplier increase, in percent, per previous consecutive correct answer.
  final int streakStepPercent;

  /// Upper limit of the streak multiplier, in percent (150 means x1.5).
  final int maxMultiplierPercent;

  /// Time allowed per question.
  final Duration questionDuration;

  /// min(100 + streakStepPercent * max(previousStreak, 0), maxMultiplierPercent).
  int streakMultiplierPercent(int previousStreak) {
    final s = previousStreak < 0 ? 0 : previousStreak;
    final m = 100 + streakStepPercent * s;
    return m > maxMultiplierPercent ? maxMultiplierPercent : m;
  }

  /// Time bonus, linear in the time remaining, rounded half up and clamped to
  /// 0..[maxTimeBonus]. A negative [timeTaken] is treated as 0.
  int timeBonus(Duration timeTaken) {
    final totalUs = questionDuration.inMicroseconds;
    if (totalUs <= 0) return 0;
    var takenUs = timeTaken.inMicroseconds;
    if (takenUs < 0) takenUs = 0;
    if (takenUs >= totalUs) return 0;
    final remainingUs = totalUs - takenUs;
    final bonus = (maxTimeBonus * remainingUs * 2 + totalUs) ~/ (2 * totalUs);
    return bonus.clamp(0, maxTimeBonus);
  }

  /// Points for one answer: 0 if wrong or [timeTaken] >= [questionDuration];
  /// otherwise `((basePoints + timeBonus) * streakMultiplierPercent + 50) ~/ 100`
  /// (integer math, rounded half up once at the end).
  int pointsFor({
    required bool correct,
    required Duration timeTaken,
    required int previousStreak,
  }) {
    if (!correct || timeTaken >= questionDuration) return 0;
    final raw =
        (basePoints + timeBonus(timeTaken)) *
        streakMultiplierPercent(previousStreak);
    return (raw + 50) ~/ 100;
  }
}
