import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/local/app_database.dart';
import 'package:quiz_arena/data/local/database_key.dart';
import 'package:sqlite3/sqlite3.dart';

/// Runs AppDatabase through its real Dart driver using SQLite on the host.
({AppDatabase database, Database sqlite}) setUpInMemoryDatabase() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const channel = MethodChannel('com.davidmartos96.sqflite_sqlcipher');
  final sqlite = sqlite3.openInMemory()..execute('PRAGMA foreign_keys = OFF');
  FlutterSecureStorage.setMockInitialValues({
    'quiz_arena.database_key': 'a' * 64,
  });
  final database = AppDatabase(DatabaseKey());

  void execute(Map<Object?, Object?> statement) {
    sqlite.execute(
      statement['sql'] as String,
      statement['arguments'] as List<Object?>? ?? const [],
    );
  }

  addTearDown(() async {
    try {
      await database.close();
    } finally {
      messenger.setMockMethodCallHandler(channel, null);
      sqlite.close();
    }
  });

  messenger.setMockMethodCallHandler(channel, (call) async {
    try {
      switch (call.method) {
        case 'getDatabasesPath':
          return '/test/databases';
        case 'openDatabase':
          return {'id': 1};
        case 'execute':
          execute(call.arguments as Map<Object?, Object?>);
          return null;
        case 'batch':
          for (final statement in call.arguments['operations'] as List) {
            if (statement['method'] != 'execute') {
              throw StateError('Expected an execute statement in the batch.');
            }
            execute(statement as Map<Object?, Object?>);
          }
          return null;
        case 'update':
        case 'delete':
          execute(call.arguments as Map<Object?, Object?>);
          return sqlite.updatedRows;
        case 'query':
          final rows = sqlite.select(
            call.arguments['sql'] as String,
            call.arguments['arguments'] as List<Object?>? ?? const [],
          );
          return rows.map((row) => Map<String, Object?>.of(row)).toList();
        case 'closeDatabase':
          return null;
        default:
          throw StateError('Unexpected platform method: ${call.method}');
      }
    } on SqliteException catch (error) {
      throw PlatformException(code: 'sqlite_error', message: error.message);
    }
  });

  return (database: database, sqlite: sqlite);
}
