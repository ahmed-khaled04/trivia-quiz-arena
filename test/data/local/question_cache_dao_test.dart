import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/local/app_database.dart';
import 'package:quiz_arena/data/local/category_dao.dart';
import 'package:quiz_arena/data/local/question_cache_dao.dart';
import 'package:quiz_arena/data/models/category.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/data/models/question.dart';
import 'package:sqflite_sqlcipher/sqflite.dart' show DatabaseException;
import 'package:sqlite3/sqlite3.dart';

import 'in_memory_app_database.dart';

const _general = Category(id: 9, name: 'General Knowledge');
const _science = Category(id: 17, name: 'Science & Nature');
const _wrongAnswers = ['"No"', 'Café', r'C:\Trivia'];

Question _apiQuestion(
  String text, {
  Category category = _general,
  Difficulty difficulty = Difficulty.easy,
}) => Question.fromApiJson({
  'category': Uri.encodeComponent(category.name),
  'difficulty': difficulty.apiValue,
  'question': Uri.encodeComponent(text),
  'correct_answer': Uri.encodeComponent('100%'),
  'incorrect_answers': _wrongAnswers.map(Uri.encodeComponent).toList(),
});

void main() {
  final fetchedAt = DateTime.utc(2026, 12, 14, 8);
  late AppDatabase database;
  late Database sqlite;
  late QuestionCacheDao dao;

  setUp(() async {
    final fixture = setUpInMemoryDatabase();
    database = fixture.database;
    sqlite = fixture.sqlite;
    dao = QuestionCacheDao(database);
    await CategoryDao(database).saveAll([_general, _science]);
  });

  test('stores decoded text and answers, JSON, and cache metadata', () async {
    const text = 'What does "%2F" represent?';
    final question = _apiQuestion(text);

    await dao.saveQuestions(
      [question],
      categoryId: _general.id,
      fetchedAt: fetchedAt,
    );

    final row = sqlite.select('SELECT * FROM cached_questions').single;
    expect(row['id'], question.id);
    expect(row['category_id'], _general.id);
    expect(row['difficulty'], Difficulty.easy.name);
    expect(row['text'], text);
    expect(row['correct_answer'], '100%');
    expect(jsonDecode(row['incorrect_answers'] as String), _wrongAnswers);
    expect(row['used'], 0);
    expect(row['fetched_at'], fetchedAt.millisecondsSinceEpoch);
  });

  test('stores identical API questions once using their model ID', () async {
    final first = _apiQuestion('How much is the full amount?');
    final duplicate = _apiQuestion('How much is the full amount?');
    expect(first.id, duplicate.id);

    await dao.saveQuestions([first, duplicate], categoryId: _general.id);

    expect(
      sqlite.select('SELECT id FROM cached_questions').single['id'],
      first.id,
    );
    expect(await dao.countUnused(_general.id, Difficulty.easy), 1);
  });

  test('keeps the used state when a question is downloaded again', () async {
    const text = 'Which answer has a percent sign?';
    final question = _apiQuestion(text);
    await dao.saveQuestions(
      [question],
      categoryId: _general.id,
      fetchedAt: fetchedAt,
    );
    sqlite.execute('UPDATE cached_questions SET used = 1 WHERE id = ?', [
      question.id,
    ]);

    await dao.saveQuestions(
      [_apiQuestion(text)],
      categoryId: _general.id,
      fetchedAt: fetchedAt.add(const Duration(hours: 1)),
    );

    final row = sqlite
        .select('SELECT used, fetched_at FROM cached_questions')
        .single;
    expect(row['used'], 1);
    expect(row['fetched_at'], fetchedAt.millisecondsSinceEpoch);
    expect(await dao.countUnused(_general.id, Difficulty.easy), 0);
  });

  test(
    'counts only unused questions for the requested category and difficulty',
    () async {
      final used = _apiQuestion('Already answered?');
      await dao.saveQuestions([
        used,
        _apiQuestion('First easy question?'),
        _apiQuestion('Second easy question?'),
        _apiQuestion('Medium question?', difficulty: Difficulty.medium),
      ], categoryId: _general.id);
      await dao.saveQuestions([
        _apiQuestion('Science question?', category: _science),
      ], categoryId: _science.id);
      sqlite.execute('UPDATE cached_questions SET used = 1 WHERE id = ?', [
        used.id,
      ]);

      expect(await dao.countUnused(_general.id, Difficulty.easy), 2);
      expect(await dao.countUnused(_general.id, Difficulty.medium), 1);
      expect(await dao.countUnused(_general.id, Difficulty.hard), 0);
      expect(await dao.countUnused(_science.id, Difficulty.easy), 1);
    },
  );

  test('counts zero in an empty cache', () async {
    await dao.saveQuestions([], categoryId: _general.id);
    expect(await dao.countUnused(_general.id, Difficulty.easy), 0);
  });

  test('rejects questions whose category is not cached', () async {
    await expectLater(
      dao.saveQuestions([_apiQuestion('Missing parent?')], categoryId: 999),
      throwsA(
        isA<DatabaseException>().having(
          (error) => error.toString(),
          'error',
          contains('FOREIGN KEY'),
        ),
      ),
    );
    expect(sqlite.select('SELECT id FROM cached_questions'), isEmpty);
  });

  test(
    'rolls back earlier inserts when a later row in the batch fails',
    () async {
      const rejected = 'Rejected question?';
      sqlite.execute('''
      CREATE TRIGGER reject_question
      BEFORE INSERT ON cached_questions WHEN NEW.text = 'Rejected question?'
      BEGIN
        SELECT RAISE(ABORT, 'Question rejected');
      END
    ''');
      final valid = _apiQuestion('Valid question?');

      await expectLater(
        dao.saveQuestions([
          valid,
          _apiQuestion(rejected),
        ], categoryId: _general.id),
        throwsA(isA<DatabaseException>()),
      );

      expect(await dao.countUnused(_general.id, Difficulty.easy), 0);
      await dao.saveQuestions([valid], categoryId: _general.id);
      expect(await dao.countUnused(_general.id, Difficulty.easy), 1);
    },
  );

  test('blocks saving and counting while the database is suspended', () async {
    await dao.saveQuestions([
      _apiQuestion('Saved question?'),
    ], categoryId: _general.id);
    await database.suspend();

    await expectLater(
      dao.countUnused(_general.id, Difficulty.easy),
      throwsStateError,
    );
    await expectLater(
      dao.saveQuestions([
        _apiQuestion('Paused question?'),
      ], categoryId: _general.id),
      throwsStateError,
    );

    database.resume();
    expect(await dao.countUnused(_general.id, Difficulty.easy), 1);
  });
}
