import '../models/player.dart';
import '../repositories/auth_repository.dart';
import 'mock_data.dart';
import 'mock_delay.dart';

/// In-memory [AuthRepository]. Any non-empty email with a password of at
/// least 6 characters signs in.
class MockAuthRepository implements AuthRepository {
  Player? _player;

  /// Password of the signed-in account, kept so changePassword can check the
  /// current one. In memory only, like the rest of the mock.
  String? _password;

  @override
  Player? get currentPlayer => _player;

  /// The mock forgets its player when the app closes.
  @override
  Future<Player?> restoreSession() async => _player;

  @override
  Future<Player> signIn(String email, String password) async {
    await simulateNetworkDelay();
    if (email.trim().isEmpty || password.length < 6) {
      throw Exception('Invalid email or password.');
    }
    _password = password;
    return _player = MockData.currentPlayer.copyWith(email: email.trim());
  }

  @override
  Future<Player> register(
    String nickname,
    String email,
    String password,
  ) async {
    await simulateNetworkDelay();
    if (nickname.trim().isEmpty ||
        email.trim().isEmpty ||
        password.length < 6) {
      throw Exception('Please fill all fields (password: 6+ characters).');
    }
    // Nickname format is checked by Validators.nickname in the UI. Uniqueness
    // is a server-side rule: the real repository (MS2) rejects a taken
    // nickname by throwing, while this mock accepts every nickname.
    _password = password;
    return _player = Player(
      id: MockData.newId('p'),
      nickname: nickname.trim(),
      email: email.trim(),
    );
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    await simulateNetworkDelay();
    if (email.trim().isEmpty) throw Exception('Email is required.');
  }

  @override
  Future<Player> signInAsGuest() async {
    await simulateNetworkDelay();
    return _player = Player(
      id: MockData.newId('guest'),
      nickname: 'Guest',
      isGuest: true,
    );
  }

  @override
  Future<void> signOut() async {
    await simulateNetworkDelay();
    _player = null;
    _password = null;
  }

  @override
  Future<Player> upgradeGuest(
    String nickname,
    String email,
    String password,
  ) async {
    await simulateNetworkDelay();
    final player = _player;
    if (player == null || !player.isGuest) {
      throw Exception('Only guests can create an account here.');
    }
    if (nickname.trim().isEmpty ||
        email.trim().isEmpty ||
        password.length < 6) {
      throw Exception('Please fill all fields (password: 6+ characters).');
    }
    _password = password;
    // Same id and stats: the guest's progress moves to the new account.
    return _player = player.copyWith(
      nickname: nickname.trim(),
      email: email.trim(),
      isGuest: false,
    );
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await simulateNetworkDelay();
    final player = _player;
    if (player == null || player.isGuest) {
      throw Exception('Please sign in again.');
    }
    if (currentPassword != _password) {
      throw Exception('Current password is incorrect.');
    }
    if (newPassword.length < 6) {
      throw Exception('Password must be at least 6 characters.');
    }
    _password = newPassword;
  }

  @override
  Future<Player> updateProfile({
    required String nickname,
    String? avatarId,
  }) async {
    await simulateNetworkDelay();
    final player = _player;
    if (player == null) throw Exception('Please sign in again.');
    // Like register, the mock accepts any nickname; the real repository (MS2)
    // rejects one that is already taken.
    return _player = player.copyWith(
      nickname: nickname.trim(),
      avatarId: avatarId,
    );
  }
}
