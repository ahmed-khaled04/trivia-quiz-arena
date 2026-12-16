import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../core/game/game_config.dart';
import '../../../core/game/game_engine.dart';
import '../../../data/models/game_mode.dart';
import '../../../data/models/match_result.dart';
import '../../../data/models/question.dart';
import '../../../data/remote/api_exception.dart';
import '../../../data/repositories/player_stats_repository.dart';
import '../../../data/repositories/quiz_repository.dart';

/// App-wide state of the running game: wraps the pure [GameEngine] and owns
/// the per-question countdown.
///
/// The countdown is stored as a deadline ([timeLeft] = deadline - clock()),
/// never as a counter, and this view-model lives above the router. So
/// rotations, layout switches and screen rebuilds can neither reset nor
/// pause the timer. A periodic ticker only repaints and detects expiry.
///
/// Every action is a safe no-op when it is not allowed right now (double
/// taps, a late tap after a timeout, no game...).
class GameViewModel extends ChangeNotifier {
  GameViewModel({
    required this._quizRepository,
    required this._statsRepository,
    DateTime Function()? clock,
    this._tickInterval = const Duration(milliseconds: 200),
    this._random,
  }) : _clock = clock ?? DateTime.now;

  /// [timeLeft] at or below this counts as running out.
  static const warningThreshold = Duration(seconds: 5);

  final QuizRepository _quizRepository;
  final PlayerStatsRepository _statsRepository;
  final DateTime Function() _clock;
  final Duration _tickInterval;

  /// Makes 50/50 deterministic in tests; null uses a fresh Random.
  final Random? _random;

  GameEngine? _engine;
  GameConfig? _config;
  bool _isLoading = false;
  String? _errorMessage;
  AnswerOutcome? _lastOutcome;
  MatchResult? _lastResult;

  DateTime? _questionStartedAt;
  DateTime? _endsAt;

  /// Time left when the question was resolved (the ring freezes there).
  Duration? _frozenTimeLeft;

  /// Time left when the player paused; null while not paused.
  Duration? _pausedTimeLeft;
  Timer? _ticker;

  /// Bumped whenever the current game is replaced or abandoned, so late
  /// async results (a slow fetch, a failed save) of an old game are ignored.
  int _generation = 0;
  bool _disposed = false;

  // ---------------------------------------------------------------- Starting

  /// True while questions are being fetched.
  bool get isLoading => _isLoading;

  /// User-friendly message for the last problem; null when fine.
  String? get errorMessage => _errorMessage;

  /// Marks [errorMessage] as shown so it is not shown twice. Does not
  /// notify (nothing on screen depends on it).
  void clearErrorMessage() => _errorMessage = null;

  /// Validates [config], fetches the questions and starts the game and its
  /// countdown. Returns true on success; otherwise false with
  /// [errorMessage] set. An invalid config leaves any running game as it
  /// is; otherwise the previous game is discarded.
  Future<bool> startGame(GameConfig config) async {
    if (!_validate(config)) return false;
    final generation = _reset();
    _isLoading = true;
    _notify();

    final List<Question> questions;
    try {
      questions = await _quizRepository.getQuestions(
        categoryId: config.categoryId,
        difficulty: config.difficulty,
        amount: config.questionCount,
      );
    } catch (e) {
      if (generation != _generation) return false;
      _isLoading = false;
      _errorMessage = e is ApiException
          ? e.message
          : "Couldn't load questions. Check your connection and try again.";
      _notify();
      return false;
    }
    // Quit or another start happened while fetching.
    if (generation != _generation) return false;
    _isLoading = false;
    return _begin(config, questions);
  }

  /// Like [startGame] but plays [questions] as given (custom packs,
  /// challenges). Nothing is fetched.
  Future<bool> startWithQuestions(
    GameConfig config,
    List<Question> questions,
  ) async {
    if (!_validate(config)) return false;
    _reset();
    return _begin(config, questions);
  }

  bool _validate(GameConfig config) {
    final error = config.validationError;
    if (error == null) return true;
    _errorMessage = error;
    _notify();
    return false;
  }

  bool _begin(GameConfig config, List<Question> questions) {
    // The engine needs 4 distinct options; drop any malformed question
    // instead of failing the whole game.
    final playable = [
      for (final q in questions)
        if (q.options.toSet().length == 4) q,
    ];
    if (playable.isEmpty) {
      _errorMessage =
          'No questions found for these settings. Try another category or '
          'difficulty.';
      _notify();
      return false;
    }
    final engine = GameEngine(config)..start(playable);
    _engine = engine;
    _config = config;
    _startQuestionClock();
    _notify();
    return true;
  }

  // ----------------------------------------------------------- Current state

  bool get hasGame => _engine != null;
  GamePhase? get phase => _engine?.phase;
  GameConfig? get config => _config;
  bool get isPassAndPlay => _config?.mode == GameMode.passAndPlay;
  bool get isPlaying => phase == GamePhase.playing;
  bool get isFinished => phase == GamePhase.finished;

  /// Whose turn it is (during betweenTurns: the player who just finished).
  String get currentPlayerName => _engine?.currentPlayerName ?? '';

  /// The question on screen; null outside the playing phase.
  Question? get currentQuestion => isPlaying ? _engine!.currentQuestion : null;

  /// All four options of [currentQuestion] in their stable display order,
  /// including those removed by 50/50 (so the layout can stay put).
  List<String> get allOptions => currentQuestion?.options ?? const [];

  /// Options still selectable (50/50 removes two).
  List<String> get visibleOptions =>
      isPlaying ? _engine!.visibleOptions : const [];

  /// 1-based number of the current question in this turn; 0 without a game.
  int get questionNumber {
    final engine = _engine;
    return engine == null ? 0 : engine.questionIndex + 1;
  }

  int get totalQuestions => _engine?.totalQuestions ?? 0;

  /// True on the last question of the current player's turn.
  bool get isLastQuestion => hasGame && questionNumber == totalQuestions;

  /// True when another player still has to play after this turn.
  bool get hasMoreTurns {
    final engine = _engine;
    if (engine == null) return false;
    return engine.currentPlayerIndex + 1 < engine.config.playerNames.length;
  }

  int get currentScore => _engine?.currentScore ?? 0;
  int get currentStreak => _engine?.currentStreak ?? 0;
  bool get isAnswered => _engine?.isAnswered ?? false;

  /// How the current question was resolved; null while it is open.
  AnswerOutcome? get lastOutcome => _lastOutcome;

  bool get canUseFiftyFifty =>
      !isPaused && (_engine?.canUseFiftyFifty ?? false);
  bool get canSkip => !isPaused && (_engine?.canSkip ?? false);

  /// True while the countdown is stopped by [pause].
  bool get isPaused => _pausedTimeLeft != null;

  /// Pausing is only allowed while a question is open.
  bool get canPause => isPlaying && !isAnswered && !isPaused;

  /// Who plays next, during betweenTurns; otherwise null.
  String? get nextPlayerName => _engine?.nextPlayerName;

  // ------------------------------------------------------------------- Timer

  Duration get _questionDuration =>
      _config?.rules.questionDuration ?? Duration.zero;

  /// Time left on the current question; never negative. Frozen once the
  /// question is resolved, zero without an open question.
  Duration get timeLeft {
    final frozen = _frozenTimeLeft;
    if (frozen != null) return frozen;
    final paused = _pausedTimeLeft;
    if (paused != null) return paused;
    final endsAt = _endsAt;
    if (endsAt == null) return Duration.zero;
    final left = endsAt.difference(_clock());
    return left.isNegative ? Duration.zero : left;
  }

  /// [timeLeft] as a fraction of the question duration, from 1.0 to 0.0.
  double get timeLeftFraction {
    final total = _questionDuration.inMicroseconds;
    if (total <= 0) return 0;
    return (timeLeft.inMicroseconds / total).clamp(0.0, 1.0);
  }

  /// Whole seconds left, rounded up (shows 0 only once time is up).
  int get secondsLeft => (timeLeft.inMilliseconds / 1000).ceil();

  /// True when at most [warningThreshold] is left.
  bool get isTimeRunningOut => hasGame && timeLeft <= warningThreshold;

  void _startQuestionClock() {
    final now = _clock();
    _questionStartedAt = now;
    _endsAt = now.add(_questionDuration);
    _frozenTimeLeft = null;
    _pausedTimeLeft = null;
    _startTicker();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(_tickInterval, (_) => _onTick());
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  void _onTick() {
    if (_disposed || !isPlaying || isAnswered) {
      _stopTicker();
      return;
    }
    if (timeLeft == Duration.zero) {
      _resolve(_engine!.timeOut());
      return;
    }
    _notify();
  }

  // ----------------------------------------------------------------- Actions

  /// Answers the current question; the time taken comes from the clock.
  void selectAnswer(String option) {
    final engine = _engine;
    final startedAt = _questionStartedAt;
    if (engine == null ||
        startedAt == null ||
        !isPlaying ||
        isAnswered ||
        isPaused) {
      return;
    }
    if (!engine.visibleOptions.contains(option)) return;
    var taken = _clock().difference(startedAt);
    if (taken.isNegative) taken = Duration.zero;
    // At or past the deadline the engine records a timeout instead.
    _resolve(engine.answer(option, taken));
  }

  /// Removes two wrong options from the current question.
  void useFiftyFifty() {
    if (!canUseFiftyFifty) return;
    // Cannot throw: [_begin] only keeps questions with 3 distinct wrong
    // answers.
    _engine!.useFiftyFifty(random: _random);
    _notify();
  }

  /// Skips the current question (0 points, streak kept).
  void skip() {
    if (!canSkip) return;
    _resolve(_engine!.skip());
  }

  /// Stops the countdown and keeps the time that was left.
  void pause() {
    if (!canPause) return;
    _pausedTimeLeft = timeLeft;
    _stopTicker();
    _notify();
  }

  /// Restarts the countdown from the time that was left when paused.
  void resume() {
    final left = _pausedTimeLeft;
    if (left == null || !isPlaying) return;
    final endsAt = _clock().add(left);
    _endsAt = endsAt;
    // Move the start too, so the paused time does not count as time taken.
    _questionStartedAt = endsAt.subtract(_questionDuration);
    _pausedTimeLeft = null;
    _startTicker();
    _notify();
  }

  /// Moves on after the feedback: next question, betweenTurns or finished.
  void nextQuestion() {
    final engine = _engine;
    if (engine == null || !isPlaying || !isAnswered) return;
    engine.next();
    _lastOutcome = null;
    switch (engine.phase) {
      case GamePhase.playing:
        _startQuestionClock();
      case GamePhase.betweenTurns:
        _clearClock();
      case GamePhase.finished:
        _clearClock();
        _finish(engine);
      case GamePhase.setup:
        break;
    }
    _notify();
  }

  /// Pass-and-play: starts the next player's turn and its countdown.
  void startNextTurn() {
    final engine = _engine;
    if (engine == null || engine.phase != GamePhase.betweenTurns) return;
    engine.startNextTurn();
    _lastOutcome = null;
    _startQuestionClock();
    _notify();
  }

  /// Abandons the game: stops the timer and clears all game state.
  void quit() {
    _reset();
    _errorMessage = null;
    _notify();
  }

  // ----------------------------------------------------------------- Results

  /// One result per player (empty without a game).
  List<PlayerResult> get results => _engine?.results ?? const [];

  /// Highest-scoring players (several on a tie).
  List<PlayerResult> get winners => _engine?.winners ?? const [];

  /// The saved match, set once the game finishes.
  MatchResult? get lastResult => _lastResult;

  /// Completes when saving [lastResult] has ended (it never throws; a
  /// failure sets [errorMessage]). Null until the game finishes.
  Future<void>? get pendingSave => _pendingSave;
  Future<void>? _pendingSave;

  void _finish(GameEngine engine) {
    if (_lastResult != null) return;
    final playedAt = _clock();
    final result = engine.toMatchResult(
      id: 'match-${playedAt.microsecondsSinceEpoch}',
      playedAt: playedAt,
    );
    _lastResult = result;
    _pendingSave = _save(result, _generation);
  }

  Future<void> _save(MatchResult result, int generation) async {
    try {
      await _statsRepository.saveMatch(result);
    } catch (_) {
      if (generation != _generation) return;
      _errorMessage = "Couldn't save this match to your history.";
      _notify();
    }
  }

  // ----------------------------------------------------------------- Helpers

  void _resolve(AnswerOutcome outcome) {
    _frozenTimeLeft = outcome.timedOut ? Duration.zero : timeLeft;
    _lastOutcome = outcome;
    _stopTicker();
    _notify();
  }

  void _clearClock() {
    _stopTicker();
    _questionStartedAt = null;
    _endsAt = null;
    _frozenTimeLeft = null;
    _pausedTimeLeft = null;
  }

  /// Discards the current game; returns the new generation.
  int _reset() {
    _clearClock();
    _engine = null;
    _config = null;
    _isLoading = false;
    _errorMessage = null;
    _lastOutcome = null;
    _lastResult = null;
    _pendingSave = null;
    return ++_generation;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _stopTicker();
    super.dispose();
  }
}
