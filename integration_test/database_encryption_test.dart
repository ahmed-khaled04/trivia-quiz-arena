import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:quiz_arena/data/local/app_database.dart';
import 'package:quiz_arena/data/local/database_key.dart';
import 'package:quiz_arena/data/local/database_lifecycle.dart';
import 'package:sqflite_sqlcipher/sqflite.dart' as sqlcipher;
import 'package:sqlite3/sqlite3.dart' as sqlite;

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const verifyLifecycle = bool.fromEnvironment('VERIFY_DATABASE_BACKGROUNDING');

  testWidgets('stores data in a database only the saved key can open', (
    _,
  ) async {
    final directory = await Directory.systemTemp.createTemp('quiz_cipher_');
    final originalPath = await sqlcipher.getDatabasesPath();
    final storage = FlutterSecureStorage(
      aOptions: AndroidOptions(
        resetOnError: false,
        storageNamespace: p.basename(directory.path),
      ),
    );
    var database = AppDatabase(DatabaseKey(storage));
    DatabaseLifecycle? lifecycle;

    addTearDown(() async {
      try {
        lifecycle?.dispose();
        await database.close();
        await storage.deleteAll();
      } finally {
        await sqlcipher.databaseFactory.setDatabasesPath(originalPath);
        await directory.delete(recursive: true);
      }
    });
    await sqlcipher.databaseFactory.setDatabasesPath(directory.path);

    final previous = await database.withDatabase((connection) async {
      await connection.insert('categories', {
        'id': 9,
        'name': 'Encrypted trivia',
        'fetched_at': 1000,
      });
      return connection;
    });
    final path = previous.path;

    if (verifyLifecycle) {
      lifecycle = DatabaseLifecycle(database);
      // The host sends Android Home and launches the same activity on these
      // markers, so the observer receives real lifecycle notifications.
      debugPrint('QUIZ_DATABASE_READY_FOR_HOME');
      await _waitUntil(
        () =>
            binding.lifecycleState == AppLifecycleState.paused &&
            !previous.isOpen,
        'the Android activity to pause and close the database',
      );
      await expectLater(database.withDatabase((_) {}), throwsStateError);
      debugPrint('QUIZ_DATABASE_CLOSED_IN_BACKGROUND');
      await _waitUntil(
        () => binding.lifecycleState == AppLifecycleState.resumed,
        'the Android activity to resume',
      );
    } else {
      await database.close();
      database = AppDatabase(DatabaseKey(storage));
    }

    await database.withDatabase((reopened) async {
      expect(reopened, isNot(same(previous)));
      final rows = await reopened.query(
        'categories',
        where: 'id = ?',
        whereArgs: [9],
      );
      expect(rows.single['name'], 'Encrypted trivia');
    });
    await database.close();

    await expectLater(() async {
      final wrongKey = await sqlcipher.openDatabase(
        path,
        password: 'incorrect-test-password',
        readOnly: true,
        singleInstance: false,
      );
      try {
        await wrongKey.query('categories');
      } finally {
        await wrongKey.close();
      }
    }, throwsA(isA<sqlcipher.DatabaseException>()));

    expect(() {
      final unencrypted = sqlite.sqlite3.open(
        path,
        mode: sqlite.OpenMode.readOnly,
      );
      try {
        unencrypted.select('SELECT name FROM categories');
      } finally {
        unencrypted.close();
      }
    }, throwsA(isA<sqlite.SqliteException>()));
  }, skip: !Platform.isAndroid);
}

Future<void> _waitUntil(bool Function() condition, String description) async {
  final timer = Stopwatch()..start();
  while (!condition()) {
    if (timer.elapsed >= const Duration(seconds: 20)) {
      throw TimeoutException('Timed out waiting for $description.');
    }
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
}
