import 'dart:convert';

import 'package:sqflite_common/sqlite_api.dart';

import '../models/match_result.dart';

/// Saves finished matches and their answers in SQLite.
///
/// Uses the `matches` and `match_answers` tables created by AppDatabase.
/// `played_at` is stored in milliseconds since epoch; the question of each
/// answer and the pass-and-play scores are stored as JSON.
class MatchDao {
  MatchDao(this._db);

  final Database _db;

  /// Saves [match], played by [playerId], with all of its answers in one
  /// transaction, so a match is never saved without its answers.
  Future<void> saveMatch(MatchResult match, {required String playerId}) {
    return _db.transaction((txn) async {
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
      for (var i = 0; i < match.answers.length; i++) {
        final answer = match.answers[i];
        await txn.insert('match_answers', {
          'id': '${match.id}_$i',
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
    });
  }
}
