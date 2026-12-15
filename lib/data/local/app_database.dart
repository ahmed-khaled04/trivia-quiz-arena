import 'dart:async';

import 'package:path/path.dart' as p;
import 'package:sqflite_sqlcipher/sqflite.dart' as sqlcipher;

import 'database_key.dart';

class AppDatabase {
  AppDatabase(this._key);

  static const _name = 'quiz_arena.db';
  static const _version = 2;

  final DatabaseKey _key;
  sqlcipher.Database? _database;
  Future<void> _pendingOperation = Future<void>.value();
  Object? _accessToken = Object();

  /// Runs an operation on the shared connection, opening it on demand.
  ///
  /// Await all database work inside [operation]. The connection is valid for
  /// that callback only. Use its transaction API for multi-statement work.
  Future<T> withDatabase<T>(
    FutureOr<T> Function(sqlcipher.Database) operation,
  ) {
    final token = _accessToken;
    if (token == null) {
      return Future.error(StateError('Database access is suspended.'));
    }
    return _serialize(() async {
      _checkAccess(token);
      final database = await _open(token);
      _checkAccess(token);
      return operation(database);
    });
  }

  /// Stops admitting work immediately and waits for active work before closing.
  Future<void> suspend() {
    _accessToken = null;
    return close();
  }

  /// Allows access again. The next operation waits for any pending close.
  void resume() {
    _accessToken ??= Object();
  }

  Future<void> close() => _serialize(() async {
    await _database?.close();
    _database = null;
  });

  void _checkAccess(Object token) {
    if (!identical(token, _accessToken)) {
      throw StateError('Database access was interrupted by suspension.');
    }
  }

  Future<sqlcipher.Database> _open(Object token) async {
    final database = _database;
    if (database != null && database.isOpen) return database;

    final path = p.join(await sqlcipher.getDatabasesPath(), _name);
    final password = await _key.getOrCreate(
      databaseExists: () => sqlcipher.databaseExists(path),
    );
    _checkAccess(token);
    final opened = await sqlcipher.openDatabase(
      path,
      version: _version,
      password: password,
      singleInstance: false,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _createSchema,
      onUpgrade: _upgradeSchema,
    );
    _database = opened;
    return opened;
  }

  static Future<void> _createSchema(sqlcipher.Database db, int version) async {
    // Timestamps are stored as milliseconds since the Unix epoch.
    const statements = [
      '''
      CREATE TABLE players (
        id TEXT NOT NULL PRIMARY KEY,
        nickname TEXT NOT NULL,
        email TEXT,
        avatar_id TEXT,
        is_guest INTEGER NOT NULL DEFAULT 0 CHECK (is_guest IN (0, 1)),
        total_score INTEGER NOT NULL DEFAULT 0 CHECK (total_score >= 0),
        games_played INTEGER NOT NULL DEFAULT 0 CHECK (games_played >= 0),
        correct_answers INTEGER NOT NULL DEFAULT 0 CHECK (correct_answers >= 0),
        total_answers INTEGER NOT NULL DEFAULT 0 CHECK (total_answers >= 0),
        current_streak_days INTEGER NOT NULL DEFAULT 0 CHECK (current_streak_days >= 0),
        best_streak_days INTEGER NOT NULL DEFAULT 0 CHECK (best_streak_days >= 0),
        updated_at INTEGER NOT NULL
      )
      ''',
      '''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        fetched_at INTEGER NOT NULL
      )
      ''',
      '''
      CREATE TABLE cached_questions (
        id TEXT NOT NULL PRIMARY KEY,
        category_id INTEGER NOT NULL REFERENCES categories(id),
        difficulty TEXT NOT NULL,
        text TEXT NOT NULL,
        correct_answer TEXT NOT NULL,
        incorrect_answers TEXT NOT NULL,
        used INTEGER NOT NULL DEFAULT 0 CHECK (used IN (0, 1)),
        fetched_at INTEGER NOT NULL
      )
      ''',
      '''
      CREATE INDEX idx_cached_questions_category_difficulty_used
      ON cached_questions (category_id, difficulty, used)
      ''',
      '''
      CREATE TABLE question_packs (
        id TEXT NOT NULL PRIMARY KEY,
        owner_id TEXT NOT NULL,
        title TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        author_name TEXT NOT NULL,
        is_shared INTEGER NOT NULL DEFAULT 0 CHECK (is_shared IN (0, 1)),
        updated_at INTEGER NOT NULL
      )
      ''',
      '''
      CREATE INDEX idx_question_packs_owner ON question_packs (owner_id)
      ''',
      '''
      CREATE TABLE pack_questions (
        id TEXT NOT NULL PRIMARY KEY,
        pack_id TEXT NOT NULL REFERENCES question_packs(id) ON DELETE CASCADE,
        position INTEGER NOT NULL CHECK (position >= 0),
        text TEXT NOT NULL,
        options TEXT NOT NULL,
        correct_index INTEGER NOT NULL CHECK (correct_index BETWEEN 0 AND 3)
      )
      ''',
      '''
      CREATE INDEX idx_pack_questions_pack_position
      ON pack_questions (pack_id, position)
      ''',
      '''
      CREATE TABLE matches (
        id TEXT NOT NULL PRIMARY KEY,
        player_id TEXT NOT NULL REFERENCES players(id),
        mode TEXT NOT NULL,
        category TEXT NOT NULL,
        difficulty TEXT NOT NULL,
        played_at INTEGER NOT NULL,
        total_score INTEGER NOT NULL CHECK (total_score >= 0),
        player_scores TEXT NOT NULL DEFAULT '[]'
      )
      ''',
      '''
      CREATE INDEX idx_matches_player_played_at ON matches (player_id, played_at)
      ''',
      '''
      CREATE TABLE match_answers (
        id INTEGER PRIMARY KEY,
        match_id TEXT NOT NULL REFERENCES matches(id) ON DELETE CASCADE,
        position INTEGER NOT NULL CHECK (position >= 0),
        question TEXT NOT NULL,
        chosen_answer TEXT,
        is_correct INTEGER NOT NULL CHECK (is_correct IN (0, 1)),
        time_taken_ms INTEGER NOT NULL CHECK (time_taken_ms >= 0),
        points INTEGER NOT NULL CHECK (points >= 0),
        skipped INTEGER NOT NULL DEFAULT 0 CHECK (skipped IN (0, 1))
      )
      ''',
      '''
      CREATE INDEX idx_match_answers_match ON match_answers (match_id)
      ''',
      '''
      CREATE TABLE pending_scores (
        id TEXT NOT NULL PRIMARY KEY,
        match_id TEXT NOT NULL UNIQUE REFERENCES matches(id),
        player_id TEXT NOT NULL,
        score INTEGER NOT NULL CHECK (score >= 0),
        week_id TEXT NOT NULL,
        challenge_id TEXT,
        created_at INTEGER NOT NULL,
        attempts INTEGER NOT NULL DEFAULT 0 CHECK (attempts >= 0)
      )
      ''',
    ];

    for (final statement in statements) {
      await db.execute(statement);
    }
    await _installPendingScoreOwnership(db);
  }

  // v1 rows remain intact, including any mismatches. Only valid rows are
  // eligible for sync, while triggers guard future ownership changes.
  static Future<void> _upgradeSchema(
    sqlcipher.Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) await _installPendingScoreOwnership(db);
  }

  static Future<void> _installPendingScoreOwnership(
    sqlcipher.Database db,
  ) async {
    for (final (suffix, event) in [
      ('insert', 'INSERT'),
      ('update', 'UPDATE OF match_id, player_id'),
    ]) {
      await db.execute('''
        CREATE TRIGGER pending_score_owner_$suffix
        BEFORE $event ON pending_scores
        WHEN EXISTS (
          SELECT 1 FROM matches WHERE id = NEW.match_id AND player_id <> NEW.player_id
        )
        BEGIN
          SELECT RAISE(ABORT, 'Pending score owner must match the match owner');
        END
        ''');
    }

    for (final (suffix, event) in [
      ('insert', 'INSERT'),
      ('update', 'UPDATE OF id, player_id'),
    ]) {
      await db.execute('''
        CREATE TRIGGER pending_score_match_owner_$suffix
        BEFORE $event ON matches
        WHEN EXISTS (
          SELECT 1 FROM pending_scores WHERE match_id = NEW.id AND player_id <> NEW.player_id
        )
        BEGIN
          SELECT RAISE(ABORT, 'Match owner must match the pending score owner');
        END
        ''');
    }
  }

  // Keep connection changes and database callbacks in the same queue.
  Future<T> _serialize<T>(Future<T> Function() operation) {
    final result = _pendingOperation.then((_) => operation());
    // The caller receives the error; later operations can still retry.
    _pendingOperation = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }
}
