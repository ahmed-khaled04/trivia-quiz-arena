import 'package:path/path.dart' as p;
import 'package:sqflite_sqlcipher/sqflite.dart' as sqlcipher;

class AppDatabase {
  static const _name = 'quiz_arena.db';
  static const _version = 1;

  sqlcipher.Database? _database;
  Future<void> _pendingOperation = Future<void>.value();

  /// Opens the database with the caller's SQLCipher password.
  ///
  /// The connection is shared until [close]. Use the same password for each
  /// call while the database is open.
  Future<sqlcipher.Database> open({required String password}) {
    if (password.isEmpty) {
      return Future.error(ArgumentError('A database password is required.'));
    }

    return _serialize(() async {
      final database = _database;
      if (database != null && database.isOpen) return database;

      final directory = await sqlcipher.getDatabasesPath();
      final opened = await sqlcipher.openDatabase(
        p.join(directory, _name),
        version: _version,
        password: password,
        singleInstance: false,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      );
      _database = opened;
      return opened;
    });
  }

  Future<void> close() => _serialize(() async {
    await _database?.close();
    _database = null;
  });

  // Queue open and close together so a close waits for any pending open.
  Future<T> _serialize<T>(Future<T> Function() operation) {
    final result = _pendingOperation.then((_) => operation());
    // The caller receives the error; later operations can still retry.
    _pendingOperation = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }
}
