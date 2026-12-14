import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:quiz_arena/data/local/app_database.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.davidmartos96.sqflite_sqlcipher');
  const directory = '/test/databases';
  const password = 'test-password';
  const foreignKeysPragma = 'PRAGMA foreign_keys = ON';

  late AppDatabase database;
  late List<MethodCall> calls;
  late int openCount;
  late int version;
  late bool failConfiguration;

  setUp(() {
    database = AppDatabase();
    calls = [];
    openCount = 0;
    version = 0;
    failConfiguration = false;

    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      calls.add(call);
      switch (call.method) {
        case 'getDatabasesPath':
          return directory;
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
          throw StateError('Unexpected platform method: ${call.method}');
      }
    });

    addTearDown(() async {
      try {
        await database.close();
      } finally {
        binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
      }
    });
  });

  test('requires a password before contacting the plugin', () async {
    await expectLater(database.open(password: ''), throwsArgumentError);
    expect(calls, isEmpty);
  });

  test(
    'opens once and configures foreign keys before schema version',
    () async {
      final firstOpen = database.open(password: password);
      final secondOpen = database.open(password: password);
      expect(await secondOpen, same(await firstOpen));
      expect(openCount, 1);

      final openCall = calls.singleWhere(
        (call) => call.method == 'openDatabase',
      );
      expect(openCall.arguments['path'], p.join(directory, 'quiz_arena.db'));
      expect(openCall.arguments['password'], password);
      expect(
        calls[calls.indexOf(openCall) + 1].arguments['sql'],
        foreignKeysPragma,
      );
      expect(version, 1);
    },
  );

  test('waits for a pending open before closing and can reopen', () async {
    final opening = database.open(password: password);
    final closing = database.close();
    final firstConnection = await opening;
    await closing;
    await database.close();

    expect(firstConnection.isOpen, isFalse);
    expect(calls.where((call) => call.method == 'closeDatabase'), hasLength(1));

    final reopened = await database.open(password: password);
    expect(reopened, isNot(same(firstConnection)));
    expect(openCount, 2);
  });

  test(
    'retries after configuration fails without keeping the handle',
    () async {
      failConfiguration = true;
      await expectLater(
        database.open(password: password),
        throwsA(isA<PlatformException>()),
      );
      expect(
        calls.where((call) => call.method == 'closeDatabase'),
        hasLength(1),
      );
      expect(version, 0);

      failConfiguration = false;
      final reopened = await database.open(password: password);
      expect(reopened.isOpen, isTrue);
      expect(openCount, 2);
      expect(version, 1);
    },
  );
}
