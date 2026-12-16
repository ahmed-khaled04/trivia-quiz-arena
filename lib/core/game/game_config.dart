import '../../data/models/difficulty.dart';
import '../../data/models/game_mode.dart';
import 'scoring_rules.dart';

/// Settings for one game, chosen on the setup screen.
class GameConfig {
  const GameConfig({
    required this.mode,
    this.categoryId,
    required this.categoryName,
    required this.difficulty,
    required this.questionCount,
    this.playerNames = const ['You'],
    this.rules = const ScoringRules(),
    this.showCorrectAnswer = true,
    this.vibrateOnAnswer = true,
    this.challengeId,
    this.friendNickname,
  });

  /// How the game is played.
  final GameMode mode;

  /// Open Trivia DB category id; null means any category.
  final int? categoryId;

  /// Category name shown in the UI and saved with the match.
  final String categoryName;

  /// Question difficulty.
  final Difficulty difficulty;

  /// Number of questions requested.
  final int questionCount;

  /// Player names in turn order (one name for non-pass-and-play modes).
  final List<String> playerNames;

  /// Scoring constants, including the time per question.
  final ScoringRules rules;

  /// Highlight the right option after a wrong answer, a timeout or a skip.
  final bool showCorrectAnswer;

  /// Short vibration when an answer is picked.
  final bool vibrateOnAnswer;

  /// The friend challenge this game answers; null for any other game.
  final String? challengeId;

  /// The friend to send this game's questions to when it ends; set only for
  /// a new challenge started from Game Setup.
  final String? friendNickname;

  /// Time to answer each question, from [rules].
  int get secondsPerQuestion => rules.questionDuration.inSeconds;

  static const minQuestions = 5;
  static const maxQuestions = 50;
  static const minPlayers = 2;
  static const maxPlayers = 4;

  /// Null if valid; otherwise a user-friendly message for the first problem.
  String? get validationError {
    if (questionCount < minQuestions || questionCount > maxQuestions) {
      return 'Choose between $minQuestions and $maxQuestions questions.';
    }
    final names = [for (final n in playerNames) n.trim()];
    if (names.any((n) => n.isEmpty)) {
      return 'Player names cannot be empty.';
    }
    if (names.map((n) => n.toLowerCase()).toSet().length != names.length) {
      return 'Player names must be different.';
    }
    if (mode == GameMode.passAndPlay) {
      if (names.length < minPlayers || names.length > maxPlayers) {
        return 'Pass & Play needs $minPlayers to $maxPlayers players.';
      }
    } else if (names.length != 1) {
      return 'This mode is for a single player.';
    }
    return null;
  }

  bool get isValid => validationError == null;
}
