import 'package:cloud_firestore/cloud_firestore.dart';

import '../local/pack_dao.dart';
import '../models/question_pack.dart';
import '../remote/shared_pack_store.dart';
import 'auth_repository.dart';
import 'pack_repository.dart';

/// [PackRepository] that keeps the player's packs in SQLite, so they work
/// offline. Each pack belongs to the signed-in player. Shared packs live in
/// Firestore.
class SqlitePackRepository implements PackRepository {
  SqlitePackRepository(this._packDao, this._authRepository, this._sharedStore);

  final PackDao _packDao;
  final AuthRepository _authRepository;
  final SharedPackStore _sharedStore;

  /// The signed-in player's id. Packs cannot be saved while signed out.
  String get _ownerId {
    final player = _authRepository.currentPlayer;
    if (player == null) throw Exception('Sign in to save your packs.');
    return player.id;
  }

  @override
  Future<List<QuestionPack>> getMyPacks() async {
    final player = _authRepository.currentPlayer;
    if (player == null) return const [];
    return _packDao.getPacks(player.id);
  }

  /// Packs other players shared, from Firestore. Returns an empty list when
  /// they cannot be loaded (for example offline with nothing cached), so the
  /// player's own packs still show.
  @override
  Future<List<QuestionPack>> getSharedPacks() async {
    final player = _authRepository.currentPlayer;
    if (player == null) return const [];
    try {
      return await _sharedStore.getSharedPacks(exceptAuthorUid: player.id);
    } on FirebaseException {
      return const [];
    }
  }

  @override
  Future<QuestionPack> savePack(QuestionPack pack) async {
    final saved = pack.copyWith(
      // A new pack has no id yet.
      id: pack.id.isEmpty
          ? 'pack_${DateTime.now().microsecondsSinceEpoch}'
          : pack.id,
      updatedAt: DateTime.now(),
    );
    await _packDao.savePack(saved, ownerId: _ownerId);
    return saved;
  }

  @override
  Future<void> deletePack(String id) => _packDao.deletePack(id);

  /// Uploads the pack first, so it is only marked shared once other players
  /// can see it.
  @override
  Future<QuestionPack> sharePack(String id) async {
    final ownerId = _ownerId;
    final pack = await _packDao.getPack(id);
    if (pack == null) throw Exception('Pack not found.');
    await _sharedStore.share(pack, authorUid: ownerId);
    final shared = pack.copyWith(isShared: true);
    await _packDao.savePack(shared, ownerId: ownerId);
    return shared;
  }
}
