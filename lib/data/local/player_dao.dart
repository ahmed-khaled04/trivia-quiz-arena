import '../models/player.dart';
import 'app_database.dart';

/// Keeps a copy of signed-in players in SQLite, so the app can open without
/// a connection. Firestore holds the real profile.
class PlayerDao {
  const PlayerDao(this._database);

  final AppDatabase _database;

  /// Adds [player] or updates their row. The row is never replaced, because
  /// saved matches point to it.
  Future<void> save(Player player) => _database.withDatabase(
    (database) => database.execute(
      '''
      INSERT INTO players (
        id, nickname, email, avatar_id, is_guest, total_score, games_played,
        correct_answers, total_answers, current_streak_days, best_streak_days,
        updated_at
      )
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(id) DO UPDATE SET
        nickname = excluded.nickname,
        email = excluded.email,
        avatar_id = excluded.avatar_id,
        is_guest = excluded.is_guest,
        total_score = excluded.total_score,
        games_played = excluded.games_played,
        correct_answers = excluded.correct_answers,
        total_answers = excluded.total_answers,
        current_streak_days = excluded.current_streak_days,
        best_streak_days = excluded.best_streak_days,
        updated_at = excluded.updated_at
      ''',
      [
        player.id,
        player.nickname,
        player.email,
        player.avatarId,
        player.isGuest ? 1 : 0,
        player.totalScore,
        player.gamesPlayed,
        player.correctAnswers,
        player.totalAnswers,
        player.currentStreakDays,
        player.bestStreakDays,
        DateTime.now().millisecondsSinceEpoch,
      ],
    ),
  );

  /// The saved copy of the player with [id], or null when there is none.
  Future<Player?> find(String id) => _database.withDatabase((database) async {
    final rows = await database.query(
      'players',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (rows.isEmpty) return null;
    final row = rows.single;
    return Player(
      id: row['id'] as String,
      nickname: row['nickname'] as String,
      email: row['email'] as String?,
      avatarId: row['avatar_id'] as String?,
      isGuest: row['is_guest'] == 1,
      totalScore: row['total_score'] as int,
      gamesPlayed: row['games_played'] as int,
      correctAnswers: row['correct_answers'] as int,
      totalAnswers: row['total_answers'] as int,
      currentStreakDays: row['current_streak_days'] as int,
      bestStreakDays: row['best_streak_days'] as int,
    );
  });
}
