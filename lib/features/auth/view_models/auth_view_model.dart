import 'package:flutter/foundation.dart';

import '../../../data/models/player.dart';
import '../../../data/repositories/auth_repository.dart';

/// The auth operation currently running, so each screen can show a spinner
/// on the button the player actually pressed.
enum AuthAction {
  signIn,
  register,
  passwordReset,
  guest,
  signOut,
  updateProfile,
  changePassword,
  upgradeGuest,
}

/// App-wide session state: the signed-in player plus loading / error state
/// for the auth screens.
///
/// Every action returns `true` on success so views can navigate; on failure
/// it returns `false` and [errorMessage] holds text that can be shown to the
/// player as-is.
class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._repository) : _currentPlayer = _repository.currentPlayer;

  final AuthRepository _repository;

  Player? _currentPlayer;
  AuthAction? _pendingAction;
  String? _errorMessage;

  static const _genericError = 'Something went wrong. Please try again.';

  /// The signed-in player (a guest counts), or null when signed out.
  Player? get currentPlayer => _currentPlayer;
  bool get isSignedIn => _currentPlayer != null;
  bool get isGuest => _currentPlayer?.isGuest ?? false;

  /// The running operation, or null when idle.
  AuthAction? get pendingAction => _pendingAction;
  bool get isLoading => _pendingAction != null;

  /// Message from the last failed operation. Every new operation clears it
  /// before running, so views never show a stale error.
  String? get errorMessage => _errorMessage;

  /// Signs the last player back in when the app starts. Does nothing when
  /// nobody was signed in or it fails; the player can still log in.
  Future<void> restoreSession() async {
    if (_currentPlayer != null) return;
    try {
      final player = await _repository.restoreSession();
      if (player == null) return;
      _currentPlayer = player;
      notifyListeners();
    } on Exception {
      // Stays signed out.
    }
  }

  Future<bool> signIn(String email, String password) =>
      _run(AuthAction.signIn, () async {
        _currentPlayer = await _repository.signIn(email.trim(), password);
      });

  Future<bool> register(String nickname, String email, String password) =>
      _run(AuthAction.register, () async {
        _currentPlayer = await _repository.register(
          nickname.trim(),
          email.trim(),
          password,
        );
      });

  Future<bool> sendPasswordReset(String email) => _run(
    AuthAction.passwordReset,
    () => _repository.sendPasswordReset(email.trim()),
  );

  Future<bool> continueAsGuest() => _run(AuthAction.guest, () async {
    _currentPlayer = await _repository.signInAsGuest();
  });

  Future<bool> signOut() => _run(AuthAction.signOut, () async {
    await _repository.signOut();
    _currentPlayer = null;
  });

  /// Saves a new nickname for the signed-in player.
  Future<bool> updateNickname(String nickname) =>
      updateProfile(nickname: nickname);

  /// Saves the signed-in player's nickname and, when given, their avatar.
  Future<bool> updateProfile({required String nickname, String? avatarId}) =>
      _run(AuthAction.updateProfile, () async {
        _currentPlayer = await _repository.updateProfile(
          nickname: nickname.trim(),
          avatarId: avatarId,
        );
      });

  /// Turns the current guest into a real account without losing progress.
  Future<bool> upgradeGuest(String nickname, String email, String password) =>
      _run(AuthAction.upgradeGuest, () async {
        _currentPlayer = await _repository.upgradeGuest(
          nickname.trim(),
          email.trim(),
          password,
        );
      });

  /// Replaces the signed-in player's password.
  Future<bool> changePassword(String currentPassword, String newPassword) =>
      _run(
        AuthAction.changePassword,
        () => _repository.changePassword(
          currentPassword: currentPassword,
          newPassword: newPassword,
        ),
      );

  /// Runs [task] with loading / error bookkeeping. Ignores the call (returns
  /// false) while another operation is still running.
  Future<bool> _run(AuthAction action, Future<void> Function() task) async {
    if (isLoading) return false;
    _pendingAction = action;
    _errorMessage = null;
    notifyListeners();
    try {
      await task();
      return true;
    } on Exception catch (e) {
      _errorMessage = _friendlyMessage(e);
      return false;
    } finally {
      _pendingAction = null;
      notifyListeners();
    }
  }

  /// Turns `Exception: Invalid email or password.` into the bare sentence.
  static String _friendlyMessage(Exception e) {
    const prefix = 'Exception: ';
    var text = e.toString();
    if (text.startsWith(prefix)) text = text.substring(prefix.length);
    text = text.trim();
    return text.isEmpty || text == 'Exception' ? _genericError : text;
  }
}
