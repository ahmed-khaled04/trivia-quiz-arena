import 'package:flutter/foundation.dart';

import '../../../data/models/daily_challenge.dart';
import '../../../data/models/player.dart';
import '../../../data/remote/api_exception.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/quiz_repository.dart';

/// State of the Home tab: the signed-in player, their streak and today's
/// daily challenge.
///
/// Screen-scoped: HomeView creates it and calls [load] once.
class HomeViewModel extends ChangeNotifier {
  HomeViewModel({required this._quizRepository, required this._authRepository});

  /// Name shown when nobody is signed in yet.
  static const guestName = 'Guest';

  final QuizRepository _quizRepository;
  final AuthRepository _authRepository;

  bool _isLoading = false;
  String? _errorMessage;
  DailyChallenge? _dailyChallenge;
  Player? _player;
  Future<void>? _pendingLoad;
  bool _disposed = false;

  bool get isLoading => _isLoading;

  /// User-facing error from the last load, or null when it succeeded.
  String? get errorMessage => _errorMessage;

  DailyChallenge? get dailyChallenge => _dailyChallenge;

  /// True once a daily challenge has been loaded at least once.
  bool get hasData => _dailyChallenge != null;

  /// The player's nickname, or [guestName] when signed out.
  String get displayName {
    final name = _player?.nickname.trim() ?? '';
    return name.isEmpty ? guestName : name;
  }

  /// First letter of [displayName], upper-cased, for the avatar.
  String get avatarInitial =>
      String.fromCharCode(displayName.runes.first).toUpperCase();

  int get currentStreakDays => _player?.currentStreakDays ?? 0;
  int get bestStreakDays => _player?.bestStreakDays ?? 0;
  int get totalScore => _player?.totalScore ?? 0;

  /// Encouraging line under the streak numbers.
  String get streakMessage {
    final current = currentStreakDays;
    final best = bestStreakDays;
    if (current == 0) return 'Play a game today to start a streak!';
    if (current >= best) return "You're on your best streak ever. Keep going!";
    final toBeat = best - current + 1;
    return '$toBeat more ${toBeat == 1 ? 'day' : 'days'} to beat your best!';
  }

  /// Loads the player and the daily challenge. Calls made while a load is
  /// running share that load instead of starting another one.
  Future<void> load() => _pendingLoad ??= _load().whenComplete(() {
    _pendingLoad = null;
  });

  /// Reloads everything (pull-to-refresh, retry button).
  Future<void> refresh() => load();

  Future<void> _load() async {
    _isLoading = true;
    _errorMessage = null;
    // The player is in memory, so show the greeting/streak straight away.
    _player = _authRepository.currentPlayer;
    _notify();

    try {
      _dailyChallenge = await _quizRepository.getDailyChallenge();
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = "Couldn't load today's challenge. Please try again.";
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
