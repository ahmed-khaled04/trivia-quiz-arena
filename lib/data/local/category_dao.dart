import '../models/category.dart';
import 'app_database.dart';

class CategoryDao {
  const CategoryDao(this._database);

  final AppDatabase _database;

  /// Saves the supplied categories as one batch without removing other rows.
  Future<void> saveAll(
    Iterable<Category> categories, {
    DateTime? fetchedAt,
  }) async {
    final entries = categories.toList(growable: false);
    if (entries.isEmpty) return;

    final timestamp = (fetchedAt ?? DateTime.now()).millisecondsSinceEpoch;
    await _database.withDatabase((database) async {
      final batch = database.batch();
      for (final category in entries) {
        batch.execute(
          '''
          INSERT INTO categories (id, name, fetched_at)
          VALUES (?, ?, ?)
          ON CONFLICT(id) DO UPDATE SET
            name = excluded.name,
            fetched_at = excluded.fetched_at
          ''',
          [category.id, category.name, timestamp],
        );
      }
      await batch.commit(noResult: true);
    });
  }

  /// Reads all cached categories ordered by their Open Trivia DB IDs.
  Future<List<Category>> getAll() => _database.withDatabase((database) async {
    final rows = await database.query(
      'categories',
      columns: ['id', 'name'],
      orderBy: 'id ASC',
    );
    return rows.map(Category.fromJson).toList();
  });
}
