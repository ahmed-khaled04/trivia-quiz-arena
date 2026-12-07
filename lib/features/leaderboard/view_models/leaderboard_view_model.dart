import 'package:flutter/foundation.dart';

import '../../../data/models/leaderboard_entry.dart';
import '../../../data/repositories/leaderboard_repository.dart';

/// Which ranking the Leaderboard shows.
enum LeaderboardPeriod {
  /// All-time scores.
  global('Global'),

  /// Scores from this week only.
  weekly('Weekly');

  const LeaderboardPeriod(this.label);

  /// Tab title.
  final String label;
}

/// State of the Leaderboard tab: the global and weekly rankings and which
/// one is selected.
///
/// Screen-scoped: LeaderboardView creates it and calls [load] once. Both
/// rankings are loaded together, so switching tabs never waits.
class LeaderboardViewModel extends ChangeNotifier {
  LeaderboardViewModel(this._leaderboardRepository);

  final LeaderboardRepository _leaderboardRepository;

  bool _isLoading = false;
  String? _errorMessage;
  LeaderboardPeriod _period = LeaderboardPeriod.global;
  List<LeaderboardEntry> _global = const [];
  List<LeaderboardEntry> _weekly = const [];
  bool _hasLoaded = false;
  Future<void>? _pendingLoad;
  bool _disposed = false;

  bool get isLoading => _isLoading;

  /// User-facing error from the last load, or null when it succeeded.
  String? get errorMessage => _errorMessage;

  /// True once the rankings have been loaded at least once.
  bool get hasData => _hasLoaded;

  /// The selected ranking.
  LeaderboardPeriod get period => _period;

  /// Rows of the selected ranking, best first.
  List<LeaderboardEntry> get entries =>
      _period == LeaderboardPeriod.global ? _global : _weekly;

  /// The signed-in player's rank in the selected ranking, or null when they
  /// are not on it.
  int? get currentPlayerRank {
    for (final entry in entries) {
      if (entry.isCurrentPlayer) return entry.rank;
    }
    return null;
  }

  /// Shows the [period] ranking. Nothing is fetched: both are in memory.
  void selectPeriod(LeaderboardPeriod period) {
    if (period == _period) return;
    _period = period;
    _notify();
  }

  /// Loads both rankings. Calls made while a load is running share that
  /// load instead of starting another one (e.g. pull-to-refresh).
  Future<void> load() => _pendingLoad ??= _load().whenComplete(() {
    _pendingLoad = null;
  });

  Future<void> _load() async {
    _isLoading = true;
    _errorMessage = null;
    _notify();

    try {
      final results = await Future.wait([
        _leaderboardRepository.getGlobalLeaderboard(),
        _leaderboardRepository.getWeeklyLeaderboard(),
      ]);
      _global = results[0];
      _weekly = results[1];
      _hasLoaded = true;
    } catch (_) {
      _errorMessage = "Couldn't load the leaderboard. Please try again.";
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
