import 'dart:convert';

import '../models/question_pack.dart';
import 'app_database.dart';

/// Reads question packs and their questions from SQLite.
///
/// Uses the `question_packs` and `pack_questions` tables created by
/// AppDatabase. `updated_at` is stored in milliseconds since epoch, and each
/// question's `options` as a JSON list.
class PackDao {
  const PackDao(this._database);

  final AppDatabase _database;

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
