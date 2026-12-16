import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/local/match_dao.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/data/models/game_mode.dart';
import 'package:quiz_arena/data/models/match_result.dart';
import 'package:quiz_arena/data/models/player.dart';
import 'package:quiz_arena/data/repositories/auth_repository.dart';
import 'package:quiz_arena/data/repositories/sqlite_player_stats_repository.dart';
import 'package:quiz_arena/data/sync/sync_service.dart';

class _FakeAuth implements AuthRepository {
  @override
  Player? currentPlayer = const Player(id: 'alice', nickname: 'Alice');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Records each saved match with the player and challenge id it got.
class _RecordingMatchDao implements MatchDao {
  final saved = <({MatchResult match, Player player, String? challengeId})>[];

  @override
  Future<void> saveMatch(
    MatchResult match, {
    required Player player,
    String? challengeId,
  }) async {
    saved.add((match: match, player: player, challengeId: challengeId));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSync implements SyncService {
  int requests = 0;

  @override
  Future<void> requestSync() async => requests++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

MatchResult _match(
  String id, {
  GameMode mode = GameMode.challenge,
  String? challengeId,
}) => MatchResult(
  id: id,
  mode: mode,
  category: 'Science',
  difficulty: Difficulty.easy,
  playedAt: DateTime(2026, 12, 16, 10),
  totalScore: 300,
  answers: const [],
  challengeId: challengeId,
);

void main() {
  late _FakeAuth auth;
  late _RecordingMatchDao dao;
  late _FakeSync sync;
  late SqlitePlayerStatsRepository repository;

  setUp(() {
    auth = _FakeAuth();
    dao = _RecordingMatchDao();
    sync = _FakeSync();
    repository = SqlitePlayerStatsRepository(dao, auth, sync);
  });

  test('a challenge match is saved with its challenge id', () async {
    await repository.saveMatch(_match('m1', challengeId: 'c7'));

    final saved = dao.saved.single;
    expect(saved.match.id, 'm1');
    expect(saved.player.id, 'alice');
    expect(saved.challengeId, 'c7');
    expect(sync.requests, 1);
  });

  test(
    'each attempt keeps the id, so the uploader can count only the first',
    () async {
      await repository.saveMatch(_match('m1', challengeId: 'c7'));
      await repository.saveMatch(_match('m2', challengeId: 'c7'));

      expect(dao.saved.map((s) => s.challengeId), ['c7', 'c7']);
    },
  );

  test('a normal match is saved without a challenge id', () async {
    await repository.saveMatch(_match('m1', mode: GameMode.solo));

    expect(dao.saved.single.challengeId, isNull);
  });

  test('a signed-out player cannot save', () async {
    auth.currentPlayer = null;

    await expectLater(
      repository.saveMatch(_match('m1', challengeId: 'c7')),
      throwsException,
    );
    expect(dao.saved, isEmpty);
    expect(sync.requests, 0);
  });
}
