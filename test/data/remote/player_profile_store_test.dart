import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/models/player.dart';
import 'package:quiz_arena/data/remote/player_profile_store.dart';

const _ana = Player(id: 'ana', nickname: 'Ana', email: 'ana@example.com');
const _guest = Player(id: 'g1', nickname: 'Guest', isGuest: true);

/// Replaces errors thrown inside a transaction with an unknown one, as can
/// happen on Android, so the store must not report "taken" that way.
class _AndroidLikeFirestore extends FakeFirebaseFirestore {
  @override
  Future<T> runTransaction<T>(
    TransactionHandler<T> transactionHandler, {
    Duration timeout = const Duration(seconds: 30),
    int maxAttempts = 5,
  }) async {
    try {
      return await super.runTransaction(
        transactionHandler,
        timeout: timeout,
        maxAttempts: maxAttempts,
      );
    } on Exception {
      throw FirebaseException(plugin: 'cloud_firestore', code: 'unknown');
    }
  }
}

final _throwsTaken = throwsA(
  isA<Exception>().having((e) => '$e', 'message', contains('is taken')),
);

void main() {
  late FakeFirebaseFirestore firestore;
  late PlayerProfileStore store;

  setUp(() {
    firestore = _AndroidLikeFirestore();
    store = PlayerProfileStore(firestore);
  });

  Future<String?> ownerOf(String key) async =>
      (await firestore.collection('nicknames').doc(key).get()).data()?['uid']
          as String?;

  Future<Map<String, dynamic>?> profileOf(String uid) async =>
      (await firestore.collection('players').doc(uid).get()).data();

  test('registering claims the nickname and leaves the email out', () async {
    await store.create(_ana);

    expect(await ownerOf('ana'), 'ana');
    final profile = await profileOf('ana');
    expect(profile?['nickname'], 'Ana');
    expect(profile, isNot(contains('email')));
  });

  test('registering with a taken nickname fails, ignoring case', () async {
    await store.create(_ana);

    await expectLater(
      store.create(const Player(id: 'bob', nickname: 'ANA')),
      _throwsTaken,
    );
    expect(await ownerOf('ana'), 'ana');
    expect(await profileOf('bob'), isNull);
  });

  test('changing the nickname claims the new one and frees the old', () async {
    await store.create(_ana);

    await store.updateDetails(_ana.copyWith(nickname: 'Anna'));

    expect(await ownerOf('anna'), 'ana');
    expect(await ownerOf('ana'), isNull);
    expect((await profileOf('ana'))?['nickname'], 'Anna');
  });

  test('changing to a taken nickname changes nothing', () async {
    await store.create(_ana);
    await store.create(const Player(id: 'bob', nickname: 'Bob'));

    await expectLater(
      store.updateDetails(_ana.copyWith(nickname: 'bob')),
      _throwsTaken,
    );
    expect(await ownerOf('ana'), 'ana');
    expect(await ownerOf('bob'), 'bob');
    expect((await profileOf('ana'))?['nickname'], 'Ana');
  });

  test('changing only capitals or the avatar keeps the claim', () async {
    await store.create(_ana);

    await store.updateDetails(_ana.copyWith(nickname: 'ANA', avatarId: 'fox'));

    expect(await ownerOf('ana'), 'ana');
    expect((await profileOf('ana'))?['nickname'], 'ANA');
    expect((await profileOf('ana'))?['avatarId'], 'fox');
  });

  test('signing in claims the nickname of an older account', () async {
    await firestore.collection('players').doc('ana').set({'nickname': 'Ana'});

    final player = await store.loadOrCreate(_ana);

    expect(player, _ana);
    expect(await ownerOf('ana'), 'ana');
  });

  test('an older account can sign in when its nickname is taken', () async {
    await store.create(const Player(id: 'bob', nickname: 'Ana'));
    await firestore.collection('players').doc('ana').set({'nickname': 'Ana'});

    expect((await store.loadOrCreate(_ana)).nickname, 'Ana');
    expect(await ownerOf('ana'), 'bob');
  });

  test('a new profile gets a free nickname when its own is taken', () async {
    await store.create(const Player(id: 'bob', nickname: 'Ana'));

    final player = await store.loadOrCreate(_ana);

    expect(player.nickname, 'Player_ana');
    expect(await ownerOf('player_ana'), 'ana');
    expect(await ownerOf('ana'), 'bob');
    expect((await profileOf('ana'))?['nickname'], 'Player_ana');
  });

  test('guests get a profile but do not claim "Guest"', () async {
    await store.loadOrCreate(_guest);

    expect((await profileOf('g1'))?['isGuest'], isTrue);
    expect(await ownerOf('guest'), isNull);
  });

  test('a guest upgrades with a reserved nickname', () async {
    await store.loadOrCreate(_guest);

    await store.reserveNickname('g1', 'Gina');
    await store.updateDetails(
      _guest.copyWith(nickname: 'Gina', isGuest: false),
    );

    expect(await ownerOf('gina'), 'g1');
    expect((await profileOf('g1'))?['isGuest'], isFalse);
  });

  test('a reserved nickname can only be released by its owner', () async {
    await store.reserveNickname('g1', 'Gina');
    await expectLater(store.reserveNickname('ana', 'gina'), _throwsTaken);

    await store.releaseNickname('ana', 'Gina');
    expect(await ownerOf('gina'), 'g1');

    await store.releaseNickname('g1', 'Gina');
    expect(await ownerOf('gina'), isNull);
  });
}
