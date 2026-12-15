import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/widgets.dart';

import '../local/app_database.dart';
import 'connectivity_service.dart';

enum ScoreUploadResult { uploaded, alreadyUploaded, failed }

/// The queue acknowledges only a confirmed upload or a confirmed prior upload.
abstract interface class PendingScoreUploader {
  /// Uploads using [PendingScore.matchId] as the idempotency key. Repeating
  /// the same match must never count it twice, including after a timeout or
  /// failure to delete the local row. Validate that the remote session belongs
  /// to [PendingScore.playerId] and use a bounded network request.
  Future<ScoreUploadResult> upload(PendingScore score);
}

class PendingScore {
  PendingScore._fromRow(Map<String, Object?> row)
    : id = row['id'] as String,
      matchId = row['match_id'] as String,
      playerId = row['player_id'] as String,
      score = row['score'] as int,
      weekId = row['week_id'] as String,
      challengeId = row['challenge_id'] as String?;

  final String id;
  final String matchId;
  final String playerId;
  final int score;
  final String weekId;
  final String? challengeId;
}

class SyncService with WidgetsBindingObserver {
  SyncService({
    required this._database,
    required this._connectivity,
    required this._authChanges,
    required this._authenticatedPlayerId,
    this._uploader,
  }) {
    if (_uploader == null) return;
    _playerId = _authenticatedPlayerId();
    _paused =
        _binding.lifecycleState == AppLifecycleState.paused ||
        _binding.lifecycleState == AppLifecycleState.detached;
    _binding.addObserver(this);
    _authChanges.addListener(_onAuthChanged);
    _connectivity.addListener(_onConnectivityChanged);
    unawaited(requestSync());
  }

  final AppDatabase _database;
  final ConnectivityService _connectivity;
  final Listenable _authChanges;
  final String? Function() _authenticatedPlayerId;
  final PendingScoreUploader? _uploader;
  final WidgetsBinding _binding = WidgetsBinding.instance;

  String? _playerId;
  bool _paused = false;
  bool _disposed = false;
  int _sessionRevision = 0;
  int _connectionRevision = 0;
  bool _requested = false;
  Future<void>? _running;

  /// Requests a pass after the caller has committed any new queue entries.
  /// Concurrent requests share the same drain and can pick up newly added rows.
  Future<void> requestSync() {
    final uploader = _uploader;
    if (uploader == null || _disposed || _paused || _playerId == null) {
      return Future<void>.value();
    }
    _requested = true;
    return _running ??= Future<void>.microtask(() => _drain(uploader));
  }

  void _onAuthChanged() {
    final playerId = _authenticatedPlayerId();
    if (playerId == _playerId) return;
    _playerId = playerId;
    _sessionRevision++;
    unawaited(requestSync());
  }

  void _onConnectivityChanged() {
    if (_connectivity.isOffline) _connectionRevision++;
    if (_connectivity.isOnline) unawaited(requestSync());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        _paused = true;
        _sessionRevision++;
      case AppLifecycleState.resumed:
        _paused = false;
        unawaited(requestSync());
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        break;
    }
  }

  Future<void> _drain(PendingScoreUploader uploader) async {
    final attempted = <String>{};
    var revision = (_sessionRevision, _connectionRevision);
    try {
      while (_requested && !_disposed) {
        _requested = false;
        final check = _connectivity.latestCheck;
        await check;
        if (check != _connectivity.latestCheck) continue;

        final playerId = _playerId;
        if (playerId == null || !_canUpload(playerId, _sessionRevision)) {
          continue;
        }
        final currentRevision = (_sessionRevision, _connectionRevision);
        if (revision != currentRevision) {
          attempted.clear();
          revision = currentRevision;
        }
        try {
          await _syncPass(uploader, playerId, revision.$1, attempted);
        } catch (error, stack) {
          developer.log(
            'Could not process the pending score queue',
            name: 'SyncService',
            error: error,
            stackTrace: stack,
          );
        }
      }
    } finally {
      _running = null;
    }
  }

  Future<void> _syncPass(
    PendingScoreUploader uploader,
    String playerId,
    int revision,
    Set<String> attempted,
  ) async {
    final connectionRevision = _connectionRevision;
    final rows = await _database.withDatabase<List<Map<String, Object?>>>(
      (db) => _canUpload(playerId, revision)
          ? db.rawQuery(
              '''
              SELECT queue.* FROM pending_scores AS queue
              JOIN matches AS match
                ON match.id = queue.match_id AND match.player_id = queue.player_id
              WHERE queue.player_id = ?
              ORDER BY queue.created_at ASC, queue.id ASC
              ''',
              [playerId],
            )
          : const <Map<String, Object?>>[],
    );
    for (final row in rows) {
      if (connectionRevision != _connectionRevision ||
          !_canUpload(playerId, revision)) {
        return;
      }
      final score = PendingScore._fromRow(row);
      if (!attempted.add(score.id)) continue;

      ScoreUploadResult result;
      try {
        result = await uploader.upload(score);
      } catch (_) {
        result = ScoreUploadResult.failed;
      }

      // A pause or account change invalidates the pass. A later pass can
      // safely replay any upload whose local outcome could not be recorded.
      if (!_isCurrentSession(playerId, revision)) return;
      await _database.withDatabase((db) async {
        if (!_isCurrentSession(playerId, revision)) return;
        const where = 'id = ? AND match_id = ? AND player_id = ?';
        final args = [score.id, score.matchId, score.playerId];
        switch (result) {
          case ScoreUploadResult.uploaded:
          case ScoreUploadResult.alreadyUploaded:
            await db.delete('pending_scores', where: where, whereArgs: args);
          case ScoreUploadResult.failed:
            await db.rawUpdate(
              'UPDATE pending_scores SET attempts = attempts + 1 WHERE $where',
              args,
            );
        }
      });
    }
  }

  bool _canUpload(String playerId, int revision) =>
      _connectivity.isOnline && _isCurrentSession(playerId, revision);

  bool _isCurrentSession(String playerId, int revision) =>
      !_disposed &&
      !_paused &&
      _sessionRevision == revision &&
      _authenticatedPlayerId() == playerId;

  void dispose() {
    _disposed = true;
    if (_uploader == null) return;
    _binding.removeObserver(this);
    _authChanges.removeListener(_onAuthChanged);
    _connectivity.removeListener(_onConnectivityChanged);
  }
}
