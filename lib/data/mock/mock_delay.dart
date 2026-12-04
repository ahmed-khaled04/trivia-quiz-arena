import 'dart:math';

final _random = Random();

/// Waits 300-600 ms so screens can show loading states.
Future<void> simulateNetworkDelay() =>
    Future<void>.delayed(Duration(milliseconds: 300 + _random.nextInt(301)));
