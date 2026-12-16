import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/player.dart';

/// Reads and writes player profiles in Firestore (`players/{uid}`) and keeps
/// nicknames unique: each one is claimed by a `nicknames/{lowercase}` document
/// holding its owner's uid. Guests are all called "Guest" and claim nothing.
///
/// Uses transactions because they fail when there is no connection, while
/// plain writes would wait for one and keep the player on a spinner.
class PlayerProfileStore {
  PlayerProfileStore(this._firestore);

  final FirebaseFirestore _firestore;

  static const _timeout = Duration(seconds: 15);

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      _firestore.collection('players').doc(uid);

  DocumentReference<Map<String, dynamic>> _claim(String nickname) =>
      _firestore.collection('nicknames').doc(_key(nickname));

  static String _key(String nickname) => nickname.trim().toLowerCase();

  /// Saves the first profile of a newly registered [player]. Throws
  /// [Exception] when their nickname is taken.
  Future<void> create(Player player) => _runUnlessTaken((transaction) async {
    final claim = _claim(player.nickname);
    final owner = await _ownerOf(transaction, claim);
    if (owner != null && owner != player.id) return false;
    if (owner == null) transaction.set(claim, {'uid': player.id});
    transaction.set(_doc(player.id), _toDocument(player));
    return true;
  });

  /// Returns the saved profile of [player], or saves [player] as their first
  /// profile when there is none.
  ///
  /// Also claims the nickname of accounts that do not have theirs yet. If
  /// someone else owns it the player can still sign in: a saved profile keeps
  /// it, and a new one gets a free nickname made from the uid.
  Future<Player> loadOrCreate(Player player) => _firestore.runTransaction((
    transaction,
  ) async {
    // Firestore needs every read to come before the first write.
    final doc = _doc(player.id);
    final data = (await transaction.get(doc)).data();
    var profile = data == null
        ? player
        : Player.fromJson({...data, 'id': player.id, 'email': player.email});
    if (!profile.isGuest) {
      var claim = _claim(profile.nickname);
      var owner = await _ownerOf(transaction, claim);
      if (data == null && owner != null && owner != player.id) {
        profile = profile.copyWith(nickname: _freeNickname(player.id));
        claim = _claim(profile.nickname);
        owner = await _ownerOf(transaction, claim);
      }
      if (owner == null) transaction.set(claim, {'uid': profile.id});
    }
    if (data == null) transaction.set(doc, _toDocument(profile));
    return profile;
  }, timeout: _timeout);

  /// Saves the profile details of [player]. Stats are left alone, so an old
  /// copy in the app never overwrites newer scores.
  ///
  /// A new nickname is claimed and the old one released. Throws [Exception]
  /// when the new one is taken.
  Future<void> updateDetails(Player player) =>
      _runUnlessTaken((transaction) async {
        final doc = _doc(player.id);
        final saved = (await transaction.get(doc)).data();
        final oldNickname = saved?['nickname'] as String? ?? '';
        if (_key(oldNickname) != _key(player.nickname)) {
          final newClaim = _claim(player.nickname);
          final newOwner = await _ownerOf(transaction, newClaim);
          if (newOwner != null && newOwner != player.id) return false;
          if (oldNickname.isNotEmpty) {
            final oldClaim = _claim(oldNickname);
            if (await _ownerOf(transaction, oldClaim) == player.id) {
              transaction.delete(oldClaim);
            }
          }
          if (newOwner == null) transaction.set(newClaim, {'uid': player.id});
        }
        transaction.update(doc, {
          'nickname': player.nickname,
          'avatarId': player.avatarId,
          'isGuest': player.isGuest,
        });
        return true;
      });

  /// Claims [nickname] for [uid] without changing their profile. Throws
  /// [Exception] when it is taken.
  Future<void> reserveNickname(String uid, String nickname) =>
      _runUnlessTaken((transaction) async {
        final claim = _claim(nickname);
        final owner = await _ownerOf(transaction, claim);
        if (owner != null && owner != uid) return false;
        if (owner == null) transaction.set(claim, {'uid': uid});
        return true;
      });

  /// Gives up [nickname] if [uid] owns it.
  Future<void> releaseNickname(String uid, String nickname) =>
      _firestore.runTransaction((transaction) async {
        final claim = _claim(nickname);
        if (await _ownerOf(transaction, claim) == uid) {
          transaction.delete(claim);
        }
      }, timeout: _timeout);

  static String _freeNickname(String uid) =>
      'Player_${uid.substring(0, uid.length < 6 ? uid.length : 6)}';

  static Future<String?> _ownerOf(
    Transaction transaction,
    DocumentReference<Map<String, dynamic>> claim,
  ) async => (await transaction.get(claim)).data()?['uid'] as String?;

  /// Runs [handler], which returns false when the nickname is taken, and then
  /// throws an [Exception] saying so.
  ///
  /// Throwing inside the transaction is not reliable: on Android the plugin
  /// can replace the error with an unknown one of its own.
  Future<void> _runUnlessTaken(TransactionHandler<bool> handler) async {
    final isFree = await _firestore.runTransaction(handler, timeout: _timeout);
    if (!isFree) throw Exception('This nickname is taken.');
  }

  /// The email is left out because every signed-in player can read profiles.
  static Map<String, dynamic> _toDocument(Player player) => player.toJson()
    ..remove('id')
    ..remove('email');
}
