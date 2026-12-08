import 'package:flutter/foundation.dart';

import '../../../data/models/category_accuracy.dart';
import '../../../data/models/challenge.dart';
import '../../../data/models/match_result.dart';
import '../../../data/models/player.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/challenge_repository.dart';
import '../../../data/repositories/player_stats_repository.dart';

/// State of the Profile tab: the signed-in player's nickname, lifetime
/// stats, accuracy per category, friend challenges and match history.
///
/// Screen-scoped: ProfileView creates it and calls [load] once.
class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel({
    required this._authRepository,
    required this._statsRepository,
    required this._challengeRepository,
  });

  /// Name shown when nobody is signed in.
  static const guestName = 'Guest';

  final AuthRepository _authRepository;
  final PlayerStatsRepository _statsRepository;
  final ChallengeRepository _challengeRepository;

  Player? _player;
  bool _isLoading = false;
  String? _errorMessage;
  bool _hasLoaded = false;
  List<CategoryAccuracy> _categoryAccuracy = const [];
  List<Challenge> _sentChallenges = const [];
  List<Challenge> _receivedChallenges = const [];
  List<MatchResult> _matchHistory = const [];
  Future<void>? _pendingLoad;
  bool _disposed = false;

  bool get isLoading => _isLoading;

  /// User-facing error from the last load, or null when it succeeded.
  String? get errorMessage => _errorMessage;

  /// True once the stats have been loaded at least once.
  bool get hasData => _hasLoaded;

  /// The player's nickname, or [guestName] when signed out.
  String get nickname {
    final name = _player?.nickname.trim() ?? '';
    return name.isEmpty ? guestName : name;
  }

  /// True for a guest session (no account, progress is not saved).
  bool get isGuest => _player?.isGuest ?? false;

  int get gamesPlayed => _player?.gamesPlayed ?? 0;
  int get totalScore => _player?.totalScore ?? 0;

  /// Lifetime share of correct answers as a whole percentage, e.g. 72.
  int get accuracyPercent => ((_player?.accuracy ?? 0) * 100).round();

  /// Longest run of consecutive days with a finished game.
  int get bestStreakDays => _player?.bestStreakDays ?? 0;

  /// Accuracy in each category the player has answered at least one
  /// question in.
  List<CategoryAccuracy> get categoryAccuracy => _categoryAccuracy;

  /// Challenges the player sent to friends, newest first.
  List<Challenge> get sentChallenges => _sentChallenges;

  /// Challenges friends sent to the player, newest first.
  List<Challenge> get receivedChallenges => _receivedChallenges;

  /// The player's finished matches, newest first.
  List<MatchResult> get matchHistory => _matchHistory;

  /// Loads the player and their stats. Calls made while a load is running
  /// share that load instead of starting another one.
  Future<void> load() => _pendingLoad ??= _load().whenComplete(() {
    _pendingLoad = null;
  });

  Future<void> _load() async {
    _isLoading = true;
    _errorMessage = null;
    // The player is kept in memory by the auth repository, so the header
    // and lifetime stats show straight away.
    _player = _authRepository.currentPlayer;
    _notify();

    try {
      // The four requests run at the same time; if any fails, the whole
      // load fails and the catch below reports it.
      final (accuracy, sent, received, history) = await (
        _statsRepository.getCategoryAccuracy(),
        _challengeRepository.getSentChallenges(),
        _challengeRepository.getReceivedChallenges(),
        _statsRepository.getMatchHistory(),
      ).wait;
      _categoryAccuracy = List.unmodifiable(
        accuracy.where((category) => category.total > 0),
      );
      _sentChallenges = _newestFirst(sent);
      _receivedChallenges = _newestFirst(received);
      _matchHistory = List.unmodifiable(
        [...history]..sort((a, b) => b.playedAt.compareTo(a.playedAt)),
      );
      _hasLoaded = true;
    } catch (_) {
      // Keep whatever was shown before; only report the failure.
      _errorMessage = "Couldn't load your stats. Please try again.";
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  static List<Challenge> _newestFirst(List<Challenge> challenges) =>
      List.unmodifiable(
        [...challenges]..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
      );

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
