import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/player.dart';

/// Reads and writes player profiles in Firestore (`players/{uid}`).
///
/// Uses transactions because they fail when there is no connection, while
/// plain writes would wait for one and keep the player on a spinner.
class PlayerProfileStore {
  PlayerProfileStore(this._firestore);

  final FirebaseFirestore _firestore;

  static const _timeout = Duration(seconds: 15);

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      _firestore.collection('players').doc(uid);

  /// Returns the saved profile of [player], or saves [player] as their first
  /// profile when there is none.
  Future<Player> loadOrCreate(Player player) => _firestore.runTransaction((
    transaction,
  ) async {
    final doc = _doc(player.id);
    final data = (await transaction.get(doc)).data();
    if (data == null) {
      transaction.set(doc, _toDocument(player));
      return player;
    }
    return Player.fromJson({...data, 'id': player.id, 'email': player.email});
  }, timeout: _timeout);

  /// Saves the profile details of [player]. Stats are left alone, so an old
  /// copy in the app never overwrites newer scores.
  Future<void> updateDetails(Player player) =>
      _firestore.runTransaction((transaction) async {
        transaction.update(_doc(player.id), {
          'nickname': player.nickname,
          'avatarId': player.avatarId,
          'isGuest': player.isGuest,
        });
      }, timeout: _timeout);

  /// The email is left out because every signed-in player can read profiles.
  static Map<String, dynamic> _toDocument(Player player) => player.toJson()
    ..remove('id')
    ..remove('email');
}
