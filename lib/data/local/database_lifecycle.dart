import 'dart:async';

import 'package:flutter/widgets.dart';

import 'app_database.dart';

class DatabaseLifecycle with WidgetsBindingObserver {
  DatabaseLifecycle(this._database) {
    _binding.addObserver(this);
    final state = _binding.lifecycleState;
    if (state != null) didChangeAppLifecycleState(state);
  }

  final AppDatabase _database;
  final WidgetsBinding _binding = WidgetsBinding.instance;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        unawaited(_suspend());
      case AppLifecycleState.resumed:
        _database.resume();
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        break;
    }
  }

  void dispose() {
    if (_binding.removeObserver(this)) unawaited(_suspend());
  }

  Future<void> _suspend() async {
    try {
      await _database.suspend();
    } catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          context: ErrorDescription('while closing the local database'),
        ),
      );
    }
  }
}
