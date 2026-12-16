import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/local/player_dao.dart';
import 'package:quiz_arena/data/models/player.dart';
import 'package:sqlite3/sqlite3.dart';

import 'in_memory_app_database.dart';

void main() {
  const ana = Player(
    id: 'ana',
    nickname: 'Ana',
    email: 'ana@example.com',
    avatarId: 'fox',
    totalScore: 900,
    gamesPlayed: 5,
    correctAnswers: 30,
    totalAnswers: 50,
    currentStreakDays: 2,
    bestStreakDays: 4,
  );
  late Database sqlite;
  late PlayerDao dao;

  setUp(() {
    final fixture = setUpInMemoryDatabase();
    sqlite = fixture.sqlite;
    dao = PlayerDao(fixture.database);
  });

  test('saves and finds a player with all their details', () async {
    await dao.save(ana);
    await dao.save(const Player(id: 'g1', nickname: 'Guest', isGuest: true));

    expect(await dao.find('ana'), ana);
    expect((await dao.find('g1'))?.isGuest, isTrue);
    expect(await dao.find('nobody'), isNull);
  });

  test('saving again updates the player and keeps their matches', () async {
    await dao.save(ana);
    sqlite.execute('''
      INSERT INTO matches
        (id, player_id, mode, category, difficulty, played_at, total_score)
      VALUES ('m1', 'ana', 'solo', 'Film', 'easy', 0, 10)
    ''');

    final renamed = ana.copyWith(nickname: 'Anna', totalScore: 950);
    await dao.save(renamed);

    expect(await dao.find('ana'), renamed);
    expect(sqlite.select('SELECT id FROM matches'), hasLength(1));
  });
}
