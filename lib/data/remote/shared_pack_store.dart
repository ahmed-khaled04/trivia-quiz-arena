import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/question_pack.dart';

/// Shared question packs in Firestore: `shared_packs/{packId}`, readable by
/// every signed-in player. Only the author can write their pack.
class SharedPackStore {
  SharedPackStore(this._firestore);

  final FirebaseFirestore _firestore;

  static const _timeout = Duration(seconds: 15);

  CollectionReference<Map<String, dynamic>> get _packs =>
      _firestore.collection('shared_packs');

  /// Uploads [pack] with its questions, or replaces the copy shared before.
  ///
  /// Uses a transaction because it fails when there is no connection, while
  /// a plain write would wait for one and keep the player waiting.
  Future<void> share(QuestionPack pack, {required String authorUid}) =>
      _firestore.runTransaction((transaction) async {
        transaction.set(_packs.doc(pack.id), {
          'title': pack.title,
          'description': pack.description,
          'authorUid': authorUid,
          'authorName': pack.authorName,
          'questions': [
            for (final question in pack.questions) question.toJson(),
          ],
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }, timeout: _timeout);

  /// The newest shared packs, leaving out the ones [exceptAuthorUid] shared.
  ///
  /// Their own packs are filtered here, not in the query: Firestore cannot
  /// order by `updatedAt` with a "not equal" filter on another field.
  Future<List<QuestionPack>> getSharedPacks({
    required String exceptAuthorUid,
  }) async {
    final snapshot = await _packs
        .orderBy('updatedAt', descending: true)
        .limit(50)
        .get();
    return [
      for (final doc in snapshot.docs)
        if (doc.data()['authorUid'] != exceptAuthorUid) _packFrom(doc),
    ];
  }

  static QuestionPack _packFrom(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    return QuestionPack(
      id: doc.id,
      title: data['title'] as String,
      description: data['description'] as String? ?? '',
      authorName: data['authorName'] as String,
      isShared: true,
      // Null while a pack shared from this phone waits for the server time.
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      questions: [
        for (final question in data['questions'] as List)
          PackQuestion.fromJson(Map<String, dynamic>.from(question as Map)),
      ],
    );
  }
}
