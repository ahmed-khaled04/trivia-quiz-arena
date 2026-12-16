import 'dart:async';

import '../local/match_dao.dart';
import '../models/category_accuracy.dart';
import '../models/match_result.dart';
import '../sync/sync_service.dart';
import 'auth_repository.dart';
import 'player_stats_repository.dart';

/// [PlayerStatsRepository] that keeps the signed-in player's matches in
/// SQLite and asks [SyncService] to upload queued scores after each save.
class SqlitePlayerStatsRepository implements PlayerStatsRepository {
  SqlitePlayerStatsRepository(
    this._matchDao,
    this._authRepository,
    this._syncService,
  );

  final MatchDao _matchDao;
  final AuthRepository _authRepository;
  final SyncService _syncService;

  @override
  Future<List<MatchResult>> getMatchHistory() async {
    final player = _authRepository.currentPlayer;
    if (player == null) return const [];
    return _matchDao.getMatchHistory(player.id);
  }

  @override
  Future<MatchResult?> getMatch(String id) => _matchDao.getMatch(id);

  @override
  Future<List<CategoryAccuracy>> getCategoryAccuracy() async {
    final player = _authRepository.currentPlayer;
    if (player == null) return const [];
    return _matchDao.getCategoryAccuracy(player.id);
  }

  @override
  Future<void> saveMatch(MatchResult result) async {
    final player = _authRepository.currentPlayer;
    if (player == null) throw Exception('Sign in to save your matches.');
    await _matchDao.saveMatch(
      result,
      player: player,
      challengeId: result.challengeId,
    );
    // The score is queued now. Upload it in the background if the player
    // is online; the game does not wait for the upload.
    unawaited(_syncService.requestSync());
  }
}
