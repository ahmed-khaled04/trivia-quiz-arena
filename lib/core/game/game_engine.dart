// Quiz Arena game engine: a pure Dart state machine with no clock or timers.
//
// Phases:
//   setup --start()--> playing
//   playing: each question is answered via answer(), timeOut() or skip(),
//            which makes isAnswered true; next() then moves on.
//   playing --next() after the last question--> betweenTurns (more players
//            remain) or finished (last player done).
//   betweenTurns --startNextTurn()--> playing (next player, same questions,
//            fresh score, streak and lifelines).
//
// Callers (a view-model) own the countdown and pass the elapsed time in.
import 'dart:math';

import '../../data/models/answer_record.dart';
import '../../data/models/game_mode.dart';
import '../../data/models/match_result.dart';
import '../../data/models/question.dart';
import 'game_config.dart';
import 'lifelines.dart';

/// Where the engine is in its lifecycle.
enum GamePhase { setup, playing, betweenTurns, finished }

/// What happened when a question was resolved.
class AnswerOutcome {
  const AnswerOutcome({
    required this.chosenAnswer,
    required this.correctAnswer,
    required this.isCorrect,
    required this.skipped,
    required this.timedOut,
    required this.points,
    required this.streakAfter,
  });

  /// The answer picked; null when skipped or timed out.
  final String? chosenAnswer;

  /// The right answer.
  final String correctAnswer;

  /// Whether the chosen answer was correct.
  final bool isCorrect;

  /// The question was skipped with the skip lifeline.
  final bool skipped;

  /// The time ran out (not a skip).
  final bool timedOut;

  /// Points earned for this question.
  final int points;

  /// The player's streak after this question.
  final int streakAfter;
}

/// One player's final (or in-progress) result.
class PlayerResult {
  PlayerResult({
    required this.name,
    required this.score,
    required List<AnswerRecord> answers,
    required this.bestStreak,
  }) : answers = List.unmodifiable(answers);

  /// The player's name.
  final String name;

  /// Total points.
  final int score;

  /// One record per resolved question (unmodifiable).
  final List<AnswerRecord> answers;

  /// Longest streak reached during the turn.
  final int bestStreak;

  int get correctCount => answers.where((a) => a.isCorrect).length;
}

class _PlayerState {
  int score = 0;
  int streak = 0;
  int bestStreak = 0;
  bool fiftyUsed = false;
  bool skipUsed = false;
  final List<AnswerRecord> answers = [];
}

/// The game state machine. See the file comment for the phases.
class GameEngine {
  /// Throws [ArgumentError] if [config] is not valid.
  GameEngine(this.config)
    : _names = _validated(config),
      _players = [for (final _ in config.playerNames) _PlayerState()];

  static List<String> _validated(GameConfig config) {
    if (!config.isValid) throw ArgumentError(config.validationError);
    return List.unmodifiable(config.playerNames);
  }

  final GameConfig config;
  final List<String> _names;
  final List<_PlayerState> _players;

  GamePhase _phase = GamePhase.setup;
  List<Question> _questions = const [];
  int _questionIndex = 0;
  int _playerIndex = 0;
  bool _answered = false;
  List<String> _removed = const [];

  GamePhase get phase => _phase;

  /// Begins the game (setup to playing). Questions are used as given; their
  /// count need not equal `config.questionCount` because the API may return
  /// fewer. Throws [ArgumentError] if [questions] is empty or any question
  /// does not have 4 distinct options.
  void start(List<Question> questions) {
    if (_phase != GamePhase.setup) {
      throw StateError('Game already started.');
    }
    if (questions.isEmpty) {
      throw ArgumentError('questions must not be empty.');
    }
    if (questions.any((q) => q.options.toSet().length != 4)) {
      throw ArgumentError('Every question must have 4 distinct options.');
    }
    _questions = List.unmodifiable(questions);
    _phase = GamePhase.playing;
  }

  List<Question> get questions => _questions;
  int get totalQuestions => _questions.length;

  /// 0-based index within the current player's turn.
  int get questionIndex => _questionIndex;

  Question get currentQuestion {
    _requirePlaying();
    return _questions[_questionIndex];
  }

  int get currentPlayerIndex => _playerIndex;
  String get currentPlayerName => _names[_playerIndex];
  int get currentScore => _players[_playerIndex].score;
  int get currentStreak => _players[_playerIndex].streak;

  /// The current question is resolved; waiting for [next].
  bool get isAnswered => _answered;

  bool get canUseFiftyFifty =>
      _phase == GamePhase.playing &&
      !_answered &&
      !_players[_playerIndex].fiftyUsed;

  bool get canSkip =>
      _phase == GamePhase.playing &&
      !_answered &&
      !_players[_playerIndex].skipUsed;

  /// Options removed by 50/50 on the current question.
  List<String> get removedOptions => _removed;

  /// Current options minus [removedOptions], in the same stable order.
  List<String> get visibleOptions {
    final options = currentQuestion.options;
    return List.unmodifiable([
      for (final o in options)
        if (!_removed.contains(o)) o,
    ]);
  }

  /// Removes two wrong answers from the current question and returns them.
  List<String> useFiftyFifty({Random? random}) {
    if (!canUseFiftyFifty) {
      throw StateError('50/50 is not available.');
    }
    _removed = List.unmodifiable(
      fiftyFiftyRemovals(currentQuestion, random: random),
    );
    _players[_playerIndex].fiftyUsed = true;
    return _removed;
  }

  /// Answers the current question with [option] after [timeTaken].
  ///
  /// Throws [ArgumentError] for a negative [timeTaken]. If [timeTaken] is at or beyond the question duration, the answer is
  /// treated as a timeout.
  AnswerOutcome answer(String option, Duration timeTaken) {
    _requireOpenQuestion();
    if (timeTaken.isNegative) {
      throw ArgumentError.value(
        timeTaken,
        'timeTaken',
        'Must not be negative.',
      );
    }
    if (timeTaken >= config.rules.questionDuration) return timeOut();
    if (!visibleOptions.contains(option)) {
      throw ArgumentError.value(option, 'option', 'Not a visible option.');
    }
    final p = _players[_playerIndex];
    final q = currentQuestion;
    final correct = option == q.correctAnswer;
    final points = config.rules.pointsFor(
      correct: correct,
      timeTaken: timeTaken,
      previousStreak: p.streak,
    );
    p.streak = correct ? p.streak + 1 : 0;
    if (p.streak > p.bestStreak) p.bestStreak = p.streak;
    p.score += points;
    return _record(
      q,
      chosen: option,
      correct: correct,
      skipped: false,
      timeTaken: timeTaken,
      points: points,
    );
  }

  /// The timer ran out: wrong, 0 points, streak reset.
  AnswerOutcome timeOut() {
    _requireOpenQuestion();
    _players[_playerIndex].streak = 0;
    return _record(
      currentQuestion,
      chosen: null,
      correct: false,
      skipped: false,
      timeTaken: config.rules.questionDuration,
      points: 0,
    );
  }

  /// Skips the current question: 0 points, streak unchanged.
  AnswerOutcome skip() {
    if (!canSkip) throw StateError('Skip is not available.');
    _players[_playerIndex].skipUsed = true;
    return _record(
      currentQuestion,
      chosen: null,
      correct: false,
      skipped: true,
      timeTaken: Duration.zero,
      points: 0,
    );
  }

  /// Moves on after a resolved question.
  void next() {
    if (_phase != GamePhase.playing || !_answered) {
      throw StateError('No resolved question to move on from.');
    }
    _answered = false;
    _removed = const [];
    if (_questionIndex + 1 < _questions.length) {
      _questionIndex++;
    } else if (_playerIndex + 1 < _players.length) {
      _phase = GamePhase.betweenTurns;
    } else {
      _phase = GamePhase.finished;
    }
  }

  /// Starts the next player's turn (betweenTurns to playing).
  void startNextTurn() {
    if (_phase != GamePhase.betweenTurns) {
      throw StateError('Not between turns.');
    }
    _playerIndex++;
    _questionIndex = 0;
    _answered = false;
    _removed = const [];
    _phase = GamePhase.playing;
  }

  /// Who plays next during betweenTurns; otherwise null.
  String? get nextPlayerName =>
      _phase == GamePhase.betweenTurns ? _names[_playerIndex + 1] : null;

  /// One result per player, in [GameConfig.playerNames] order.
  List<PlayerResult> get results => List.unmodifiable([
    for (var i = 0; i < _players.length; i++)
      PlayerResult(
        name: _names[i],
        score: _players[i].score,
        answers: _players[i].answers,
        bestStreak: _players[i].bestStreak,
      ),
  ]);

  /// Highest-scoring players (several on a tie). Meaningful when finished.
  List<PlayerResult> get winners {
    final all = results;
    final top = all.map((r) => r.score).reduce(max);
    return List.unmodifiable(all.where((r) => r.score == top));
  }

  /// Builds the saved match record; player 1 is the device owner.
  MatchResult toMatchResult({required String id, required DateTime playedAt}) {
    if (_phase != GamePhase.finished) {
      throw StateError('Game is not finished.');
    }
    final all = results;
    return MatchResult(
      id: id,
      mode: config.mode,
      category: config.categoryName,
      difficulty: config.difficulty,
      playedAt: playedAt,
      totalScore: all.first.score,
      answers: all.first.answers,
      playerScores: config.mode == GameMode.passAndPlay
          ? [for (final r in all) PlayerScore(name: r.name, score: r.score)]
          : const [],
      challengeId: config.challengeId,
    );
  }

  void _requirePlaying() {
    if (_phase != GamePhase.playing) {
      throw StateError('Game is not in the playing phase.');
    }
  }

  void _requireOpenQuestion() {
    _requirePlaying();
    if (_answered) throw StateError('Question already answered.');
  }

  AnswerOutcome _record(
    Question q, {
    required String? chosen,
    required bool correct,
    required bool skipped,
    required Duration timeTaken,
    required int points,
  }) {
    final p = _players[_playerIndex];
    p.answers.add(
      AnswerRecord(
        question: q,
        chosenAnswer: chosen,
        isCorrect: correct,
        timeTaken: timeTaken,
        pointsEarned: points,
        skipped: skipped,
      ),
    );
    _answered = true;
    return AnswerOutcome(
      chosenAnswer: chosen,
      correctAnswer: q.correctAnswer,
      isCorrect: correct,
      skipped: skipped,
      timedOut: chosen == null && !skipped,
      points: points,
      streakAfter: p.streak,
    );
  }
}
