import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:quiz_arena/data/local/app_database.dart';
import 'package:quiz_arena/data/local/database_key.dart';
import 'package:sqflite_sqlcipher/sqflite.dart' as sqlcipher;

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const sqlcipherChannel = MethodChannel('com.davidmartos96.sqflite_sqlcipher');
  const storageChannel = MethodChannel(
    'plugins.it_nomads.com/flutter_secure_storage',
  );
  const foreignKeysPragma = 'PRAGMA foreign_keys = ON';
  final validKey = 'a' * 64;

  late Directory directory;
  late AppDatabase database;
  late DatabaseKey key;
  late List<MethodCall> calls;
  late int openCount;
  late int version;
  late bool failConfiguration;
  late String? storedKey;
  late int reads;
  late int writes;
  late String? failingStorageMethod;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('quiz_arena_key_test_');
    await sqlcipher.databaseFactory.setDatabasesPath(directory.path);
    key = DatabaseKey();
    database = AppDatabase(key);
    calls = [];
    openCount = 0;
    version = 0;
    failConfiguration = false;
    storedKey = validKey;
    reads = 0;
    writes = 0;
    failingStorageMethod = null;

    final messenger = binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(storageChannel, (call) async {
      if (call.method == failingStorageMethod) {
        throw PlatformException(code: 'storage_failed');
      }
      switch (call.method) {
        case 'read':
          reads++;
          return storedKey;
        case 'write':
          writes++;
          storedKey = call.arguments['value'] as String;
          return null;
        default:
          throw StateError('Unexpected secure storage method: ${call.method}');
      }
    });

    messenger.setMockMethodCallHandler(sqlcipherChannel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'openDatabase':
          return {'id': ++openCount};
        case 'execute':
          final sql = call.arguments['sql'];
          if (sql == foreignKeysPragma && failConfiguration) {
            throw PlatformException(code: 'configuration_failed');
          }
          if (sql == 'PRAGMA user_version = 1') version = 1;
          return null;
        case 'query':
          expect(call.arguments['sql'], 'PRAGMA user_version');
          return [
            {'user_version': version},
          ];
        case 'closeDatabase':
          return null;
        default:
          throw StateError('Unexpected SQLCipher method: ${call.method}');
      }
    });

    addTearDown(() async {
      try {
        await database.close();
      } finally {
        messenger.setMockMethodCallHandler(sqlcipherChannel, null);
        messenger.setMockMethodCallHandler(storageChannel, null);
        await directory.delete(recursive: true);
      }
    });
  });

  test(
    'generates and stores a 256-bit key before opening a new database',
    () async {
      storedKey = null;

      await database.open();

      expect(storedKey, matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(writes, 1);
      final openCall = calls.singleWhere(
        (call) => call.method == 'openDatabase',
      );
      expect(openCall.arguments['password'], storedKey);
    },
  );

  test('a fresh key service reuses the generated key from storage', () async {
    storedKey = null;
    final firstKey = await key.getOrCreate(databaseExists: () async => false);

    final reopenedKey = await DatabaseKey().getOrCreate(
      databaseExists: () async => true,
    );

    expect(reopenedKey, firstKey);
    expect(reads, 2);
    expect(writes, 1);
  });

  test('concurrent key lookups provision exactly one key', () async {
    storedKey = null;
    final keys = await Future.wait([
      for (var index = 0; index < 5; index++)
        key.getOrCreate(databaseExists: () async => false),
    ]);

    expect(keys, everyElement(storedKey));
    expect(reads, 1);
    expect(writes, 1);
  });

  for (final method in ['read', 'write']) {
    test('secure storage $method failure prevents opening SQLCipher', () async {
      storedKey = null;
      failingStorageMethod = method;

      await expectLater(database.open(), throwsStateError);
      expect(calls, isEmpty);

      failingStorageMethod = null;
      await database.open();
      expect(openCount, 1);
      expect(writes, 1);
    });
  }

  for (final invalidKey in <String?>[null, 'malformed']) {
    final reason = invalidKey == null ? 'missing' : 'invalid';
    test('a $reason key leaves an existing database untouched', () async {
      final file = File(p.join(directory.path, 'quiz_arena.db'));
      await file.writeAsString('existing database');
      storedKey = invalidKey;

      await expectLater(database.open(), throwsStateError);

      expect(calls, isEmpty);
      expect(writes, 0);
      expect(await file.readAsString(), 'existing database');
    });
  }

  test(
    'shares a connection, forwards the stored key, and configures foreign keys',
    () async {
      final firstOpen = database.open();
      final secondOpen = database.open();
      expect(await secondOpen, same(await firstOpen));
      expect(openCount, 1);
      expect(reads, 1);
      expect(writes, 0);

      final openCall = calls.singleWhere(
        (call) => call.method == 'openDatabase',
      );
      expect(
        openCall.arguments['path'],
        p.join(directory.path, 'quiz_arena.db'),
      );
      expect(openCall.arguments['password'], validKey);
      expect(
        calls[calls.indexOf(openCall) + 1].arguments['sql'],
        foreignKeysPragma,
      );
      expect(version, 1);
    },
  );

  test('waits for a pending open before closing and can reopen', () async {
    final opening = database.open();
    final closing = database.close();
    final firstConnection = await opening;
    await closing;
    await database.close();

    expect(firstConnection.isOpen, isFalse);
    expect(calls.where((call) => call.method == 'closeDatabase'), hasLength(1));

    final reopened = await database.open();
    expect(reopened, isNot(same(firstConnection)));
    expect(openCount, 2);
    expect(writes, 0);
  });

  test('retries after configuration fails without replacing the key', () async {
    failConfiguration = true;
    await expectLater(database.open(), throwsA(isA<PlatformException>()));
    expect(calls.where((call) => call.method == 'closeDatabase'), hasLength(1));
    expect(version, 0);

    failConfiguration = false;
    final reopened = await database.open();
    expect(reopened.isOpen, isTrue);
    expect(openCount, 2);
    expect(version, 1);
    expect(storedKey, validKey);
    expect(writes, 0);
  });
}
