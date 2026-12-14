import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/local/app_database.dart';
import 'package:quiz_arena/data/local/database_key.dart';
import 'package:sqlite3/sqlite3.dart';

const _insertPlayer = """
  INSERT INTO players (id, nickname, updated_at)
  VALUES ('player', 'Quizzer', 1000)
""";
const _insertPack = """
  INSERT INTO question_packs (id, owner_id, title, author_name, updated_at)
  VALUES ('pack', 'player', 'Trivia', 'Quizzer', 1000)
""";
const _insertPackQuestion = """
  INSERT INTO pack_questions (id, pack_id, position, text, options, correct_index)
  VALUES ('pack-question', ?, 0, 'Question', '["A","B","C","D"]', 0)
""";
const _insertMatch = """
  INSERT INTO matches (id, player_id, mode, category, difficulty, played_at, total_score)
  VALUES ('match', ?, 'solo', 'Trivia', 'easy', 1000, 0)
""";
const _insertAnswer = """
  INSERT INTO match_answers (match_id, position, question, is_correct, time_taken_ms, points)
  VALUES (?, 0, '{}', 0, 1000, 0)
""";
const _insertScore = """
  INSERT INTO pending_scores (id, match_id, player_id, score, week_id, created_at)
  VALUES (?, ?, 'player', 0, '2026-W51', 1000)
""";
const _insertCachedQuestion = """
  INSERT INTO cached_questions (id, category_id, difficulty, text, correct_answer, incorrect_answers, fetched_at)
  VALUES ('cached', ?, 'easy', 'Question', 'A', '["B","C","D"]', 1000)
""";

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.davidmartos96.sqflite_sqlcipher');
  late Database sqlite;

  setUp(() async {
    // Run the real AppDatabase callbacks through SQLite on the test host.
    sqlite = sqlite3.openInMemory()..execute('PRAGMA foreign_keys = OFF');
    FlutterSecureStorage.setMockInitialValues({
      'quiz_arena.database_key': 'a' * 64,
    });
    final database = AppDatabase(DatabaseKey());
    final messenger = binding.defaultBinaryMessenger;
    addTearDown(() async {
      try {
        await database.close();
      } finally {
        messenger.setMockMethodCallHandler(channel, null);
        sqlite.close();
      }
    });

    messenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'getDatabasesPath':
          return '/test/databases';
        case 'openDatabase':
          return {'id': 1};
        case 'execute':
          sqlite.execute(call.arguments['sql'] as String);
          return null;
        case 'query':
          final rows = sqlite.select(call.arguments['sql'] as String);
          return rows.map((row) => Map<String, Object?>.of(row)).toList();
        case 'closeDatabase':
          return null;
        default:
          throw StateError('Unexpected platform method: ${call.method}');
      }
    });

    await database.withDatabase((_) {});
  });

  test('creates exactly eight tables with the agreed columns and keys', () {
    const columnsByTable = {
      'players': [
        'id',
        'nickname',
        'email',
        'avatar_id',
        'is_guest',
        'total_score',
        'games_played',
        'correct_answers',
        'total_answers',
        'current_streak_days',
        'best_streak_days',
        'updated_at',
      ],
      'categories': ['id', 'name', 'fetched_at'],
      'cached_questions': [
        'id',
        'category_id',
        'difficulty',
        'text',
        'correct_answer',
        'incorrect_answers',
        'used',
        'fetched_at',
      ],
      'question_packs': [
        'id',
        'owner_id',
        'title',
        'description',
        'author_name',
        'is_shared',
        'updated_at',
      ],
      'pack_questions': [
        'id',
        'pack_id',
        'position',
        'text',
        'options',
        'correct_index',
      ],
      'matches': [
        'id',
        'player_id',
        'mode',
        'category',
        'difficulty',
        'played_at',
        'total_score',
        'player_scores',
      ],
      'match_answers': [
        'id',
        'match_id',
        'position',
        'question',
        'chosen_answer',
        'is_correct',
        'time_taken_ms',
        'points',
        'skipped',
      ],
      'pending_scores': [
        'id',
        'match_id',
        'player_id',
        'score',
        'week_id',
        'challenge_id',
        'created_at',
        'attempts',
      ],
    };

    final tables = sqlite.select(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    );
    expect(
      tables.map((row) => row['name']),
      unorderedEquals(columnsByTable.keys),
    );
    expect(sqlite.select('PRAGMA user_version').single['user_version'], 1);
    for (final entry in columnsByTable.entries) {
      final columns = sqlite.select('PRAGMA table_info(${entry.key})');
      expect(columns.map((row) => row['name']), entry.value, reason: entry.key);
      expect(
        columns.singleWhere((row) => row['pk'] == 1)['name'],
        'id',
        reason: entry.key,
      );
    }
  });

  test('enforces all foreign keys', () {
    expect(sqlite.select('PRAGMA foreign_keys').single['foreign_keys'], 1);

    final orphanInserts = <(String, List<Object>)>[
      (_insertCachedQuestion, [9]),
      (_insertPackQuestion, ['missing']),
      (_insertMatch, ['missing']),
      (_insertAnswer, ['missing']),
      (_insertScore, ['score', 'missing']),
    ];
    for (final (sql, args) in orphanInserts) {
      expect(
        () => sqlite.execute(sql, args),
        throwsA(
          isA<SqliteException>().having(
            (error) => error.message,
            'message',
            contains('FOREIGN KEY constraint failed'),
          ),
        ),
      );
    }
  });

  test('cascades deletion from packs and matches to their child rows', () {
    sqlite.execute(_insertPack);
    sqlite.execute(_insertPackQuestion, ['pack']);
    sqlite.execute(_insertPlayer);
    sqlite.execute(_insertMatch, ['player']);
    sqlite.execute(_insertAnswer, ['match']);

    sqlite.execute("DELETE FROM question_packs WHERE id = 'pack'");
    sqlite.execute("DELETE FROM matches WHERE id = 'match'");

    expect(sqlite.select('SELECT id FROM pack_questions'), isEmpty);
    expect(sqlite.select('SELECT id FROM match_answers'), isEmpty);
    expect(sqlite.select('SELECT id FROM players').single['id'], 'player');
  });

  test('allows only one pending score for each match', () {
    sqlite.execute(_insertPlayer);
    sqlite.execute(_insertMatch, ['player']);
    sqlite.execute(_insertScore, ['first', 'match']);

    expect(
      () => sqlite.execute(_insertScore, ['second', 'match']),
      throwsA(
        isA<SqliteException>().having(
          (error) => error.message,
          'message',
          contains('pending_scores.match_id'),
        ),
      ),
    );
    expect(
      sqlite.select('SELECT id FROM pending_scores').single['id'],
      'first',
    );
  });

  test('creates the required indexes in column order', () {
    const indexes = {
      'idx_cached_questions_category_difficulty_used': [
        'category_id',
        'difficulty',
        'used',
      ],
      'idx_question_packs_owner': ['owner_id'],
      'idx_pack_questions_pack_position': ['pack_id', 'position'],
      'idx_matches_player_played_at': ['player_id', 'played_at'],
      'idx_match_answers_match': ['match_id'],
    };
    for (final entry in indexes.entries) {
      final columns = sqlite.select('PRAGMA index_info(${entry.key})');
      expect(columns.map((row) => row['name']), entry.value, reason: entry.key);
    }
  });

  test('applies defaults for model fields and stored flags and counters', () {
    sqlite.execute(_insertPlayer);
    sqlite.execute(_insertPack);
    sqlite.execute(_insertMatch, ['player']);
    sqlite.execute(_insertAnswer, ['match']);
    sqlite.execute(_insertScore, ['score', 'match']);
    sqlite.execute("INSERT INTO categories VALUES (9, 'Trivia', 1000)");
    sqlite.execute(_insertCachedQuestion, [9]);

    expect(
      sqlite
          .select('''
        SELECT email, avatar_id, is_guest, total_score, games_played,
          correct_answers, total_answers, current_streak_days, best_streak_days
        FROM players
      ''')
          .single
          .values,
      [null, null, 0, 0, 0, 0, 0, 0, 0],
    );
    expect(
      sqlite.select('SELECT used FROM cached_questions').single['used'],
      0,
    );
    expect(
      sqlite
          .select('SELECT description, is_shared FROM question_packs')
          .single
          .values,
      ['', 0],
    );
    expect(
      sqlite
          .select('SELECT player_scores FROM matches')
          .single['player_scores'],
      '[]',
    );
    expect(
      sqlite
          .select('SELECT chosen_answer, skipped FROM match_answers')
          .single
          .values,
      [null, 0],
    );
    expect(
      sqlite
          .select('SELECT challenge_id, attempts FROM pending_scores')
          .single
          .values,
      [null, 0],
    );
  });
}
