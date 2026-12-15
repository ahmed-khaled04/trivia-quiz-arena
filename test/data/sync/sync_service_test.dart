import 'dart:async';
import 'dart:ui' show AppLifecycleState;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/local/app_database.dart';
import 'package:quiz_arena/data/local/database_lifecycle.dart';
import 'package:quiz_arena/data/sync/connectivity_service.dart';
import 'package:quiz_arena/data/sync/sync_service.dart';
import 'package:sqlite3/sqlite3.dart';

import '../local/in_memory_app_database.dart';

const _wifi = [ConnectivityResult.wifi];
const _offline = [ConnectivityResult.none];

class _Connectivity implements Connectivity {
  final changes = StreamController<List<ConnectivityResult>>.broadcast();
  List<ConnectivityResult> snapshot = _wifi;
  Future<List<ConnectivityResult>>? pendingCheck;

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async {
    final check = pendingCheck;
    if (check != null) return check;
    return snapshot;
  }

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged => changes.stream;
}

class _Session extends ChangeNotifier {
  String? playerId = 'alice';

  bool get isObserved => hasListeners;

  void switchTo(String? id) {
    playerId = id;
    notifyListeners();
  }
}

class _Uploader implements PendingScoreUploader {
  final received = <PendingScore>[];
  FutureOr<ScoreUploadResult> Function(PendingScore)? respond;

  @override
  Future<ScoreUploadResult> upload(PendingScore score) async {
    received.add(score);
    return respond?.call(score) ?? ScoreUploadResult.uploaded;
  }

  List<String> get matchIds => received.map((score) => score.matchId).toList();
}

Future<void> _flushEvents() => Future<void>.delayed(Duration.zero);

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase database;
  late Database sqlite;
  late _Session session;
  late _Connectivity network;
  late _Uploader uploader;

  Future<void> sendLifecycle(AppLifecycleState state) async {
    await binding.defaultBinaryMessenger.handlePlatformMessage(
      SystemChannels.lifecycle.name,
      const StringCodec().encodeMessage(state.toString()),
      null,
    );
  }

  setUp(() async {
    await sendLifecycle(AppLifecycleState.resumed);
    final fixture = setUpInMemoryDatabase();
    database = fixture.database;
    sqlite = fixture.sqlite;
    final lifecycle = DatabaseLifecycle(database);
    addTearDown(lifecycle.dispose);
    await database.withDatabase((_) {});
    session = _Session();
    network = _Connectivity();
    uploader = _Uploader();
    addTearDown(session.dispose);
    addTearDown(network.changes.close);
  });

  void enqueue(
    String match, {
    String player = 'alice',
    int createdAt = 1,
    String? challenge,
  }) {
    sqlite.execute(
      'INSERT OR IGNORE INTO players (id, nickname, updated_at) VALUES (?, ?, 0)',
      [player, player],
    );
    sqlite.execute(
      '''
      INSERT INTO matches (id, player_id, mode, category, difficulty, played_at, total_score)
      VALUES (?, ?, 'solo', 'Science', 'easy', ?, 20)
      ''',
      [match, player, createdAt],
    );
    sqlite.execute(
      '''
      INSERT INTO pending_scores (id, match_id, player_id, score, week_id, challenge_id, created_at)
      VALUES (?, ?, ?, 20, '2026-W51', ?, ?)
      ''',
      ['queue-$match', match, player, challenge, createdAt],
    );
  }

  Map<String, int> queue() => {
    for (final row in sqlite.select(
      'SELECT match_id, attempts FROM pending_scores',
    ))
      row['match_id'] as String: row['attempts'] as int,
  };

  SyncService start({bool withUploader = true, bool autoDispose = true}) {
    final connectivity = ConnectivityService(connectivity: network);
    addTearDown(connectivity.dispose);
    final service = SyncService(
      database: database,
      connectivity: connectivity,
      authChanges: session,
      authenticatedPlayerId: () => session.playerId,
      uploader: withUploader ? uploader : null,
    );
    if (autoDispose) addTearDown(service.dispose);
    return service;
  }

  test('an empty queue sends no upload', () async {
    final service = start();
    await service.requestSync();

    expect(uploader.received, isEmpty);
    expect(queue(), isEmpty);
  });

  test('startup uploads oldest first and deletes confirmed rows', () async {
    enqueue('new', createdAt: 3);
    enqueue('same-time-b', createdAt: 2);
    enqueue('old', challenge: 'challenge-1');
    enqueue('same-time-a', createdAt: 2);
    start();
    await _flushEvents();

    expect(uploader.matchIds, ['old', 'same-time-a', 'same-time-b', 'new']);
    final first = uploader.received.first;
    expect(first.id, 'queue-old');
    expect(first.playerId, 'alice');
    expect(first.score, 20);
    expect(first.weekId, '2026-W51');
    expect(first.challengeId, 'challenge-1');
    expect(queue(), isEmpty);
  });

  test(
    'returned and thrown failures increment attempts and preserve rows',
    () async {
      enqueue('unavailable');
      enqueue('timeout', createdAt: 2);
      enqueue('uploaded', createdAt: 3);
      uploader.respond = (score) => switch (score.matchId) {
        'unavailable' => ScoreUploadResult.failed,
        'timeout' => throw TimeoutException('simulated timeout'),
        _ => ScoreUploadResult.uploaded,
      };
      final service = start();
      await service.requestSync();

      expect(uploader.matchIds, ['unavailable', 'timeout', 'uploaded']);
      expect(queue(), {'unavailable': 1, 'timeout': 1});
    },
  );

  test('a reconnect retries a past failure automatically', () async {
    enqueue('retry');
    uploader.respond = (_) => ScoreUploadResult.failed;
    final service = start();
    await service.requestSync();
    expect(queue(), {'retry': 1});

    network.changes.add(_offline);
    await _flushEvents();
    uploader.respond = (_) => ScoreUploadResult.uploaded;
    network.changes.add(_wifi);
    await _flushEvents();

    expect(uploader.matchIds, ['retry', 'retry']);
    expect(queue(), isEmpty);
  });

  test(
    'concurrent requests coalesce and pick up a match saved during upload',
    () async {
      enqueue('first');
      final started = Completer<void>();
      final result = Completer<ScoreUploadResult>();
      uploader.respond = (score) {
        if (score.matchId != 'first') return ScoreUploadResult.uploaded;
        started.complete();
        return result.future;
      };
      final service = start();
      final running = service.requestSync();
      await started.future;

      expect(await database.withDatabase((_) => 42), 42);
      enqueue('new', createdAt: 2);
      expect(service.requestSync(), same(running));
      expect(service.requestSync(), same(running));
      expect(uploader.matchIds, ['first']);
      result.complete(ScoreUploadResult.failed);
      await running;

      expect(uploader.matchIds, ['first', 'new']);
      expect(queue(), {'first': 1});
    },
  );

  test(
    'retries a failure that finishes after connectivity has returned',
    () async {
      enqueue('reconnect-race');
      final started = Completer<void>();
      final firstResult = Completer<ScoreUploadResult>();
      uploader.respond = (_) {
        if (uploader.received.length > 1) return ScoreUploadResult.failed;
        started.complete();
        return firstResult.future;
      };
      final service = start();
      final running = service.requestSync();
      await started.future;

      network.changes.add(_offline);
      await _flushEvents();
      network.changes.add(_wifi);
      await _flushEvents();
      expect(uploader.matchIds, ['reconnect-race']);

      firstResult.complete(ScoreUploadResult.failed);
      await running;

      expect(uploader.matchIds, ['reconnect-race', 'reconnect-race']);
      expect(queue(), {'reconnect-race': 2});
    },
  );

  test('v1 migration keeps mismatched rows and excludes them from upload', () async {
    // v2 only adds triggers, so removing them recreates the v1 schema.
    for (final row in sqlite.select(
      "SELECT name FROM sqlite_master WHERE type = 'trigger'",
    )) {
      sqlite.execute('DROP TRIGGER ${row['name']}');
    }
    sqlite.execute('PRAGMA user_version = 1');
    enqueue('valid');
    enqueue('wrong-owner', player: 'bob', createdAt: 2);
    sqlite.execute(
      "UPDATE pending_scores SET player_id = 'alice', attempts = 4 WHERE match_id = 'wrong-owner'",
    );
    await database.close();
    await database.withDatabase((_) {});
    expect(sqlite.select('PRAGMA user_version').single['user_version'], 2);
    expect(queue(), {'valid': 0, 'wrong-owner': 4});
    expect(
      () => sqlite.execute(
        "UPDATE pending_scores SET player_id = 'bob' WHERE match_id = 'valid'",
      ),
      throwsA(isA<SqliteException>()),
    );

    final service = start();
    await service.requestSync();
    session.switchTo('bob');
    await service.requestSync();

    expect(uploader.matchIds, ['valid']);
    final preserved = sqlite
        .select('SELECT player_id, match_id, attempts FROM pending_scores')
        .single;
    expect(preserved['player_id'], 'alice');
    expect(preserved['match_id'], 'wrong-owner');
    expect(preserved['attempts'], 4);
  });

  test('offline startup leaves the queue untouched', () async {
    enqueue('waiting');
    network.snapshot = _offline;
    final service = start();
    await service.requestSync();

    expect(uploader.received, isEmpty);
    expect(queue(), {'waiting': 0});
  });

  test(
    'losing connectivity during a failure stops before the next upload',
    () async {
      enqueue('first');
      enqueue('second', createdAt: 2);
      final started = Completer<void>();
      final result = Completer<ScoreUploadResult>();
      uploader.respond = (_) {
        started.complete();
        return result.future;
      };
      final service = start();
      final running = service.requestSync();
      await started.future;

      network.changes.add(_offline);
      await _flushEvents();
      result.complete(ScoreUploadResult.failed);
      await running;

      expect(uploader.matchIds, ['first']);
      expect(queue(), {'first': 1, 'second': 0});
    },
  );

  test(
    'pause leaves in-flight completion queued and resume replays it',
    () async {
      enqueue('first');
      enqueue('second', createdAt: 2);
      final started = Completer<void>();
      final result = Completer<ScoreUploadResult>();
      uploader.respond = (_) {
        started.complete();
        return result.future;
      };
      final service = start();
      final running = service.requestSync();
      await started.future;

      await sendLifecycle(AppLifecycleState.paused);
      result.complete(ScoreUploadResult.uploaded);
      await running;
      await service.requestSync();
      expect(uploader.matchIds, ['first']);
      expect(queue(), {'first': 0, 'second': 0});

      uploader.respond = (score) => score.matchId == 'first'
          ? ScoreUploadResult.alreadyUploaded
          : ScoreUploadResult.uploaded;
      await sendLifecycle(AppLifecycleState.resumed);
      await _flushEvents();

      expect(uploader.matchIds, ['first', 'first', 'second']);
      expect(queue(), isEmpty);
    },
  );

  test(
    'resume waits for a fresh check before using last known availability',
    () async {
      final service = start();
      await service.requestSync();
      await sendLifecycle(AppLifecycleState.paused);
      enqueue('waiting');
      final check = Completer<List<ConnectivityResult>>();
      network.pendingCheck = check.future;

      await sendLifecycle(AppLifecycleState.resumed);
      final running = service.requestSync();
      await _flushEvents();
      expect(uploader.received, isEmpty);

      check.complete(_offline);
      await running;
      expect(queue(), {'waiting': 0});
      expect(uploader.received, isEmpty);
    },
  );

  test('sign-in processes only rows for that player', () async {
    session.playerId = null;
    enqueue('alice-match');
    enqueue('bob-match', player: 'bob');
    final service = start();
    await service.requestSync();
    expect(uploader.received, isEmpty);

    session.switchTo('bob');
    await _flushEvents();

    expect(uploader.matchIds, ['bob-match']);
    expect(queue(), {'alice-match': 0});
  });

  test(
    'switching accounts invalidates the old pass without overlapping uploads',
    () async {
      enqueue('alice-first');
      enqueue('alice-second', createdAt: 2);
      enqueue('bob-match', player: 'bob');
      final started = Completer<void>();
      final result = Completer<ScoreUploadResult>();
      uploader.respond = (score) {
        if (score.playerId == 'bob') return ScoreUploadResult.uploaded;
        started.complete();
        return result.future;
      };
      final service = start();
      final running = service.requestSync();
      await started.future;

      session.switchTo(null);
      session.switchTo('bob');
      await _flushEvents();
      expect(uploader.matchIds, ['alice-first']);
      result.complete(ScoreUploadResult.uploaded);
      await running;

      expect(uploader.matchIds, ['alice-first', 'bob-match']);
      expect(queue(), {'alice-first': 0, 'alice-second': 0});
    },
  );

  test(
    'remote success followed by local delete failure replays the same match',
    () async {
      enqueue('idempotent');
      sqlite.execute('''
      CREATE TRIGGER fail_delete BEFORE DELETE ON pending_scores
      BEGIN SELECT RAISE(ABORT, 'simulated delete failure'); END
      ''');
      final remoteMatches = <String>{};
      uploader.respond = (score) => remoteMatches.add(score.matchId)
          ? ScoreUploadResult.uploaded
          : ScoreUploadResult.alreadyUploaded;
      final service = start();
      await service.requestSync();

      expect(queue(), {'idempotent': 0});
      expect(uploader.matchIds, ['idempotent']);
      sqlite.execute('DROP TRIGGER fail_delete');
      await service.requestSync();

      expect(uploader.matchIds, ['idempotent', 'idempotent']);
      expect(remoteMatches, {'idempotent'});
      expect(queue(), isEmpty);
    },
  );

  test(
    'without an uploader, sync leaves queue and attempts unchanged',
    () async {
      enqueue('waiting');
      final service = start(withUploader: false);
      await service.requestSync();
      await sendLifecycle(AppLifecycleState.paused);
      await sendLifecycle(AppLifecycleState.resumed);
      await _flushEvents();

      expect(queue(), {'waiting': 0});
      expect(session.isObserved, isFalse);
    },
  );

  test(
    'disposal removes listeners and ignores in-flight completions',
    () async {
      enqueue('in-flight');
      final started = Completer<void>();
      final result = Completer<ScoreUploadResult>();
      uploader.respond = (_) {
        started.complete();
        return result.future;
      };
      final service = start(autoDispose: false);
      final running = service.requestSync();
      await started.future;
      expect(session.isObserved, isTrue);

      service.dispose();
      expect(session.isObserved, isFalse);
      result.complete(ScoreUploadResult.uploaded);
      await running;
      session.switchTo('bob');
      network.changes
        ..add(_offline)
        ..add(_wifi);
      await sendLifecycle(AppLifecycleState.paused);
      await sendLifecycle(AppLifecycleState.resumed);
      await service.requestSync();
      await _flushEvents();

      expect(uploader.matchIds, ['in-flight']);
      expect(queue(), {'in-flight': 0});
    },
  );
}
