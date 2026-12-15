import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_async/fake_async.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/models/player.dart';
import 'package:quiz_arena/data/repositories/auth_repository.dart';
import 'package:quiz_arena/data/sync/score_uploader.dart';
import 'package:quiz_arena/data/sync/sync_service.dart';

const _uid = 'uid-ana';
const _week = '2026-W51';

class _FakeAuth implements AuthRepository {
  _FakeAuth(this.currentPlayer);

  @override
  Player? currentPlayer;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

/// Fails every transaction the way Firestore does without a connection.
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

/// Never answers, like a request on a very slow connection.
class _HangingFirestore extends FakeFirebaseFirestore {
  Duration? timeout;

  @override
  Future<T> runTransaction<T>(
    TransactionHandler<T> transactionHandler, {
    Duration timeout = const Duration(seconds: 30),
    int maxAttempts = 5,
  }) {
    this.timeout = timeout;
    return Completer<T>().future.timeout(timeout);
  }
}

void main() {
  late FakeFirebaseFirestore firestore;
  late _FakeAuth auth;
  String? sessionUid;

  FirestoreScoreUploader uploader([FirebaseFirestore? store]) =>
      FirestoreScoreUploader(
        store ?? firestore,
        currentUid: () => sessionUid,
        auth: auth,
      );

  Future<ScoreUploadResult> upload({
    String matchId = 'match-1',
    int score = 500,
    String weekId = _week,
    String? challengeId,
    FirebaseFirestore? store,
  }) => uploader(store).uploadScore(
    matchId: matchId,
    playerId: _uid,
    score: score,
    weekId: weekId,
    challengeId: challengeId,
  );

  Future<Map<String, dynamic>?> global() async =>
      (await firestore.doc('leaderboard_global/$_uid').get()).data();

  Future<Map<String, dynamic>?> weekly([String weekId = _week]) async =>
      (await firestore.doc('leaderboard_weekly/$weekId/scores/$_uid').get())
          .data();

  Future<Map<String, dynamic>?> challenge(String id) async =>
      (await firestore.doc('challenges/$id').get()).data();

  setUp(() {
    firestore = FakeFirebaseFirestore();
    auth = _FakeAuth(const Player(id: _uid, nickname: 'Ana'));
    sessionUid = _uid;
  });

  group('first upload', () {
    test('creates the global and weekly entries', () async {
      expect(await upload(score: 500), ScoreUploadResult.uploaded);

      expect(await global(), {'nickname': 'Ana', 'totalScore': 500});
      expect(await weekly(), {'nickname': 'Ana', 'bestScore': 500});
    });

    test('marks the match as uploaded under the player', () async {
      await upload(matchId: 'match-7', score: 300);

      final marker = await firestore
          .doc('uploaded_matches/${_uid}_match-7')
          .get();
      expect(marker.exists, isTrue);
      expect(marker.data(), containsPair('uid', _uid));
      expect(marker.data(), containsPair('matchId', 'match-7'));
      expect(marker.data(), containsPair('score', 300));
    });

    test('counts a score of zero', () async {
      expect(await upload(score: 0), ScoreUploadResult.uploaded);

      expect(await global(), {'nickname': 'Ana', 'totalScore': 0});
      expect(await weekly(), {'nickname': 'Ana', 'bestScore': 0});
    });
  });

  group('no double counting', () {
    test('the same match uploaded twice is counted once', () async {
      expect(await upload(score: 500), ScoreUploadResult.uploaded);
      expect(await upload(score: 500), ScoreUploadResult.alreadyUploaded);

      expect((await global())!['totalScore'], 500);
    });

    test('another player with the same match id is still counted', () async {
      await upload(matchId: 'match-1', score: 500);
      sessionUid = 'uid-bo';
      auth.currentPlayer = const Player(id: 'uid-bo', nickname: 'Bo');

      final result = await uploader().uploadScore(
        matchId: 'match-1',
        playerId: 'uid-bo',
        score: 200,
        weekId: _week,
      );

      expect(result, ScoreUploadResult.uploaded);
      final bo = await firestore.doc('leaderboard_global/uid-bo').get();
      expect(bo.data(), {'nickname': 'Bo', 'totalScore': 200});
    });
  });

  group('global total', () {
    test('adds every new match', () async {
      await upload(matchId: 'match-1', score: 500);
      await upload(matchId: 'match-2', score: 300, weekId: '2026-W52');

      expect((await global())!['totalScore'], 800);
    });

    test('adds to a total stored as a double', () async {
      await firestore.doc('leaderboard_global/$_uid').set({
        'nickname': 'Ana',
        'totalScore': 1000.0,
      });

      await upload(score: 250);

      expect((await global())!['totalScore'], 1250);
    });

    test('uses the current nickname', () async {
      await upload(matchId: 'match-1');
      auth.currentPlayer = const Player(id: _uid, nickname: 'Ana B');
      await upload(matchId: 'match-2');

      expect((await global())!['nickname'], 'Ana B');
    });
  });

  group('best weekly score', () {
    test('a lower score keeps the best', () async {
      await upload(matchId: 'match-1', score: 800);
      expect(
        await upload(matchId: 'match-2', score: 300),
        ScoreUploadResult.uploaded,
      );

      expect((await weekly())!['bestScore'], 800);
      expect((await global())!['totalScore'], 1100);
    });

    test('a higher score replaces the best', () async {
      await upload(matchId: 'match-1', score: 300);
      await upload(matchId: 'match-2', score: 800);

      expect((await weekly())!['bestScore'], 800);
    });

    test('an equal score keeps the best', () async {
      await upload(matchId: 'match-1', score: 500);
      await upload(matchId: 'match-2', score: 500);

      expect((await weekly())!['bestScore'], 500);
    });

    test('each week has its own best', () async {
      await upload(matchId: 'match-1', score: 900, weekId: '2026-W51');
      await upload(matchId: 'match-2', score: 200, weekId: '2026-W52');

      expect((await weekly('2026-W51'))!['bestScore'], 900);
      expect((await weekly('2026-W52'))!['bestScore'], 200);
    });
  });

  group('challenge', () {
    Future<void> seedChallenge({
      String id = 'ch-1',
      String toUid = _uid,
      String status = 'pending',
      int? receiverScore,
    }) => firestore.doc('challenges/$id').set({
      'fromUid': 'uid-bo',
      'toUid': toUid,
      'status': status,
      'senderScore': 400,
      'receiverScore': receiverScore,
    });

    test('the receiver\'s first attempt completes it', () async {
      await seedChallenge();

      expect(
        await upload(score: 600, challengeId: 'ch-1'),
        ScoreUploadResult.uploaded,
      );

      final data = await challenge('ch-1');
      expect(data!['receiverScore'], 600);
      expect(data['status'], 'completed');
      expect(data['senderScore'], 400);
    });

    test('a second attempt is not counted on the challenge', () async {
      await seedChallenge();
      await upload(matchId: 'match-1', score: 600, challengeId: 'ch-1');

      final result = await upload(
        matchId: 'match-2',
        score: 900,
        challengeId: 'ch-1',
      );

      expect(result, ScoreUploadResult.uploaded);
      expect((await challenge('ch-1'))!['receiverScore'], 600);
      expect((await global())!['totalScore'], 1500);
    });

    test('a challenge sent to someone else is left alone', () async {
      await seedChallenge(toUid: 'uid-bo');

      await upload(score: 600, challengeId: 'ch-1');

      final data = await challenge('ch-1');
      expect(data!['receiverScore'], isNull);
      expect(data['status'], 'pending');
    });

    test('an expired challenge is left alone', () async {
      await seedChallenge(status: 'expired');

      await upload(score: 600, challengeId: 'ch-1');

      expect((await challenge('ch-1'))!['receiverScore'], isNull);
    });

    test('a missing challenge still counts the score', () async {
      expect(
        await upload(score: 600, challengeId: 'gone'),
        ScoreUploadResult.uploaded,
      );

      expect((await global())!['totalScore'], 600);
      expect(await challenge('gone'), isNull);
    });

    test('a challenge in an unknown state is left alone', () async {
      await seedChallenge(status: 'archived');

      expect(
        await upload(score: 600, challengeId: 'ch-1'),
        ScoreUploadResult.uploaded,
      );
      expect((await challenge('ch-1'))!['status'], 'archived');
    });
  });

  group('fails and writes nothing', () {
    Future<void> expectNothingWritten() async {
      expect(await global(), isNull);
      expect(await weekly(), isNull);
      final markers = await firestore.collection('uploaded_matches').get();
      expect(markers.docs, isEmpty);
    }

    test('when nobody is signed in to Firebase', () async {
      sessionUid = null;

      expect(await upload(), ScoreUploadResult.failed);
      await expectNothingWritten();
    });

    test('when Firebase is signed in as someone else', () async {
      sessionUid = 'uid-bo';

      expect(await upload(), ScoreUploadResult.failed);
      await expectNothingWritten();
    });

    test('when the app has no player', () async {
      auth.currentPlayer = null;

      expect(await upload(), ScoreUploadResult.failed);
      await expectNothingWritten();
    });

    test('when the app\'s player is someone else', () async {
      auth.currentPlayer = const Player(id: 'uid-bo', nickname: 'Bo');

      expect(await upload(), ScoreUploadResult.failed);
      await expectNothingWritten();
    });

    test('when Firestore cannot be reached', () async {
      expect(
        await upload(store: _OfflineFirestore()),
        ScoreUploadResult.failed,
      );
    });

    test('when the score is negative', () async {
      expect(await upload(score: -1), ScoreUploadResult.failed);
      await expectNothingWritten();
    });
  });

  test('a slow request gives up after the timeout', () {
    fakeAsync((async) {
      final store = _HangingFirestore();
      ScoreUploadResult? result;
      upload(store: store).then((r) => result = r);

      async.elapse(FirestoreScoreUploader.timeout - const Duration(seconds: 1));
      expect(result, isNull);
      async.elapse(const Duration(seconds: 2));

      expect(store.timeout, FirestoreScoreUploader.timeout);
      expect(result, ScoreUploadResult.failed);
    });
  });
}
