import 'package:flutter/foundation.dart';

import '../../../core/game/game_config.dart';
import '../../../core/game/game_engine.dart';
import '../../../data/models/answer_record.dart';
import '../../../data/models/match_result.dart';
import '../../../data/repositories/player_stats_repository.dart';
import 'results_view_model.dart';

/// State of the Match Details page: loads one saved match and turns it into
/// a [ResultsViewModel], so the Results screen's widgets can show it.
class MatchDetailsViewModel extends ChangeNotifier {
  MatchDetailsViewModel({
    required this._statsRepository,
    required this.matchId,
  });

  static const loadError = "Couldn't load this match. Please try again.";

  final PlayerStatsRepository _statsRepository;
  final String matchId;

  bool _isLoading = false;
  String? _errorMessage;
  bool _hasLoaded = false;
  MatchResult? _match;
  ResultsViewModel? _results;
  Future<void>? _pendingLoad;
  bool _disposed = false;

  bool get isLoading => _isLoading;

  /// User-friendly message for the last failed load; null when fine.
  String? get errorMessage => _errorMessage;

  /// The loaded match; null before loading or when there is no such match.
  MatchResult? get match => _match;

  /// The match as the Results screen's state; null until it is loaded.
  ResultsViewModel? get results => _results;

  /// Loaded, but the history has no match with [matchId].
  bool get notFound => _hasLoaded && _match == null;

  /// Every player's score in a pass-and-play match, highest first; empty
  /// otherwise. Only player 1's answers are saved, so the others are shown
  /// by score alone.
  List<PlayerScore> get standings {
    final scores = _match?.playerScores ?? const <PlayerScore>[];
    if (scores.length < 2) return const [];
    // Highest first; ties keep turn order (List.sort is not stable).
    final indexed = [...scores.indexed]
      ..sort((a, b) {
        final byScore = b.$2.score.compareTo(a.$2.score);
        return byScore != 0 ? byScore : a.$1.compareTo(b.$1);
      });
    return List.unmodifiable([for (final (_, s) in indexed) s]);
  }

  /// Loads the match. Calls made while a load is running share it.
  Future<void> load() => _pendingLoad ??= _load().whenComplete(() {
    _pendingLoad = null;
  });

  Future<void> _load() async {
    _isLoading = true;
    _errorMessage = null;
    _notify();

    try {
      final match = await _statsRepository.getMatch(matchId);
      if (_disposed) return;
      _match = match;
      _results?.dispose();
      _results = match == null ? null : resultsFor(match);
      _hasLoaded = true;
    } catch (_) {
      _errorMessage = loadError;
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  /// The saved [match] as a one-player [ResultsViewModel]: its score,
  /// answers and settings. The saved answers are player 1's.
  static ResultsViewModel resultsFor(MatchResult match) => ResultsViewModel(
    results: [
      PlayerResult(
        name: match.playerScores.firstOrNull?.name ?? 'You',
        score: match.totalScore,
        answers: match.answers,
        bestStreak: bestStreakOf(match.answers),
      ),
    ],
    config: GameConfig(
      mode: match.mode,
      categoryName: match.category,
      difficulty: match.difficulty,
      questionCount: match.answers.length,
    ),
  );

  /// Longest run of correct answers, counted like the game does: a wrong
  /// answer or a timeout ends the run, a skip leaves it as it is.
  static int bestStreakOf(List<AnswerRecord> answers) {
    var streak = 0;
    var best = 0;
    for (final answer in answers) {
      if (answer.isCorrect) {
        streak++;
        if (streak > best) best = streak;
      } else if (!answer.skipped) {
        streak = 0;
      }
    }
    return best;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _results?.dispose();
    super.dispose();
  }
}
