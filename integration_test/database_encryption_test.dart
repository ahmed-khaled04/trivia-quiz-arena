import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:quiz_arena/data/local/app_database.dart';
import 'package:quiz_arena/data/local/database_key.dart';
import 'package:sqflite_sqlcipher/sqflite.dart' as sqlcipher;
import 'package:sqlite3/sqlite3.dart' as sqlite;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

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

    addTearDown(() async {
      try {
        await database.close();
        await storage.deleteAll();
      } finally {
        await sqlcipher.databaseFactory.setDatabasesPath(originalPath);
        await directory.delete(recursive: true);
      }
    });
    await sqlcipher.databaseFactory.setDatabasesPath(directory.path);

    final connection = await database.open();
    await connection.insert('categories', {
      'id': 9,
      'name': 'Encrypted trivia',
      'fetched_at': 1000,
    });
    final path = connection.path;
    await database.close();

    database = AppDatabase(DatabaseKey(storage));
    final reopened = await database.open();
    final rows = await reopened.query(
      'categories',
      where: 'id = ?',
      whereArgs: [9],
    );
    expect(rows.single['name'], 'Encrypted trivia');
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
