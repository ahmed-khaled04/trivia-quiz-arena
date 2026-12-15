import 'dart:convert';

import '../models/question_pack.dart';
import 'app_database.dart';

/// Reads, saves and deletes question packs and their questions in SQLite.
///
/// Uses the `question_packs` and `pack_questions` tables created by
/// AppDatabase. `updated_at` is stored in milliseconds since epoch, and each
/// question's `options` as a JSON list.
class PackDao {
  const PackDao(this._database);

  final AppDatabase _database;

  /// Saves [pack] for [ownerId], replacing any older copy of it and all of
  /// its old questions. Everything is written in one transaction, so a pack
  /// is never left half saved.
  Future<void> savePack(QuestionPack pack, {required String ownerId}) =>
      _database.withDatabase(
        (database) => database.transaction((txn) async {
          await txn.delete(
            'pack_questions',
            where: 'pack_id = ?',
            whereArgs: [pack.id],
          );
          // Insert the pack, or update it when it already exists.
          await txn.execute(
            '''
            INSERT INTO question_packs (
              id, owner_id, title, description, author_name, is_shared,
              updated_at
            ) VALUES (?, ?, ?, ?, ?, ?, ?)
            ON CONFLICT(id) DO UPDATE SET
              owner_id = excluded.owner_id,
              title = excluded.title,
              description = excluded.description,
              author_name = excluded.author_name,
              is_shared = excluded.is_shared,
              updated_at = excluded.updated_at
            ''',
            [
              pack.id,
              ownerId,
              pack.title,
              pack.description,
              pack.authorName,
              pack.isShared ? 1 : 0,
              pack.updatedAt.millisecondsSinceEpoch,
            ],
          );
          for (var i = 0; i < pack.questions.length; i++) {
            final question = pack.questions[i];
            await txn.insert('pack_questions', {
              'id': question.id,
              'pack_id': pack.id,
              'position': i,
              'text': question.text,
              'options': jsonEncode(question.options),
              'correct_index': question.correctIndex,
            });
          }
        }),
      );

  /// Deletes the pack with [id]. Its questions are removed by the
  /// `ON DELETE CASCADE` foreign key on `pack_questions`.
  Future<void> deletePack(String id) => _database.withDatabase(
    (database) =>
        database.delete('question_packs', where: 'id = ?', whereArgs: [id]),
  );

  /// The packs owned by [ownerId], most recently updated first, each with
  /// its questions in order.
  Future<List<QuestionPack>> getPacks(String ownerId) =>
      _database.withDatabase((database) async {
        final packRows = await database.query(
          'question_packs',
          where: 'owner_id = ?',
          whereArgs: [ownerId],
          orderBy: 'updated_at DESC',
        );
        if (packRows.isEmpty) return const <QuestionPack>[];

        // Load the questions of all these packs in one query, then group them.
        final questionRows = await database.rawQuery(
          'SELECT pq.* FROM pack_questions pq '
          'JOIN question_packs qp ON qp.id = pq.pack_id '
          'WHERE qp.owner_id = ? '
          'ORDER BY pq.pack_id, pq.position',
          [ownerId],
        );
        final questionsByPack = <String, List<PackQuestion>>{};
        for (final row in questionRows) {
          final packId = row['pack_id'] as String;
          questionsByPack.putIfAbsent(packId, () => []).add(_questionFrom(row));
        }

        return [
          for (final row in packRows)
            _packFrom(row, questionsByPack[row['id']] ?? const []),
        ];
      });

  /// The pack with [id] and its questions in order, or null if there is none.
  Future<QuestionPack?> getPack(String id) =>
      _database.withDatabase((database) async {
        final packRows = await database.query(
          'question_packs',
          where: 'id = ?',
          whereArgs: [id],
          limit: 1,
        );
        if (packRows.isEmpty) return null;

        final questionRows = await database.query(
          'pack_questions',
          where: 'pack_id = ?',
          whereArgs: [id],
          orderBy: 'position',
        );
        return _packFrom(packRows.first, [
          for (final row in questionRows) _questionFrom(row),
        ]);
      });

  QuestionPack _packFrom(
    Map<String, Object?> row,
    List<PackQuestion> questions,
  ) {
    return QuestionPack(
      id: row['id'] as String,
      title: row['title'] as String,
      description: row['description'] as String? ?? '',
      authorName: row['author_name'] as String,
      isShared: (row['is_shared'] as int? ?? 0) == 1,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(row['updated_at'] as int),
      questions: questions,
    );
  }

  PackQuestion _questionFrom(Map<String, Object?> row) {
    return PackQuestion(
      id: row['id'] as String,
      text: row['text'] as String,
      options: List<String>.from(jsonDecode(row['options'] as String) as List),
      correctIndex: row['correct_index'] as int,
    );
  }
}
