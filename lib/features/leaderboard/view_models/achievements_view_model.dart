import 'package:flutter/foundation.dart';

import '../../../core/game/achievements.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/player_stats_repository.dart';
import '../../../data/repositories/quiz_repository.dart';

/// One badge on the Achievements page with the player's progress.
class AchievementProgress {
  const AchievementProgress({
    required this.achievement,
    required this.isUnlocked,
    required this.current,
    required this.target,
  });

  final Achievement achievement;
  final bool isUnlocked;
  final int current;
  final int target;

  /// Progress from 0.0 to 1.0 for a progress bar.
  double get fraction => target == 0 ? 0 : current / target;
}

/// State of the Achievements page: every badge, unlocked or with progress,
/// worked out from the player's match history.
///
/// Screen-scoped: AchievementsView creates it and calls [load] once.
class AchievementsViewModel extends ChangeNotifier {
  AchievementsViewModel({
    required this._authRepository,
    required this._statsRepository,
    required this._quizRepository,
  });

  final AuthRepository _authRepository;
  final PlayerStatsRepository _statsRepository;
  final QuizRepository _quizRepository;

  bool _isLoading = false;
  String? _errorMessage;
  List<AchievementProgress> _achievements = const [];
  bool _hasLoaded = false;
  Future<void>? _pendingLoad;
  bool _disposed = false;

  bool get isLoading => _isLoading;

  /// User-facing error from the last load, or null when it succeeded.
  String? get errorMessage => _errorMessage;

  /// True once the badges have been worked out at least once.
  bool get hasData => _hasLoaded;

  /// Every badge, in [Achievements.all] order.
  List<AchievementProgress> get achievements => _achievements;

  int get unlockedCount => _achievements.where((a) => a.isUnlocked).length;
  int get totalCount => _achievements.length;

  /// Loads the history and categories. Calls made while a load is running
  /// share it instead of starting another one.
  Future<void> load() => _pendingLoad ??= _load().whenComplete(() {
    _pendingLoad = null;
  });

  Future<void> _load() async {
    _isLoading = true;
    _errorMessage = null;
    _notify();

    try {
      final player = _authRepository.currentPlayer;
      final (history, categories) = await (
        _statsRepository.getMatchHistory(),
        _quizRepository.getCategories(),
      ).wait;
      final stats = AchievementStats.fromHistory(
        history,
        gamesPlayed: player?.gamesPlayed ?? 0,
        categoryNames: categories.map((c) => c.name),
      );
      _achievements = [
        for (final achievement in Achievements.all)
          AchievementProgress(
            achievement: achievement,
            isUnlocked: achievement.isUnlocked(stats),
            current: achievement.current(stats),
            target: achievement.target(stats),
          ),
      ];
      _hasLoaded = true;
    } catch (_) {
      _errorMessage = "Couldn't load your achievements. Please try again.";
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
