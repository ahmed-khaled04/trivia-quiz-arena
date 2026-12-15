import 'package:firebase_auth/firebase_auth.dart';

import '../models/player.dart';
import 'auth_repository.dart';

/// [AuthRepository] backed by Firebase Authentication.
///
/// Players sign in with an email account or anonymously as a guest; both get
/// a Firebase uid, and a guest keeps theirs when upgrading to an account.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth);

  final FirebaseAuth _auth;

  Player? _player;

  @override
  Player? get currentPlayer => _player;

  @override
  Future<Player> signIn(String email, String password) => _guard(() async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return _player = _playerFrom(credential.user!);
  });

  @override
  Future<Player> register(String nickname, String email, String password) =>
      _guard(() async {
        final credential = await _auth.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        final user = credential.user!;
        try {
          await user.updateDisplayName(nickname.trim());
        } on FirebaseAuthException {
          // Do not leave an account without a nickname behind: the player
          // could not register again with the same email.
          await user.delete();
          rethrow;
        }
        // [user] still holds the old display name, so set it here.
        return _player = _playerFrom(user).copyWith(nickname: nickname.trim());
      });

  @override
  Future<Player> signInAsGuest() => _guard(() async {
    // Returns the same guest if one is already signed in on this device.
    final credential = await _auth.signInAnonymously();
    return _player = _playerFrom(credential.user!);
  });

  @override
  Future<void> signOut() => _guard(() async {
    await _auth.signOut();
    _player = null;
  });

  @override
  Future<Player> updateProfile({required String nickname, String? avatarId}) =>
      _guard(() async {
        final player = _player;
        if (player == null) throw Exception('Please sign in again.');
        await _auth.currentUser?.updateDisplayName(nickname.trim());
        // The avatar is kept in memory until profiles are stored in Firestore.
        return _player = player.copyWith(
          nickname: nickname.trim(),
          avatarId: avatarId,
        );
      });

  @override
  Future<void> sendPasswordReset(String email) => _guard(() async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      // Treated as sent, so the page does not reveal which emails exist.
      if (e.code != 'user-not-found') rethrow;
    }
  });

  @override
  Future<Player> upgradeGuest(String nickname, String email, String password) =>
      _guard(() async {
        final player = _player;
        final user = _auth.currentUser;
        if (player == null || !player.isGuest || user == null) {
          throw Exception('Only guests can create an account here.');
        }
        // Nickname first: if either step fails the player is still a guest
        // and can try again.
        await user.updateDisplayName(nickname.trim());
        // Adds the email to the guest's own user, so the uid stays the same.
        await user.linkWithCredential(
          EmailAuthProvider.credential(email: email.trim(), password: password),
        );
        return _player = player.copyWith(
          nickname: nickname.trim(),
          email: email.trim(),
          isGuest: false,
        );
      });

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) => _guard(() async {
    final user = _auth.currentUser;
    final email = user?.email;
    if (_player == null || user == null || email == null) {
      throw Exception('Please sign in again.');
    }
    // Firebase only changes the password after a recent sign-in, so this
    // both checks the current password and meets that rule.
    try {
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: email, password: currentPassword),
      );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'invalid-credential' || e.code == 'wrong-password') {
        throw Exception('Current password is incorrect.');
      }
      rethrow;
    }
    await user.updatePassword(newPassword);
  });

  static Player _playerFrom(User user) {
    final name = user.displayName?.trim() ?? '';
    return Player(
      id: user.uid,
      // A guest can have a display name left by an unfinished upgrade.
      nickname: user.isAnonymous
          ? 'Guest'
          : name.isEmpty
          ? 'Player'
          : name,
      email: user.email,
      isGuest: user.isAnonymous,
    );
  }

  /// Runs [task] and turns Firebase errors into messages for the player.
  static Future<T> _guard<T>(Future<T> Function() task) async {
    try {
      return await task();
    } on FirebaseAuthException catch (e) {
      throw Exception(_messageFor(e.code));
    }
  }

  static String _messageFor(String code) => switch (code) {
    // One message for all three, so it does not reveal which emails exist.
    'invalid-credential' ||
    'user-not-found' ||
    'wrong-password' => 'Invalid email or password.',
    'invalid-email' => 'Please enter a valid email.',
    'email-already-in-use' ||
    'credential-already-in-use' => 'An account with this email already exists.',
    'weak-password' => 'Please choose a stronger password.',
    'user-disabled' => 'This account has been disabled.',
    'too-many-requests' => 'Too many attempts. Please try again later.',
    'network-request-failed' =>
      'No internet connection. Please check it and try again.',
    'operation-not-allowed' => 'This sign-in method is not enabled.',
    _ => 'Something went wrong. Please try again.',
  };
}
