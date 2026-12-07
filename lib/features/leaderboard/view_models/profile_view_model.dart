import 'package:flutter/foundation.dart';

import '../../../data/models/player.dart';
import '../../../data/repositories/auth_repository.dart';

/// State of the Profile tab: the signed-in player's nickname and lifetime
/// stats.
///
/// Screen-scoped: ProfileView creates it and calls [load] once.
class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel(this._authRepository);

  /// Name shown when nobody is signed in.
  static const guestName = 'Guest';

  final AuthRepository _authRepository;

  Player? _player;
  bool _disposed = false;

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

  /// Reads the signed-in player. The player is kept in memory by the auth
  /// repository, so nothing is fetched.
  void load() {
    _player = _authRepository.currentPlayer;
    _notify();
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
