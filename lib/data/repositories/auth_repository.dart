import '../models/player.dart';

/// Handles sign-in, registration and the current player session.
abstract interface class AuthRepository {
  /// The signed-in player, or null when signed out.
  Player? get currentPlayer;

  /// Brings back the player who was signed in when the app was last closed,
  /// also without a connection. Returns null when nobody was.
  Future<Player?> restoreSession();

  /// Signs in with email and password. Throws [Exception] on bad credentials.
  Future<Player> signIn(String email, String password);

  /// Creates an account and signs in.
  Future<Player> register(String nickname, String email, String password);

  /// Sends a password reset email.
  Future<void> sendPasswordReset(String email);

  /// Starts a guest session without an account.
  Future<Player> signInAsGuest();

  Future<void> signOut();

  /// Saves changes to the signed-in player's profile and returns the updated
  /// player. Throws [Exception] when no one is signed in or the change is
  /// rejected (e.g. the nickname is already taken, in MS2).
  /// A null [avatarId] keeps the current avatar.
  Future<Player> updateProfile({required String nickname, String? avatarId});

  /// Turns the current guest into a real account, keeping their id and
  /// progress. Throws [Exception] when the player is not a guest or the
  /// details are rejected (e.g. the email is already used, in MS2).
  Future<Player> upgradeGuest(String nickname, String email, String password);

  /// Replaces the signed-in player's password. Throws [Exception] when
  /// [currentPassword] is wrong or the player is a guest.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });
}
