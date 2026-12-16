import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/challenge.dart';
import '../models/difficulty.dart';
import '../models/player.dart';
import '../models/question.dart';
import 'auth_repository.dart';

/// Friend challenges in Firestore: `challenges/{id}` holds `fromUid`,
/// `toUid`, `fromNickname`, `toNickname`, `category`, `difficulty`,
/// `questionCount`, the exact `questions`, `senderScore`, `receiverScore`
/// (null until the receiver plays), `status` and `createdAt`.
///
/// The friend is found by nickname in Jana's `nicknames/{lowercase}`
/// documents. It becomes the app's challenge repository once it can also
/// list challenges and load their questions.
class FirestoreChallengeRepository {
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
}
