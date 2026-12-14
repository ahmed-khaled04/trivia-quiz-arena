import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class DatabaseKey {
  DatabaseKey([
    this._storage = const FlutterSecureStorage(
      aOptions: AndroidOptions(resetOnError: false),
      mOptions: MacOsOptions(usesDataProtectionKeychain: false),
    ),
  ]);

  static const _storageKey = 'quiz_arena.database_key';
  static final _keyFormat = RegExp(r'^[0-9a-f]{64}$');

  final FlutterSecureStorage _storage;
  Future<String>? _initialization;

  /// Returns the stored key or provisions one before the database first opens.
  Future<String> getOrCreate({
    required Future<bool> Function() databaseExists,
  }) => _initialization ??= _readOrCreate(databaseExists).whenComplete(() {
    _initialization = null;
  });

  Future<String> _readOrCreate(Future<bool> Function() databaseExists) async {
    final String? storedKey;
    try {
      storedKey = await _storage.read(key: _storageKey);
    } catch (_) {
      throw StateError('Unable to read the database key from secure storage.');
    }
    if (storedKey != null) {
      if (storedKey.length != 64 || !_keyFormat.hasMatch(storedKey)) {
        throw StateError('The stored database key is invalid.');
      }
      return storedKey;
    }

    if (await databaseExists()) {
      throw StateError('The key for the existing database is missing.');
    }

    final random = Random.secure();
    final newKey = List.generate(
      32,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    try {
      await _storage.write(key: _storageKey, value: newKey);
    } catch (_) {
      throw StateError('Unable to save the database key in secure storage.');
    }
    return newKey;
  }
}
