/// The player's gameplay preferences: timer length and answer feedback.
class GameplayPrefs {
  const GameplayPrefs({
    this.secondsPerQuestion = 20,
    this.showCorrectAnswer = true,
    this.vibrateOnAnswer = true,
  });

  /// The timer lengths the player can choose from.
  static const secondsOptions = [10, 15, 20, 30];

  /// Time to answer each question, one of [secondsOptions].
  final int secondsPerQuestion;

  /// Highlight the right option after a wrong answer or a timeout.
  final bool showCorrectAnswer;

  /// Short vibration when an answer is picked.
  final bool vibrateOnAnswer;

  GameplayPrefs copyWith({
    int? secondsPerQuestion,
    bool? showCorrectAnswer,
    bool? vibrateOnAnswer,
  }) {
    return GameplayPrefs(
      secondsPerQuestion: secondsPerQuestion ?? this.secondsPerQuestion,
      showCorrectAnswer: showCorrectAnswer ?? this.showCorrectAnswer,
      vibrateOnAnswer: vibrateOnAnswer ?? this.vibrateOnAnswer,
    );
  }
}
