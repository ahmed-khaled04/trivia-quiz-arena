import 'dart:convert';

import 'package:uuid/uuid.dart';

import '../../core/utils/week_id.dart';
import '../models/game_mode.dart';
import '../models/match_result.dart';
import 'app_database.dart';

/// Saves finished matches and their answers in SQLite, and queues their
/// scores for the leaderboards.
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

  /// Saves [match], played by [playerId], with all of its answers in one
  /// transaction, so a match is never saved without its answers.
  ///
  /// A ranked match also gets a `pending_scores` row in the same transaction,
  /// so its score is uploaded later even if the app is offline now.
  /// [challengeId] links the score to a friend challenge. After saving, the
  /// caller asks SyncService to upload the queue.
  Future<void> saveMatch(
    MatchResult match, {
    required String playerId,
    String? challengeId,
  }) => _database.withDatabase(
    (database) => database.transaction((txn) async {
      await txn.insert('matches', {
        'id': match.id,
        'player_id': playerId,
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
          'player_id': playerId,
          'score': match.totalScore,
          'week_id': WeekId.of(match.playedAt.toLocal()),
          'challenge_id': challengeId,
          'created_at': DateTime.now().millisecondsSinceEpoch,
        });
      }
    }),
  );
}
