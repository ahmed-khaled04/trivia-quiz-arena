import 'package:flutter/foundation.dart';

import '../../../data/models/category_accuracy.dart';
import '../../../data/models/player.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/player_stats_repository.dart';

/// State of the Profile tab: the signed-in player's nickname, lifetime
/// stats and accuracy per category.
///
/// Screen-scoped: ProfileView creates it and calls [load] once.
class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel({
    required this._authRepository,
    required this._statsRepository,
  });

  /// Name shown when nobody is signed in.
  static const guestName = 'Guest';

  final AuthRepository _authRepository;
  final PlayerStatsRepository _statsRepository;

  Player? _player;
  bool _isLoading = false;
  String? _errorMessage;
  bool _hasLoaded = false;
  List<CategoryAccuracy> _categoryAccuracy = const [];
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
      final accuracy = await _statsRepository.getCategoryAccuracy();
      _categoryAccuracy = List.unmodifiable(
        accuracy.where((category) => category.total > 0),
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

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
