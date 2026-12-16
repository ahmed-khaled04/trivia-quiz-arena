import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/models/challenge.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/data/models/player.dart';
import 'package:quiz_arena/data/models/question.dart';
import 'package:quiz_arena/data/repositories/auth_repository.dart';
import 'package:quiz_arena/data/repositories/firestore_challenge_repository.dart';

const _ana = Player(id: 'uid-ana', nickname: 'Ana');
const _bo = Player(id: 'uid-bo', nickname: 'BoTheBold');
const _cy = Player(id: 'uid-cy', nickname: 'Cyra');

class _FakeAuth implements AuthRepository {
  _FakeAuth(this.currentPlayer);

  @override
  Player? currentPlayer;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

/// Fails every request the way Firestore does without a connection.
class _OfflineFirestore extends FakeFirebaseFirestore {
  @override
  CollectionReference<Map<String, dynamic>> collection(String path) =>
      throw FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');
}

Question _question(String id) => Question(
  id: id,
  category: 'Science & Nature',
  difficulty: Difficulty.hard,
  text: 'Question $id?',
  correctAnswer: 'Right $id',
  incorrectAnswers: ['A $id', 'B $id', 'C $id'],
);

void main() {
  late FakeFirebaseFirestore firestore;
  late _FakeAuth auth;

  FirestoreChallengeRepository repository([FirebaseFirestore? store]) =>
      FirestoreChallengeRepository(store ?? firestore, auth: auth);

  Future<void> addPlayer(Player player) async {
    await firestore.doc('nicknames/${player.nickname.toLowerCase()}').set({
      'uid': player.id,
    });
    await firestore.doc('players/${player.id}').set({
      'nickname': player.nickname,
      'isGuest': false,
    });
  }

  Future<Challenge> send({
    String to = 'BoTheBold',
    List<Question>? questions,
    int senderScore = 400,
    FirebaseFirestore? store,
  }) => repository(store).sendChallenge(
    toNickname: to,
    category: 'Science & Nature',
    difficulty: Difficulty.hard,
    questions: questions ?? [_question('q1'), _question('q2')],
    senderScore: senderScore,
  );

  Future<Map<String, dynamic>> stored(String id) async =>
      (await firestore.doc('challenges/$id').get()).data()!;

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    auth = _FakeAuth(_ana);
    await addPlayer(_ana);
    await addPlayer(_bo);
    await addPlayer(_cy);
  });

  group('sendChallenge', () {
    test('saves the challenge with the exact questions', () async {
      final questions = [_question('q3'), _question('q1'), _question('q2')];

      final challenge = await send(questions: questions, senderScore: 700);

      final data = await stored(challenge.id);
      expect(data['fromUid'], 'uid-ana');
      expect(data['toUid'], 'uid-bo');
      expect(data['fromNickname'], 'Ana');
      expect(data['toNickname'], 'BoTheBold');
      expect(data['category'], 'Science & Nature');
      expect(data['difficulty'], 'hard');
      expect(data['questionCount'], 3);
      expect(data['questions'], [for (final q in questions) q.toJson()]);
      expect(data['senderScore'], 700);
      expect(data['receiverScore'], isNull);
      expect(data['status'], 'pending');
      expect(data['createdAt'], isA<Timestamp>());
    });

    test('returns the new challenge', () async {
      final challenge = await send(senderScore: 700);

      expect(challenge.id, isNotEmpty);
      expect(challenge.fromNickname, 'Ana');
      expect(challenge.toNickname, 'BoTheBold');
      expect(challenge.questionCount, 2);
      expect(challenge.status, ChallengeStatus.pending);
      expect(challenge.senderScore, 700);
      expect(challenge.receiverScore, isNull);
      expect(challenge.direction, ChallengeDirection.sent);
    });

    test('finds the friend without case or spaces', () async {
      final challenge = await send(to: '  bOTHEbold ');

      expect(challenge.toNickname, 'BoTheBold');
      expect((await stored(challenge.id))['toUid'], 'uid-bo');
    });

    test('keeps its own copy of the questions', () async {
      final questions = [_question('q1')];
      final challenge = await send(questions: questions);
      questions.add(_question('q2'));

      expect((await stored(challenge.id))['questionCount'], 1);
    });

    test('an empty question set throws ArgumentError', () {
      expect(send(questions: []), throwsArgumentError);
    });

    test('an unknown nickname throws', () {
      expect(
        send(to: 'Nobody'),
        throwsA(
          isA<Exception>().having(
            (e) => '$e',
            'message',
            contains('No player is called "Nobody"'),
          ),
        ),
      );
    });

    test('a nickname that cannot exist throws, not crashes', () async {
      for (final name in [
        '',
        '  ',
        'a/b',
        'x',
        'has space',
        'way_too_long_name',
      ]) {
        await expectLater(send(to: name), throwsA(isA<Exception>()));
      }
    });

    test('your own nickname throws', () {
      expect(
        send(to: 'ANA'),
        throwsA(
          isA<Exception>().having(
            (e) => '$e',
            'message',
            contains("can't challenge yourself"),
          ),
        ),
      );
    });

    test('a claim pointing at yourself throws', () async {
      await firestore.doc('nicknames/oldana').set({'uid': 'uid-ana'});

      expect(send(to: 'OldAna'), throwsA(isA<Exception>()));
    });

    test('guests and signed-out players cannot send', () async {
      auth.currentPlayer = const Player(
        id: 'uid-g',
        nickname: 'Guest',
        isGuest: true,
      );
      await expectLater(send(), throwsA(isA<Exception>()));

      auth.currentPlayer = null;
      await expectLater(send(), throwsA(isA<Exception>()));

      final all = await firestore.collection('challenges').get();
      expect(all.docs, isEmpty);
    });

    test('throws when Firestore cannot be reached', () {
      expect(send(store: _OfflineFirestore()), throwsA(isA<Exception>()));
    });
  });
}
