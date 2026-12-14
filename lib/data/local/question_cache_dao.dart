import 'dart:convert';

import '../models/difficulty.dart';
import '../models/question.dart';
import 'app_database.dart';

class QuestionCacheDao {
  const QuestionCacheDao(this._database);

  final AppDatabase _database;

  /// Adds questions for a cached category, preserving rows with matching IDs.
  Future<void> saveQuestions(
    Iterable<Question> questions, {
    required int categoryId,
    DateTime? fetchedAt,
  }) async {
    final entries = questions.toList(growable: false);
    if (entries.isEmpty) return;

    final timestamp = (fetchedAt ?? DateTime.now()).millisecondsSinceEpoch;
    await _database.withDatabase((database) async {
      final batch = database.batch();
      for (final question in entries) {
        batch.execute(
          '''
          INSERT INTO cached_questions (
            id, category_id, difficulty, text, correct_answer, incorrect_answers,
            used, fetched_at
          ) VALUES (?, ?, ?, ?, ?, ?, 0, ?)
          ON CONFLICT(id) DO NOTHING
          ''',
          [
            question.id,
            categoryId,
            question.difficulty.name,
            question.text,
            question.correctAnswer,
            jsonEncode(question.incorrectAnswers),
            timestamp,
          ],
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<int> countUnused(int categoryId, Difficulty difficulty) =>
      _database.withDatabase((database) async {
        final rows = await database.rawQuery(
          '''
          SELECT COUNT(*) AS unused_count
          FROM cached_questions
          WHERE category_id = ? AND difficulty = ? AND used = 0
          ''',
          [categoryId, difficulty.name],
        );
        return rows.single['unused_count'] as int;
      });
}
