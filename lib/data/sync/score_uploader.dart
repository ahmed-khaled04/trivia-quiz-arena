import 'dart:async';
import 'dart:developer' as developer;

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/challenge.dart';
import '../repositories/auth_repository.dart';
import 'score_upload_rules.dart';
import 'sync_service.dart';

/// Uploads queued scores to the Firestore leaderboards for the
/// [SyncService].
///
/// Each upload is one transaction that reads what is stored, asks
/// [ScoreUploadRules.plan] what to write and writes it. Firestore reruns the
/// transaction when another upload changes the same documents, so the rules
/// hold even when two uploads race or one is retried.
///
/// Documents:
/// - `uploaded_matches/{uid}_{matchId}`: proof the match was counted. The id
///   includes the uid because match ids are only unique on one device.
/// - `leaderboard_global/{uid}`: `nickname`, `totalScore`.
/// - `leaderboard_weekly/{weekId}/scores/{uid}`: `nickname`, `bestScore`.
/// - `challenges/{id}`: `receiverScore` and `status` on the receiver's first
///   finished attempt.
class FirestoreScoreUploader implements PendingScoreUploader {
  FirestoreScoreUploader(
    this._firestore, {
    required this._currentUid,
    required this._auth,
  });

  final FirebaseFirestore _firestore;

  /// The uid of the signed-in Firebase session, checked before each upload.
  final String? Function() _currentUid;

  /// Gives the nickname shown on the leaderboards.
  final AuthRepository _auth;

  /// Transactions fail when there is no connection; this bounds a slow one.
  static const timeout = Duration(seconds: 15);

  @override
  Future<ScoreUploadResult> upload(PendingScore score) => uploadScore(
    matchId: score.matchId,
    playerId: score.playerId,
    score: score.score,
    weekId: score.weekId,
    challengeId: score.challengeId,
  );

  /// Uploads one finished match worth [score] for [playerId].
  ///
  /// Returns [ScoreUploadResult.alreadyUploaded] when the match was counted
  /// before, and [ScoreUploadResult.failed] when the session is not
  /// [playerId] or Firestore cannot be reached, so the queue keeps the score
  /// and tries again later.
  Future<ScoreUploadResult> uploadScore({
    required String matchId,
    required String playerId,
    required int score,
    required String weekId,
    String? challengeId,
  }) async {
    final player = _auth.currentPlayer;
    if (_currentUid() != playerId || player?.id != playerId) {
      return ScoreUploadResult.failed;
    }
    final nickname = player!.nickname;

    try {
      return await _firestore.runTransaction((tx) async {
        // Firestore needs every read before the first write.
        final uploaded = await tx.get(_uploadedMatch(playerId, matchId));
        final global = await tx.get(_global(playerId));
        final weekly = await tx.get(_weekly(weekId, playerId));
        final challenge = challengeId == null
            ? null
            : await tx.get(_challenge(challengeId));

        final plan = ScoreUploadRules.plan(
          playerId: playerId,
          score: score,
          stored: StoredScores(
            alreadyUploaded: uploaded.exists,
            totalScore: _int(global.data()?['totalScore']) ?? 0,
            weeklyBestScore: _int(weekly.data()?['bestScore']),
            challenge: _storedChallenge(challenge?.data()),
          ),
        );
        if (plan.alreadyCounted) return ScoreUploadResult.alreadyUploaded;

        tx.set(uploaded.reference, {
          'uid': playerId,
          'matchId': matchId,
          'score': score,
          'uploadedAt': FieldValue.serverTimestamp(),
        });
        tx.set(global.reference, {
          'nickname': nickname,
          'totalScore': plan.totalScore,
        }, SetOptions(merge: true));
        final best = plan.weeklyBestScore;
        if (best != null) {
          tx.set(weekly.reference, {
            'nickname': nickname,
            'bestScore': best,
          }, SetOptions(merge: true));
        }
        final receiverScore = plan.challengeReceiverScore;
        if (challenge != null && receiverScore != null) {
          tx.update(challenge.reference, {
            'receiverScore': receiverScore,
            'status': ChallengeStatus.completed.name,
          });
        }
        return ScoreUploadResult.uploaded;
      }, timeout: timeout);
    } on Object catch (error, stack) {
      // FirebaseException, TimeoutException or a bad stored value: the queue
      // keeps the score and retries it.
      developer.log(
        'Could not upload the score of $matchId',
        name: 'FirestoreScoreUploader',
        error: error,
        stackTrace: stack,
      );
      return ScoreUploadResult.failed;
    }
  }

  DocumentReference<Map<String, dynamic>> _uploadedMatch(
    String uid,
    String matchId,
  ) => _firestore.collection('uploaded_matches').doc('${uid}_$matchId');

  DocumentReference<Map<String, dynamic>> _global(String uid) =>
      _firestore.collection('leaderboard_global').doc(uid);

  DocumentReference<Map<String, dynamic>> _weekly(String weekId, String uid) =>
      _firestore
          .collection('leaderboard_weekly')
          .doc(weekId)
          .collection('scores')
          .doc(uid);

  DocumentReference<Map<String, dynamic>> _challenge(String id) =>
      _firestore.collection('challenges').doc(id);

  /// Firestore may hand back a whole number as an int or a double.
  static int? _int(Object? value) => value is num ? value.toInt() : null;

  /// A missing challenge, or one in an unknown state, is left alone; the
  /// score still counts for the leaderboards.
  static StoredChallenge? _storedChallenge(Map<String, dynamic>? data) {
    if (data == null) return null;
    final toUid = data['toUid'];
    final status = ChallengeStatus.values.asNameMap()[data['status']];
    if (toUid is! String || status == null) return null;
    return StoredChallenge(
      toUid: toUid,
      status: status,
      receiverScore: _int(data['receiverScore']),
    );
  }
}
