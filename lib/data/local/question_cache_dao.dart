import 'dart:convert';

import 'package:sqflite_sqlcipher/sqflite.dart' show Transaction;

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

  /// Takes up to [amount] questions from the current cycle.
  ///
  /// Starts a new cycle only after all difficulties in the category are used.
  Future<List<Question>> takeUnused(
    int categoryId,
    Difficulty difficulty,
    int amount,
  ) async {
    if (amount <= 0) return const [];

    return _database.withDatabase(
      (database) => database.transaction<List<Question>>((transaction) async {
        var rows = await _selectQuestions(
          transaction,
          categoryId,
          difficulty,
          amount,
          used: 0,
        );
        if (rows.isEmpty) {
          final unusedInCategory = await transaction.rawQuery(
            'SELECT 1 FROM cached_questions WHERE category_id = ? AND used = 0 LIMIT 1',
            [categoryId],
          );
          if (unusedInCategory.isNotEmpty) return const [];

          rows = await _selectQuestions(
            transaction,
            categoryId,
            difficulty,
            amount,
            used: 1,
          );
          if (rows.isEmpty) return const [];

          await transaction.execute(
            'UPDATE cached_questions SET used = 0 WHERE category_id = ?',
            [categoryId],
          );
        }

        final questions = [
          for (final row in rows)
            Question.fromJson({
              'id': row['id'],
              'category': row['category'],
              'difficulty': row['difficulty'],
              'text': row['text'],
              'correctAnswer': row['correct_answer'],
              'incorrectAnswers': jsonDecode(
                row['incorrect_answers'] as String,
              ),
            }),
        ];
        final batch = transaction.batch();
        for (final question in questions) {
          batch.execute('UPDATE cached_questions SET used = 1 WHERE id = ?', [
            question.id,
          ]);
        }
        await batch.commit(noResult: true);
        return questions;
      }),
    );
  }

  Future<List<Map<String, Object?>>> _selectQuestions(
    Transaction transaction,
    int categoryId,
    Difficulty difficulty,
    int amount, {
    required int used,
  }) => transaction.rawQuery(
    '''
    SELECT q.id, c.name AS category, q.difficulty, q.text, q.correct_answer,
           q.incorrect_answers
    FROM cached_questions q
    JOIN categories c ON c.id = q.category_id
    WHERE q.category_id = ? AND q.difficulty = ? AND q.used = ?
    ORDER BY q.id
    LIMIT ?
    ''',
    [categoryId, difficulty.name, used, amount],
  );
}
