import 'dart:convert';

import 'package:uuid/uuid.dart';

import '../../core/utils/week_id.dart';
import '../models/answer_record.dart';
import '../models/category_accuracy.dart';
import '../models/difficulty.dart';
import '../models/game_mode.dart';
import '../models/match_result.dart';
import '../models/player.dart';
import '../models/question.dart';
import 'app_database.dart';

/// Saves finished matches and their answers in SQLite, queues their scores
/// for the leaderboards, and reads the match history back.
///
/// Uses the `matches`, `match_answers` and `pending_scores` tables created by
/// AppDatabase.
/// `played_at` is stored in milliseconds since epoch; the question of each
/// answer and the pass-and-play scores are stored as JSON.
class MatchDao {
  const MatchDao(this._database);

  final AppDatabase _database;

  /// Only these modes count for the leaderboards. Pass-and-play scores
  /// belong to several people on one phone, and custom packs are written by
  /// the players themselves.
  static const rankedModes = {GameMode.solo, GameMode.challenge};

  /// Saves [match], played by [player], with all of its answers in one
  /// transaction, so a match is never saved without its answers.
  ///
  /// A ranked match also gets a `pending_scores` row in the same transaction,
  /// so its score is uploaded later even if the app is offline now.
  /// [challengeId] links the score to a friend challenge. After saving, the
  /// caller asks SyncService to upload the queue.
  Future<void> saveMatch(
    MatchResult match, {
    required Player player,
    String? challengeId,
  }) => _database.withDatabase(
    (database) => database.transaction((txn) async {
      // matches.player_id must point to a players row. Add a basic one if
      // the player is not saved yet; their full profile is saved elsewhere.
      await txn.execute(
        '''
        INSERT INTO players (id, nickname, email, avatar_id, is_guest, updated_at)
        VALUES (?, ?, ?, ?, ?, ?)
        ON CONFLICT(id) DO NOTHING
        ''',
        [
          player.id,
          player.nickname,
          player.email,
          player.avatarId,
          player.isGuest ? 1 : 0,
          DateTime.now().millisecondsSinceEpoch,
        ],
      );
      await txn.insert('matches', {
        'id': match.id,
        'player_id': player.id,
        'mode': match.mode.name,
        'category': match.category,
        'difficulty': match.difficulty.name,
        'played_at': match.playedAt.millisecondsSinceEpoch,
        'total_score': match.totalScore,
        'player_scores': jsonEncode([
          for (final score in match.playerScores) score.toJson(),
        ]),
      });
      // match_answers.id is an INTEGER PRIMARY KEY, so SQLite numbers it.
      for (var i = 0; i < match.answers.length; i++) {
        final answer = match.answers[i];
        await txn.insert('match_answers', {
          'match_id': match.id,
          'position': i,
          'question': jsonEncode(answer.question.toJson()),
          'chosen_answer': answer.chosenAnswer,
          'is_correct': answer.isCorrect ? 1 : 0,
          'time_taken_ms': answer.timeTaken.inMilliseconds,
          'points': answer.pointsEarned,
          'skipped': answer.skipped ? 1 : 0,
        });
      }
      if (rankedModes.contains(match.mode)) {
        await txn.insert('pending_scores', {
          'id': const Uuid().v4(),
          'match_id': match.id,
          'player_id': player.id,
          'score': match.totalScore,
          'week_id': WeekId.of(match.playedAt.toLocal()),
          'challenge_id': challengeId,
          'created_at': DateTime.now().millisecondsSinceEpoch,
        });
      }
    }),
  );

  /// The matches of [playerId], newest first, each with its answers in
  /// order. Uses the (`player_id`, `played_at`) index.
  Future<List<MatchResult>> getMatchHistory(String playerId) =>
      _database.withDatabase((database) async {
        final matchRows = await database.query(
          'matches',
          where: 'player_id = ?',
          whereArgs: [playerId],
          orderBy: 'played_at DESC',
        );
        if (matchRows.isEmpty) return const <MatchResult>[];

        // Load the answers of all these matches in one query, then group them.
        final answerRows = await database.rawQuery(
          'SELECT ma.* FROM match_answers ma '
          'JOIN matches m ON m.id = ma.match_id '
          'WHERE m.player_id = ? '
          'ORDER BY ma.match_id, ma.position',
          [playerId],
        );
        final answersByMatch = <String, List<AnswerRecord>>{};
        for (final row in answerRows) {
          final matchId = row['match_id'] as String;
          answersByMatch.putIfAbsent(matchId, () => []).add(_answerFrom(row));
        }

        return [
          for (final row in matchRows)
            _matchFrom(row, answersByMatch[row['id']] ?? const []),
        ];
      });

  /// The match with [id] and its answers in order, or null if there is none.
  Future<MatchResult?> getMatch(String id) =>
      _database.withDatabase((database) async {
        final matchRows = await database.query(
          'matches',
          where: 'id = ?',
          whereArgs: [id],
          limit: 1,
        );
        if (matchRows.isEmpty) return null;

        final answerRows = await database.query(
          'match_answers',
          where: 'match_id = ?',
          whereArgs: [id],
          orderBy: 'position',
        );
        return _matchFrom(matchRows.first, [
          for (final row in answerRows) _answerFrom(row),
        ]);
      });

  /// Correct and total answers of [playerId] in each question category,
  /// calculated by one GROUP BY query.
  ///
  /// The category comes from each answer's question (a mixed "Any category"
  /// game has questions from many categories). Custom pack games are left
  /// out because their questions have no real category.
  Future<List<CategoryAccuracy>> getCategoryAccuracy(String playerId) =>
      _database.withDatabase((database) async {
        final rows = await database.rawQuery(
          '''
          SELECT json_extract(ma.question, '\$.category') AS category_name,
                 SUM(ma.is_correct) AS correct,
                 COUNT(*) AS total
          FROM match_answers ma
          JOIN matches m ON m.id = ma.match_id
          WHERE m.player_id = ? AND m.mode <> ?
          GROUP BY category_name
          ORDER BY category_name
          ''',
          [playerId, GameMode.customPack.name],
        );
        return [
          for (final row in rows)
            CategoryAccuracy(
              categoryName: row['category_name'] as String,
              correct: row['correct'] as int,
              total: row['total'] as int,
            ),
        ];
      });

  MatchResult _matchFrom(Map<String, Object?> row, List<AnswerRecord> answers) {
    final scores = jsonDecode(row['player_scores'] as String) as List;
    return MatchResult(
      id: row['id'] as String,
      mode: GameMode.fromName(row['mode'] as String?),
      category: row['category'] as String,
      difficulty: Difficulty.fromName(row['difficulty'] as String?),
      playedAt: DateTime.fromMillisecondsSinceEpoch(row['played_at'] as int),
      totalScore: row['total_score'] as int,
      answers: answers,
      playerScores: [
        for (final score in scores)
          PlayerScore.fromJson(score as Map<String, dynamic>),
      ],
    );
  }

  AnswerRecord _answerFrom(Map<String, Object?> row) {
    return AnswerRecord(
      question: Question.fromJson(
        jsonDecode(row['question'] as String) as Map<String, dynamic>,
      ),
      chosenAnswer: row['chosen_answer'] as String?,
      isCorrect: row['is_correct'] == 1,
      timeTaken: Duration(milliseconds: row['time_taken_ms'] as int),
      pointsEarned: row['points'] as int,
      skipped: row['skipped'] == 1,
    );
  }
}
