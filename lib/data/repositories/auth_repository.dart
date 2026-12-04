import '../models/player.dart';

/// Handles sign-in, registration and the current player session.
abstract interface class AuthRepository {
  /// The signed-in player, or null when signed out.
  Player? get currentPlayer;

  /// Signs in with email and password. Throws [Exception] on bad credentials.
  Future<Player> signIn(String email, String password);

  /// Creates an account and signs in.
  Future<Player> register(String nickname, String email, String password);

  /// Sends a password reset email.
  Future<void> sendPasswordReset(String email);

  /// Starts a guest session without an account.
  Future<Player> signInAsGuest();

  Future<void> signOut();
}
