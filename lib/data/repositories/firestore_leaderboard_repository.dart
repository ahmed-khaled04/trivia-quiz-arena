import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/utils/week_id.dart';
import '../models/leaderboard_entry.dart';
import 'auth_repository.dart';
import 'leaderboard_ranking.dart';
import 'leaderboard_repository.dart';

/// [LeaderboardRepository] that reads the scores the score uploader writes:
/// `leaderboard_global/{uid}` (`totalScore`) and
/// `leaderboard_weekly/{weekId}/scores/{uid}` (`bestScore`).
///
/// Scores are read from the server, not Firestore's offline cache, so a
/// missing connection shows an error instead of an empty or old ranking.
class FirestoreLeaderboardRepository implements LeaderboardRepository {
  FirestoreLeaderboardRepository(
    this._firestore, {
    required this._auth,
    this._now = DateTime.now,
  });

  final FirebaseFirestore _firestore;

  /// Gives the signed-in player, whose row is marked.
  final AuthRepository _auth;

  /// The weekly board is the one of the current local week, the same week
  /// a queued score is tagged with.
  final DateTime Function() _now;

  /// Bounds a slow request, the same limit as the other Firestore calls.
  static const timeout = Duration(seconds: 15);

  @override
  Future<List<LeaderboardEntry>> getGlobalLeaderboard() async =>
      _top(_firestore.collection('leaderboard_global'), 'totalScore');

  @override
  Future<List<LeaderboardEntry>> getWeeklyLeaderboard() async => _top(
    _firestore
        .collection('leaderboard_weekly')
        .doc(WeekId.of(_now()))
        .collection('scores'),
    'bestScore',
  );

  /// The best [LeaderboardRanking.topCount] players of [scores] by [field],
  /// ranked. Throws when Firestore cannot be reached.
  Future<List<LeaderboardEntry>> _top(
    CollectionReference<Map<String, dynamic>> scores,
    String field,
  ) async {
    final snapshot = await scores
        .orderBy(field, descending: true)
        .limit(LeaderboardRanking.topCount)
        .get(const GetOptions(source: Source.server))
        .timeout(timeout);
    return LeaderboardRanking.rank(
      snapshot.docs.map((doc) => _score(doc, field)).nonNulls,
      currentPlayerId: _auth.currentPlayer?.id,
    );
  }

  /// A broken document is left out instead of failing the whole board.
  static LeaderboardScore? _score(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
    String field,
  ) {
    final data = doc.data();
    final nickname = data['nickname'];
    final score = data[field];
    if (nickname is! String || score is! num) return null;
    return LeaderboardScore(
      playerId: doc.id,
      nickname: nickname,
      score: score.toInt(),
    );
  }
}
