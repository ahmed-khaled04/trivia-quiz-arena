import 'dart:async';

import 'package:quiz_arena/data/models/player.dart';
import 'package:quiz_arena/data/repositories/auth_repository.dart';

/// Controllable [AuthRepository] for tests: no delays, records every call,
/// can throw [error], and can hold calls open until [release] is called.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.error, Player? initialPlayer})
    : _player = initialPlayer;

  static const player = Player(id: 'p1', nickname: 'tester');
  static const guest = Player(id: 'g1', nickname: 'Guest', isGuest: true);

  /// Thrown by every operation while non-null.
  Object? error;

  /// Names of the operations called, in order.
  final calls = <String>[];

  Player? _player;
  Completer<void>? _gate;

  /// Makes the following calls wait until [release].
  void hold() => _gate = Completer<void>();

  /// Lets held calls finish.
  void release() {
    _gate?.complete();
    _gate = null;
  }

  Future<void> _step(String name) async {
    calls.add(name);
    final gate = _gate;
    if (gate != null) await gate.future;
    final e = error;
    if (e != null) throw e;
  }

  @override
  Player? get currentPlayer => _player;

  /// Player that [restoreSession] brings back.
  Player? savedPlayer;

  @override
  Future<Player?> restoreSession() async {
    final gate = _gate;
    if (gate != null) await gate.future;
    final e = error;
    if (e != null) throw e;
    return _player ??= savedPlayer;
  }

  @override
  Future<Player> signIn(String email, String password) async {
    await _step('signIn');
    return _player = player;
  }

  @override
  Future<Player> register(
    String nickname,
    String email,
    String password,
  ) async {
    await _step('register');
    return _player = Player(id: 'p2', nickname: nickname);
  }

  @override
  Future<void> sendPasswordReset(String email) => _step('sendPasswordReset');

  @override
  Future<Player> signInAsGuest() async {
    await _step('signInAsGuest');
    return _player = guest;
  }

  @override
  Future<void> signOut() async {
    await _step('signOut');
    _player = null;
  }

  @override
  Future<Player> upgradeGuest(
    String nickname,
    String email,
    String password,
  ) async {
    await _step('upgradeGuest');
    return _player = (_player ?? guest).copyWith(
      nickname: nickname,
      email: email,
      isGuest: false,
    );
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) => _step('changePassword');

  @override
  Future<Player> updateProfile({
    required String nickname,
    String? avatarId,
  }) async {
    await _step('updateProfile');
    return _player = (_player ?? player).copyWith(
      nickname: nickname,
      avatarId: avatarId,
    );
  }
}
