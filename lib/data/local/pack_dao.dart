import 'dart:convert';

import 'package:sqflite_common/sqlite_api.dart';

import '../models/question_pack.dart';

/// Reads, saves and deletes question packs and their questions in SQLite.
///
/// Uses the `question_packs` and `pack_questions` tables created by
/// AppDatabase. `updated_at` is stored in milliseconds since epoch, and each
/// question's `options` as a JSON list.
class PackDao {
  PackDao(this._db);

  final Database _db;

  /// Saves [pack] for [ownerId], replacing any older copy of it and all of
  /// its old questions. Everything is written in one transaction, so a pack
  /// is never left half saved.
  Future<void> savePack(QuestionPack pack, {required String ownerId}) {
    return _db.transaction((txn) async {
      await txn.delete(
        'pack_questions',
        where: 'pack_id = ?',
        whereArgs: [pack.id],
      );
      await txn.insert('question_packs', {
        'id': pack.id,
        'owner_id': ownerId,
        'title': pack.title,
        'description': pack.description,
        'author_name': pack.authorName,
        'is_shared': pack.isShared ? 1 : 0,
        'updated_at': pack.updatedAt.millisecondsSinceEpoch,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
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
    });
  }

  /// Deletes the pack with [id]. Its questions are removed by the
  /// `ON DELETE CASCADE` foreign key on `pack_questions`.
  Future<void> deletePack(String id) {
    return _db.delete('question_packs', where: 'id = ?', whereArgs: [id]);
  }

  /// The packs owned by [ownerId], most recently updated first, each with
  /// its questions in order.
  Future<List<QuestionPack>> getPacks(String ownerId) async {
    final packRows = await _db.query(
      'question_packs',
      where: 'owner_id = ?',
      whereArgs: [ownerId],
      orderBy: 'updated_at DESC',
    );
    if (packRows.isEmpty) return const [];

    // Load the questions of all these packs in one query, then group them.
    final questionRows = await _db.rawQuery(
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
  }

  /// The pack with [id] and its questions in order, or null if there is none.
  Future<QuestionPack?> getPack(String id) async {
    final packRows = await _db.query(
      'question_packs',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (packRows.isEmpty) return null;

    final questionRows = await _db.query(
      'pack_questions',
      where: 'pack_id = ?',
      whereArgs: [id],
      orderBy: 'position',
    );
    return _packFrom(packRows.first, [
      for (final row in questionRows) _questionFrom(row),
    ]);
  }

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
