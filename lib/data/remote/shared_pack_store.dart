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
}
