import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_async/fake_async.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/local/player_dao.dart';
import 'package:quiz_arena/data/models/player.dart';
import 'package:quiz_arena/data/remote/player_profile_store.dart';
import 'package:quiz_arena/data/repositories/firebase_auth_repository.dart';

class _FakeUser implements User {
  @override
  String get uid => 'ana';
  @override
  String? get displayName => 'Ana';
  @override
  String? get email => 'ana@example.com';
  @override
  bool get isAnonymous => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _FakeFirebaseAuth implements FirebaseAuth {
  _FakeFirebaseAuth(this.user);

  final User? user;

  @override
  Stream<User?> authStateChanges() => Stream.value(user);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _FakePlayerDao implements PlayerDao {
  final players = <String, Player>{};
  bool broken = false;

  @override
  Future<void> save(Player player) async {
    if (broken) throw StateError('Database access is suspended.');
    players[player.id] = player;
  }

  @override
  Future<Player?> find(String id) async {
    if (broken) throw StateError('Database access is suspended.');
    return players[id];
  }
}

/// Never answers, like Firestore on a very bad connection.
class _HangingFirestore extends FakeFirebaseFirestore {
  @override
  Future<T> runTransaction<T>(
    TransactionHandler<T> transactionHandler, {
    Duration timeout = const Duration(seconds: 30),
    int maxAttempts = 5,
  }) => Completer<T>().future;
}

class _OfflineFirestore extends FakeFirebaseFirestore {
  @override
  Future<T> runTransaction<T>(
    TransactionHandler<T> transactionHandler, {
    Duration timeout = const Duration(seconds: 30),
    int maxAttempts = 5,
  }) => Future.error(
    FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
  );
}

void main() {
  const saved = Player(
    id: 'ana',
    nickname: 'SavedAna',
    email: 'ana@example.com',
    totalScore: 100,
  );
  late _FakePlayerDao dao;

  setUp(() => dao = _FakePlayerDao());

  FirebaseAuthRepository repository(
    FakeFirebaseFirestore firestore, {
    bool signedIn = true,
  }) => FirebaseAuthRepository(
    _FakeFirebaseAuth(signedIn ? _FakeUser() : null),
    PlayerProfileStore(firestore),
    dao,
  );

  test('nobody is restored after signing out', () async {
    dao.players['ana'] = saved;
    final auth = repository(FakeFirebaseFirestore(), signedIn: false);

    expect(await auth.restoreSession(), isNull);
    expect(auth.currentPlayer, isNull);
  });

  test('online, the newest profile is used and saved', () async {
    dao.players['ana'] = saved;
    final firestore = FakeFirebaseFirestore();
    await firestore.collection('players').doc('ana').set({
      'nickname': 'NewAna',
      'totalScore': 250,
    });
    final auth = repository(firestore);

    final player = await auth.restoreSession();

    expect(player?.nickname, 'NewAna');
    expect(player?.totalScore, 250);
    expect(auth.currentPlayer, player);
    expect(dao.players['ana'], player);
  });

  test('offline, the saved copy is used', () async {
    dao.players['ana'] = saved;
    final auth = repository(_OfflineFirestore());

    expect(await auth.restoreSession(), saved);
    expect(auth.currentPlayer, saved);
  });

  test('a connection that never answers does not block the app', () {
    dao.players['ana'] = saved;
    fakeAsync((async) {
      Player? player;
      repository(_HangingFirestore())
          .restoreSession()
          .then((value) => player = value);

      async.elapse(const Duration(seconds: 3));
      expect(player, isNull);
      async.elapse(const Duration(seconds: 2));
      expect(player, saved);
    });
  });

  test('offline without a saved copy, the player stays signed in', () async {
    final player = await repository(_OfflineFirestore()).restoreSession();

    expect(player?.id, 'ana');
    expect(player?.nickname, 'Ana');
  });

  test('a broken local database does not stop the session', () async {
    dao.broken = true;

    expect(
      (await repository(FakeFirebaseFirestore()).restoreSession())?.id,
      'ana',
    );
    expect((await repository(_OfflineFirestore()).restoreSession())?.id, 'ana');
  });
}
