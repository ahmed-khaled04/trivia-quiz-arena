import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/local/app_database.dart';
import 'package:quiz_arena/data/local/category_dao.dart';
import 'package:quiz_arena/data/models/category.dart';
import 'package:sqflite_sqlcipher/sqflite.dart' show DatabaseException;
import 'package:sqlite3/sqlite3.dart';

import 'in_memory_app_database.dart';

void main() {
  const general = Category(id: 9, name: 'General Knowledge');
  const books = Category(id: 10, name: "Readers' Books");
  const film = Category(id: 11, name: 'Film');
  final fetchedAt = DateTime.utc(2026, 12, 14, 8);
  final refreshedAt = DateTime.utc(2026, 12, 14, 9);
  late AppDatabase database;
  late Database sqlite;
  late CategoryDao dao;

  setUp(() {
    final fixture = setUpInMemoryDatabase();
    database = fixture.database;
    sqlite = fixture.sqlite;
    dao = CategoryDao(database);
  });

  test('stores timestamps and returns categories ordered by ID', () async {
    await dao.saveAll([books, general], fetchedAt: fetchedAt);

    expect(await dao.getAll(), [general, books]);
    final rows = sqlite.select('SELECT fetched_at FROM categories');
    expect(
      rows.map((row) => row['fetched_at']),
      everyElement(fetchedAt.millisecondsSinceEpoch),
    );
  });

  test('returns an empty list for an empty cache', () async {
    await dao.saveAll([]);
    expect(await dao.getAll(), isEmpty);
  });

  test('upserts each ID once and updates only supplied categories', () async {
    await dao.saveAll([general, books], fetchedAt: fetchedAt);
    const renamed = Category(id: 9, name: 'General Trivia');
    await dao.saveAll([general, renamed], fetchedAt: refreshedAt);

    expect(await dao.getAll(), [renamed, books]);
    final rows = sqlite.select('SELECT fetched_at FROM categories ORDER BY id');
    expect(rows.map((row) => row['fetched_at']), [
      refreshedAt.millisecondsSinceEpoch,
      fetchedAt.millisecondsSinceEpoch,
    ]);
  });

  test(
    'updates a category in place and preserves its cached question',
    () async {
      await dao.saveAll([general]);
      sqlite.execute('PRAGMA recursive_triggers = ON');
      sqlite.execute('''
      CREATE TRIGGER prevent_category_delete BEFORE DELETE ON categories
      BEGIN
        SELECT RAISE(ABORT, 'Category rows must be updated in place');
      END
    ''');
      sqlite.execute('''
      INSERT INTO cached_questions (
        id, category_id, difficulty, text, correct_answer, incorrect_answers,
        fetched_at
      ) VALUES ('question', 9, 'easy', 'Question?', 'A', '["B","C","D"]', 1)
    ''');

      const renamed = Category(id: 9, name: 'General Trivia');
      await dao.saveAll([renamed]);

      expect(await dao.getAll(), [renamed]);
      final question = sqlite.select(
        "SELECT category_id FROM cached_questions WHERE id = 'question'",
      );
      expect(question.single['category_id'], general.id);
      expect(sqlite.select('PRAGMA foreign_key_check'), isEmpty);
    },
  );

  test('rolls back a failed batch and permits a later save', () async {
    await dao.saveAll([general], fetchedAt: fetchedAt);
    sqlite.execute('''
      CREATE TRIGGER reject_film BEFORE INSERT ON categories WHEN NEW.id = 11
      BEGIN
        SELECT RAISE(ABORT, 'Category rejected');
      END
    ''');

    const renamed = Category(id: 9, name: 'General Trivia');
    await expectLater(
      dao.saveAll([renamed, books, film], fetchedAt: refreshedAt),
      throwsA(isA<DatabaseException>()),
    );

    expect(await dao.getAll(), [general]);
    expect(
      sqlite.select('SELECT fetched_at FROM categories').single['fetched_at'],
      fetchedAt.millisecondsSinceEpoch,
    );
    await dao.saveAll([renamed, books], fetchedAt: refreshedAt);
    expect(await dao.getAll(), [renamed, books]);
  });

  test('blocks reads and writes while the database is suspended', () async {
    await dao.saveAll([general]);
    await database.suspend();

    await expectLater(dao.getAll(), throwsStateError);
    await expectLater(dao.saveAll([books]), throwsStateError);

    database.resume();
    expect(await dao.getAll(), [general]);
  });
}
