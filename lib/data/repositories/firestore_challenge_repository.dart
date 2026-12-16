import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/challenge.dart';
import '../models/difficulty.dart';
import '../models/player.dart';
import '../models/question.dart';
import 'auth_repository.dart';
import 'challenge_repository.dart';

/// [ChallengeRepository] backed by Firestore: `challenges/{id}` holds
/// `fromUid`, `toUid`, `fromNickname`, `toNickname`, `category`,
/// `difficulty`, `questionCount`, the exact `questions`, `senderScore`,
/// `receiverScore` (null until the receiver plays), `status` and
/// `createdAt`.
///
/// The friend is found by nickname in Jana's `nicknames/{lowercase}`
/// documents. The receiver's result is written by the score uploader.
class FirestoreChallengeRepository implements ChallengeRepository {
  FirestoreChallengeRepository(this._firestore, {required this._auth});

  final FirebaseFirestore _firestore;

  /// Gives the signed-in player: the sender, or whose lists are loaded.
  final AuthRepository _auth;

  /// Bounds a slow request, the same limit as the other Firestore calls.
  static const timeout = Duration(seconds: 15);

  /// The nickname rule of `nicknames/{id}` (lowercase).
  static final _nicknameKey = RegExp(r'^[a-z0-9_]{3,15}$');

  CollectionReference<Map<String, dynamic>> get _challenges =>
      _firestore.collection('challenges');

  @override
  Future<List<Challenge>> getSentChallenges() =>
      _list('fromUid', ChallengeDirection.sent);

  @override
  Future<List<Challenge>> getReceivedChallenges() =>
      _list('toUid', ChallengeDirection.received);

  /// The player's challenges where [field] is their uid. Without a
  /// connection the copies Firestore keeps on the device are used, so
  /// Profile still works offline; when there are none, the list is empty.
  Future<List<Challenge>> _list(
    String field,
    ChallengeDirection direction,
  ) async {
    final uid = _auth.currentPlayer?.id;
    if (uid == null) return const [];
    Query<Map<String, dynamic>> query() =>
        _challenges.where(field, isEqualTo: uid);

    QuerySnapshot<Map<String, dynamic>> snapshot;
    try {
      snapshot = await query().get().timeout(timeout);
    } on Object {
      try {
        snapshot = await query().get(const GetOptions(source: Source.cache));
      } on Object {
        return const [];
      }
    }
    return List.unmodifiable(
      snapshot.docs.map((doc) => _challenge(doc, direction)).nonNulls,
    );
  }

  @override
  Future<List<Question>> getChallengeQuestions(String challengeId) async {
    if (challengeId.isEmpty || challengeId.contains('/')) return const [];
    final data = (await _challenges.doc(challengeId).get().timeout(timeout))
        .data();
    final questions = data?['questions'];
    if (questions is! List) return const [];
    return List.unmodifiable([
      for (final question in questions)
        Question.fromJson(Map<String, dynamic>.from(question as Map)),
    ]);
  }

  @override
  Future<Challenge> sendChallenge({
    required String toNickname,
    required String category,
    required Difficulty difficulty,
    required List<Question> questions,
    required int senderScore,
  }) async {
    if (questions.isEmpty) {
      throw ArgumentError.value(questions, 'questions', 'must not be empty');
    }
    final sender = _auth.currentPlayer;
    if (sender == null || sender.isGuest) {
      throw Exception('Create an account to challenge friends.');
    }
    final key = toNickname.trim().toLowerCase();
    if (key == sender.nickname.toLowerCase()) {
      throw Exception("You can't challenge yourself.");
    }
    if (!_nicknameKey.hasMatch(key)) throw _noPlayer(toNickname);

    final doc = _challenges.doc();
    final friend = await _firestore.runTransaction((tx) async {
      final claim = await tx.get(_firestore.collection('nicknames').doc(key));
      final toUid = claim.data()?['uid'];
      if (toUid is! String || toUid.isEmpty) throw _noPlayer(toNickname);
      if (toUid == sender.id) {
        throw Exception("You can't challenge yourself.");
      }
      final profile = await tx.get(_firestore.collection('players').doc(toUid));
      final nickname = profile.data()?['nickname'];
      final friend = (
        uid: toUid,
        nickname: nickname is String ? nickname : toNickname.trim(),
      );

      tx.set(
        doc,
        _newDocument(sender, friend, category, difficulty, [
          ...questions,
        ], senderScore),
      );
      return friend;
    }, timeout: timeout);

    return Challenge(
      id: doc.id,
      fromNickname: sender.nickname,
      toNickname: friend.nickname,
      category: category,
      difficulty: difficulty,
      questionCount: questions.length,
      createdAt: DateTime.now(),
      status: ChallengeStatus.pending,
      senderScore: senderScore,
    );
  }

  static Map<String, dynamic> _newDocument(
    Player sender,
    ({String uid, String nickname}) friend,
    String category,
    Difficulty difficulty,
    List<Question> questions,
    int senderScore,
  ) => {
    'fromUid': sender.id,
    'toUid': friend.uid,
    'fromNickname': sender.nickname,
    'toNickname': friend.nickname,
    'category': category,
    'difficulty': difficulty.name,
    'questionCount': questions.length,
    'questions': [for (final question in questions) question.toJson()],
    'senderScore': senderScore,
    'receiverScore': null,
    'status': ChallengeStatus.pending.name,
    'createdAt': FieldValue.serverTimestamp(),
  };

  static Exception _noPlayer(String nickname) =>
      Exception('No player is called "${nickname.trim()}".');

  /// A broken document is left out instead of failing the whole list.
  static Challenge? _challenge(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
    ChallengeDirection direction,
  ) {
    final data = doc.data();
    final from = data['fromNickname'];
    final to = data['toNickname'];
    final category = data['category'];
    final status = ChallengeStatus.values.asNameMap()[data['status']];
    final senderScore = data['senderScore'];
    final questionCount = data['questionCount'];
    if (from is! String ||
        to is! String ||
        category is! String ||
        status == null ||
        senderScore is! num ||
        questionCount is! num) {
      return null;
    }
    final difficulty = data['difficulty'];
    final createdAt = data['createdAt'];
    final receiverScore = data['receiverScore'];
    return Challenge(
      id: doc.id,
      fromNickname: from,
      toNickname: to,
      category: category,
      difficulty: Difficulty.fromName(difficulty is String ? difficulty : null),
      questionCount: questionCount.toInt(),
      // Null only for a challenge sent from this device that the server has
      // not stamped yet.
      createdAt: createdAt is Timestamp ? createdAt.toDate() : DateTime.now(),
      status: status,
      senderScore: senderScore.toInt(),
      receiverScore: receiverScore is num ? receiverScore.toInt() : null,
      direction: direction,
    );
  }
}
