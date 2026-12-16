import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/models/challenge.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/data/models/player.dart';
import 'package:quiz_arena/data/models/question.dart';
import 'package:quiz_arena/data/repositories/auth_repository.dart';
import 'package:quiz_arena/data/repositories/firestore_challenge_repository.dart';
import 'package:quiz_arena/data/sync/score_uploader.dart';
import 'package:quiz_arena/data/sync/sync_service.dart';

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

/// Fails the first request for challenges, then answers from what is stored,
/// like a server read that fails and the device's copy that still works.
class _FlakyFirestore extends FakeFirebaseFirestore {
  var _failed = false;

  @override
  CollectionReference<Map<String, dynamic>> collection(String path) {
    if (path == 'challenges' && !_failed) {
      _failed = true;
      throw FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');
    }
    return super.collection(path);
  }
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

  group('challenge lists', () {
    test('the sender sees it as sent, the receiver as received', () async {
      final sent = await send();

      final anaSent = await repository().getSentChallenges();
      final anaReceived = await repository().getReceivedChallenges();
      auth.currentPlayer = _bo;
      final boSent = await repository().getSentChallenges();
      final boReceived = await repository().getReceivedChallenges();

      expect(anaSent.single.id, sent.id);
      expect(anaSent.single.direction, ChallengeDirection.sent);
      expect(anaSent.single.opponentNickname, 'BoTheBold');
      expect(anaReceived, isEmpty);
      expect(boSent, isEmpty);
      expect(boReceived.single.id, sent.id);
      expect(boReceived.single.direction, ChallengeDirection.received);
      expect(boReceived.single.opponentNickname, 'Ana');
    });

    test('reads every field back', () async {
      final sent = await send(senderScore: 650);

      final challenge = (await repository().getSentChallenges()).single;

      expect(challenge.fromNickname, 'Ana');
      expect(challenge.toNickname, 'BoTheBold');
      expect(challenge.category, 'Science & Nature');
      expect(challenge.difficulty, Difficulty.hard);
      expect(challenge.questionCount, 2);
      expect(challenge.status, ChallengeStatus.pending);
      expect(challenge.senderScore, 650);
      expect(challenge.receiverScore, isNull);
      expect(challenge, sent);
    });

    test('shows the receiver\'s result once it is in', () async {
      final sent = await send();
      await firestore.doc('challenges/${sent.id}').update({
        'receiverScore': 900,
        'status': 'completed',
      });

      final challenge = (await repository().getSentChallenges()).single;

      expect(challenge.receiverScore, 900);
      expect(challenge.status, ChallengeStatus.completed);
    });

    test('only shows the player\'s own challenges', () async {
      await send();
      auth.currentPlayer = _cy;

      expect(await repository().getSentChallenges(), isEmpty);
      expect(await repository().getReceivedChallenges(), isEmpty);
    });

    test('lists several challenges', () async {
      await send();
      await send(to: 'Cyra');

      final sent = await repository().getSentChallenges();

      expect(
        sent.map((c) => c.toNickname),
        unorderedEquals(['BoTheBold', 'Cyra']),
      );
    });

    test('leaves out broken documents', () async {
      await send();
      await firestore.collection('challenges').add({
        'fromUid': 'uid-ana',
        'toUid': 'uid-cy',
        'status': 'archived',
      });

      expect(await repository().getSentChallenges(), hasLength(1));
    });

    test('is empty when signed out', () async {
      await send();
      auth.currentPlayer = null;

      expect(await repository().getSentChallenges(), isEmpty);
      expect(await repository().getReceivedChallenges(), isEmpty);
    });

    test('uses the device copy when the server read fails', () async {
      final flaky = _FlakyFirestore();
      await flaky.doc('challenges/c1').set({
        'fromUid': 'uid-ana',
        'toUid': 'uid-bo',
        'fromNickname': 'Ana',
        'toNickname': 'BoTheBold',
        'category': 'Science & Nature',
        'difficulty': 'hard',
        'questionCount': 1,
        'questions': [_question('q1').toJson()],
        'senderScore': 300,
        'receiverScore': null,
        'status': 'pending',
        'createdAt': Timestamp.fromDate(DateTime(2026, 12, 1)),
      });

      final sent = await repository(flaky).getSentChallenges();

      expect(sent.single.id, 'c1');
      expect(sent.single.createdAt, DateTime(2026, 12, 1));
    });

    test('is empty instead of failing when offline', () async {
      final offline = repository(_OfflineFirestore());

      expect(await offline.getSentChallenges(), isEmpty);
      expect(await offline.getReceivedChallenges(), isEmpty);
    });
  });

  group('getChallengeQuestions', () {
    test('returns the exact questions in order', () async {
      final questions = [_question('q3'), _question('q1'), _question('q2')];
      final sent = await send(questions: questions);
      auth.currentPlayer = _bo;

      final loaded = await repository().getChallengeQuestions(sent.id);

      expect(loaded.map((q) => q.id), ['q3', 'q1', 'q2']);
      expect(loaded.first.text, 'Question q3?');
      expect(loaded.first.correctAnswer, 'Right q3');
      expect(loaded.first.incorrectAnswers, ['A q3', 'B q3', 'C q3']);
      expect(loaded.first.difficulty, Difficulty.hard);
      expect(loaded.first.options, questions.first.options);
    });

    test('is empty for an unknown challenge', () async {
      expect(await repository().getChallengeQuestions('nope'), isEmpty);
      expect(await repository().getChallengeQuestions(''), isEmpty);
      expect(await repository().getChallengeQuestions('a/b'), isEmpty);
    });

    test('throws when Firestore cannot be reached', () {
      expect(
        repository(_OfflineFirestore()).getChallengeQuestions('c1'),
        throwsA(isA<FirebaseException>()),
      );
    });
  });

  test('the score uploader completes a sent challenge once', () async {
    final sent = await send(senderScore: 400);
    auth.currentPlayer = _bo;
    final uploader = FirestoreScoreUploader(
      firestore,
      currentUid: () => _bo.id,
      auth: auth,
    );

    Future<ScoreUploadResult> play(String matchId, int score) =>
        uploader.uploadScore(
          matchId: matchId,
          playerId: _bo.id,
          score: score,
          weekId: '2026-W51',
          challengeId: sent.id,
        );

    expect(await play('match-1', 650), ScoreUploadResult.uploaded);
    expect(await play('match-2', 990), ScoreUploadResult.uploaded);

    final received = (await repository().getReceivedChallenges()).single;
    expect(received.status, ChallengeStatus.completed);
    expect(received.receiverScore, 650);
  });
}
