import 'package:firebase_auth/firebase_auth.dart';

import '../local/player_dao.dart';
import '../models/player.dart';
import '../remote/player_profile_store.dart';
import 'auth_repository.dart';

/// [AuthRepository] backed by Firebase Authentication, with the player's
/// profile (nickname, avatar and stats) in Firestore and a copy of it in
/// SQLite for when there is no connection.
///
/// Players sign in with an email account or anonymously as a guest; both get
/// a Firebase uid, and a guest keeps theirs when upgrading to an account.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth, this._profiles, this._playerDao);

  final FirebaseAuth _auth;
  final PlayerProfileStore _profiles;
  final PlayerDao _playerDao;

  /// How long the app waits for Firestore at startup before it uses the copy
  /// saved on the device.
  static const _restoreTimeout = Duration(seconds: 4);

  Player? _player;

  @override
  Player? get currentPlayer => _player;

  @override
  Future<Player?> restoreSession() async {
    final user = await _auth.authStateChanges().first;
    if (user == null) return null;
    try {
      return await _remember(await _loadProfile(user).timeout(_restoreTimeout));
    } on Exception {
      // Offline or too slow: Firebase still knows who is signed in.
      return _player = await _findSaved(user.uid) ?? _playerFrom(user);
    }
  }

  @override
  Future<Player> signIn(String email, String password) => _guard(() async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return _remember(await _loadProfile(credential.user!));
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
          // [user] still holds the old display name, so set it here.
          final player = _playerFrom(user).copyWith(nickname: nickname.trim());
          await _profiles.create(player);
          return await _remember(player);
        } on Exception {
          // Do not leave a half-made account behind: the player could not
          // register again with the same email.
          try {
            await user.delete();
          } on FirebaseAuthException {
            // Signing in later creates the missing profile instead.
          }
          rethrow;
        }
      });

  @override
  Future<Player> signInAsGuest() => _guard(() async {
    // Returns the same guest if one is already signed in on this device.
    final credential = await _auth.signInAnonymously();
    return _remember(await _loadProfile(credential.user!));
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
        final updated = player.copyWith(
          nickname: nickname.trim(),
          avatarId: avatarId,
        );
        await _profiles.updateDetails(updated);
        return _remember(updated);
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
        // Nickname first: if any step fails the player is still a guest and
        // can try again.
        await _profiles.reserveNickname(user.uid, nickname);
        try {
          await user.updateDisplayName(nickname.trim());
          // Adds the email to the guest's own user, so the uid stays the same.
          await user.linkWithCredential(
            EmailAuthProvider.credential(
              email: email.trim(),
              password: password,
            ),
          );
        } on FirebaseAuthException {
          try {
            await _profiles.releaseNickname(user.uid, nickname);
          } on FirebaseException {
            // Still theirs, so trying again with the same nickname works.
          }
          rethrow;
        }
        final upgraded = player.copyWith(
          nickname: nickname.trim(),
          email: email.trim(),
          isGuest: false,
        );
        try {
          await _profiles.updateDetails(upgraded);
        } on FirebaseException {
          // The account exists by now, so this is not a failed upgrade. The
          // next sign-in repairs the profile (see [_loadProfile]).
        }
        return _remember(upgraded);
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

  /// Makes [player] the signed-in player and saves a copy on the device.
  Future<Player> _remember(Player player) async {
    _player = player;
    try {
      await _playerDao.save(player);
    } catch (_) {
      // Only the offline copy is missing, so signing in still succeeds.
    }
    return player;
  }

  Future<Player?> _findSaved(String uid) async {
    try {
      return await _playerDao.find(uid);
    } catch (_) {
      return null;
    }
  }

  Future<Player> _loadProfile(User user) async {
    final player = _playerFrom(user);
    final profile = await _profiles.loadOrCreate(player);
    if (!profile.isGuest || player.isGuest) return profile;

    // The guest was upgraded but their profile was not updated.
    final repaired = profile.copyWith(
      nickname: player.nickname,
      isGuest: false,
    );
    await _profiles.updateDetails(repaired);
    return repaired;
  }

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
    } on FirebaseException catch (e) {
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
    'network-request-failed' || 'unavailable' || 'deadline-exceeded' =>
      'No internet connection. Please check it and try again.',
    'operation-not-allowed' => 'This sign-in method is not enabled.',
    _ => 'Something went wrong. Please try again.',
  };
}
