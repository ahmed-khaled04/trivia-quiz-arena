import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/models/leaderboard_entry.dart';
import 'package:quiz_arena/data/models/player.dart';
import 'package:quiz_arena/data/repositories/auth_repository.dart';
import 'package:quiz_arena/data/repositories/firestore_leaderboard_repository.dart';

// Wednesday of ISO week 2026-W51.
final _now = DateTime(2026, 12, 16, 10);
const _thisWeek = '2026-W51';
const _lastWeek = '2026-W50';

class _FakeAuth implements AuthRepository {
  _FakeAuth(this.currentPlayer);

  @override
  Player? currentPlayer;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

/// Fails every read the way Firestore does without a connection.
class _OfflineFirestore extends FakeFirebaseFirestore {
  @override
  CollectionReference<Map<String, dynamic>> collection(String path) =>
      throw FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');
}

void main() {
  late FakeFirebaseFirestore firestore;
  late _FakeAuth auth;

  FirestoreLeaderboardRepository repository([FirebaseFirestore? store]) =>
      FirestoreLeaderboardRepository(
        store ?? firestore,
        auth: auth,
        now: () => _now,
      );

  Future<void> seedGlobal(String uid, String nickname, Object? totalScore) =>
      firestore.doc('leaderboard_global/$uid').set({
        'nickname': nickname,
        'totalScore': totalScore,
      });

  Future<void> seedWeekly(
    String week,
    String uid,
    String nickname,
    Object? bestScore,
  ) => firestore.doc('leaderboard_weekly/$week/scores/$uid').set({
    'nickname': nickname,
    'bestScore': bestScore,
  });

  setUp(() {
    firestore = FakeFirebaseFirestore();
    auth = _FakeAuth(const Player(id: 'uid-bo', nickname: 'Bo'));
  });

  group('global leaderboard', () {
    test('ranks players by total score, highest first', () async {
      await seedGlobal('uid-ana', 'Ana', 300);
      await seedGlobal('uid-bo', 'Bo', 900);
      await seedGlobal('uid-cy', 'Cy', 600);

      expect(await repository().getGlobalLeaderboard(), const [
        LeaderboardEntry(
          rank: 1,
          playerId: 'uid-bo',
          nickname: 'Bo',
          score: 900,
          isCurrentPlayer: true,
        ),
        LeaderboardEntry(
          rank: 2,
          playerId: 'uid-cy',
          nickname: 'Cy',
          score: 600,
        ),
        LeaderboardEntry(
          rank: 3,
          playerId: 'uid-ana',
          nickname: 'Ana',
          score: 300,
        ),
      ]);
    });

    test('shows only the top 50', () async {
      for (var i = 1; i <= 55; i++) {
        await seedGlobal('uid-$i', 'Player $i', i * 10);
      }

      final entries = await repository().getGlobalLeaderboard();

      expect(entries, hasLength(50));
      expect(entries.first.score, 550);
      expect(entries.last.score, 60);
    });

    test('equal scores share a rank', () async {
      await seedGlobal('uid-ana', 'Ana', 500);
      await seedGlobal('uid-bo', 'Bo', 500);
      await seedGlobal('uid-cy', 'Cy', 100);

      final entries = await repository().getGlobalLeaderboard();

      expect(entries.map((e) => e.rank), [1, 1, 3]);
      expect(entries.map((e) => e.nickname), ['Ana', 'Bo', 'Cy']);
    });

    test('marks no row when signed out', () async {
      auth.currentPlayer = null;
      await seedGlobal('uid-bo', 'Bo', 900);

      final entries = await repository().getGlobalLeaderboard();

      expect(entries.single.isCurrentPlayer, isFalse);
    });

    test('reads a score stored as a double', () async {
      await seedGlobal('uid-ana', 'Ana', 1200.0);

      final entries = await repository().getGlobalLeaderboard();

      expect(entries.single.score, 1200);
    });

    test('leaves out broken documents', () async {
      await seedGlobal('uid-ana', 'Ana', 300);
      await firestore.doc('leaderboard_global/uid-bad-name').set({
        'nickname': 42,
        'totalScore': 500,
      });
      await firestore.doc('leaderboard_global/uid-no-name').set({
        'totalScore': 800,
      });

      final entries = await repository().getGlobalLeaderboard();

      expect(entries.map((e) => e.playerId), ['uid-ana']);
    });

    test('is empty when nobody has played', () async {
      expect(await repository().getGlobalLeaderboard(), isEmpty);
    });

    test('throws when Firestore cannot be reached', () {
      expect(
        repository(_OfflineFirestore()).getGlobalLeaderboard(),
        throwsA(isA<FirebaseException>()),
      );
    });
  });

  group('weekly leaderboard', () {
    test('ranks this week\'s best scores', () async {
      await seedWeekly(_thisWeek, 'uid-ana', 'Ana', 700);
      await seedWeekly(_thisWeek, 'uid-bo', 'Bo', 400);

      expect(await repository().getWeeklyLeaderboard(), const [
        LeaderboardEntry(
          rank: 1,
          playerId: 'uid-ana',
          nickname: 'Ana',
          score: 700,
        ),
        LeaderboardEntry(
          rank: 2,
          playerId: 'uid-bo',
          nickname: 'Bo',
          score: 400,
          isCurrentPlayer: true,
        ),
      ]);
    });

    test('leaves out other weeks', () async {
      await seedWeekly(_lastWeek, 'uid-cy', 'Cy', 999);
      await seedWeekly(_thisWeek, 'uid-ana', 'Ana', 700);

      final entries = await repository().getWeeklyLeaderboard();

      expect(entries.map((e) => e.playerId), ['uid-ana']);
    });

    test('is empty at the start of a new week', () async {
      await seedWeekly(_lastWeek, 'uid-ana', 'Ana', 700);

      expect(await repository().getWeeklyLeaderboard(), isEmpty);
    });

    test('changes week on Monday', () async {
      await seedWeekly(_thisWeek, 'uid-ana', 'Ana', 700);
      await seedWeekly('2026-W52', 'uid-bo', 'Bo', 100);
      final monday = FirestoreLeaderboardRepository(
        firestore,
        auth: auth,
        now: () => DateTime(2026, 12, 21, 0, 5),
      );

      final entries = await monday.getWeeklyLeaderboard();

      expect(entries.map((e) => e.playerId), ['uid-bo']);
    });

    test('shows only the top 50', () async {
      for (var i = 1; i <= 55; i++) {
        await seedWeekly(_thisWeek, 'uid-$i', 'Player $i', i);
      }

      final entries = await repository().getWeeklyLeaderboard();

      expect(entries, hasLength(50));
      expect(entries.first.score, 55);
    });

    test('throws when Firestore cannot be reached', () {
      expect(
        repository(_OfflineFirestore()).getWeeklyLeaderboard(),
        throwsA(isA<FirebaseException>()),
      );
    });
  });
}
