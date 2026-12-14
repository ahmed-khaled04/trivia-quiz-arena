import 'dart:async';
import 'dart:ui' show AppLifecycleState;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/local/database_lifecycle.dart';
import 'package:quiz_arena/data/sync/connectivity_service.dart';

import '../local/in_memory_app_database.dart';

const _offline = [ConnectivityResult.none];
const _wifi = [ConnectivityResult.wifi];

class _FakeConnectivity implements Connectivity {
  List<ConnectivityResult> snapshot = _offline;
  Future<List<ConnectivityResult>> Function()? checkOverride;
  int checks = 0;
  int cancellations = 0;
  late final changes = StreamController<List<ConnectivityResult>>.broadcast(
    onCancel: () => cancellations++,
  );

  @override
  Future<List<ConnectivityResult>> checkConnectivity() {
    checks++;
    return checkOverride?.call() ?? Future.value(snapshot);
  }

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged => changes.stream;
}

Future<void> _flushEvents() => Future<void>.delayed(Duration.zero);

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late _FakeConnectivity connectivity;
  late int onlineEvents;

  Future<void> sendLifecycle(AppLifecycleState state) async {
    await binding.defaultBinaryMessenger.handlePlatformMessage(
      SystemChannels.lifecycle.name,
      const StringCodec().encodeMessage(state.toString()),
      null,
    );
  }

  ConnectivityService start() {
    final service = ConnectivityService(connectivity: connectivity);
    service.onOnline.listen((_) => onlineEvents++);
    addTearDown(service.dispose);
    return service;
  }

  setUp(() async {
    await sendLifecycle(AppLifecycleState.resumed);
    connectivity = _FakeConnectivity();
    onlineEvents = 0;
    addTearDown(connectivity.changes.close);
  });

  test('starts online without reporting a reconnect', () async {
    connectivity.snapshot = _wifi;
    final service = start();
    await service.initialized;
    await _flushEvents();

    expect(service.isOnline, isTrue);
    expect(onlineEvents, 0);
  });

  test('starts offline when there are no available interfaces', () async {
    final service = start();
    await service.initialized;
    await _flushEvents();

    expect(service.isOnline, isFalse);
    expect(onlineEvents, 0);
  });

  test('reports an offline-to-online transition', () async {
    final service = start();
    await service.initialized;
    final observed = <bool>[];
    service.addListener(() => observed.add(service.isOnline));

    connectivity.changes.add([ConnectivityResult.mobile]);
    await _flushEvents();

    expect(service.isOnline, isTrue);
    expect(observed, [true]);
    expect(onlineEvents, 1);
  });

  test(
    'updates observers when going offline without emitting onOnline',
    () async {
      connectivity.snapshot = _wifi;
      final service = start();
      await service.initialized;
      final observed = <bool>[];
      service.addListener(() => observed.add(service.isOnline));

      connectivity.changes.add(_offline);
      await _flushEvents();

      expect(service.isOnline, isFalse);
      expect(observed, [false]);
      expect(onlineEvents, 0);
    },
  );

  test(
    'deduplicates repeated results and changes of active interface',
    () async {
      final service = start();
      await service.initialized;
      final observed = <bool>[];
      service.addListener(() => observed.add(service.isOnline));

      connectivity.changes
        ..add(_offline)
        ..add(_wifi)
        ..add(_wifi)
        ..add([ConnectivityResult.ethernet])
        ..add(_offline)
        ..add(_offline)
        ..add(_wifi);
      await _flushEvents();

      expect(observed, [true, false, true]);
      expect(onlineEvents, 2);
    },
  );

  test('any available interface keeps the app online', () async {
    connectivity.snapshot = [
      ConnectivityResult.wifi,
      ConnectivityResult.mobile,
    ];
    final service = start();
    await service.initialized;
    expect(service.isOnline, isTrue);

    connectivity.changes.add([
      ConnectivityResult.bluetooth,
      ConnectivityResult.none,
    ]);
    await _flushEvents();
    expect(service.isOnline, isTrue);
    expect(onlineEvents, 0);

    connectivity.changes.add([]);
    await _flushEvents();
    expect(service.isOnline, isFalse);

    connectivity.changes.add([
      ConnectivityResult.vpn,
      ConnectivityResult.other,
    ]);
    await _flushEvents();
    expect(service.isOnline, isTrue);
    expect(onlineEvents, 1);
  });

  test(
    'defaults to offline after an initial check error and recovers',
    () async {
      connectivity.checkOverride = () async => throw StateError('check failed');
      final service = start();
      await service.initialized;

      expect(service.isOnline, isFalse);
      expect(onlineEvents, 0);
      connectivity.changes.add(_wifi);
      await _flushEvents();

      expect(service.isOnline, isTrue);
      expect(onlineEvents, 1);
    },
  );

  test(
    'keeps known availability through stream and resume check errors',
    () async {
      connectivity.snapshot = _wifi;
      final service = start();
      await service.initialized;

      connectivity.changes.addError(StateError('stream failed'));
      connectivity.checkOverride = () => throw StateError('check failed');
      await sendLifecycle(AppLifecycleState.paused);
      await sendLifecycle(AppLifecycleState.resumed);
      await _flushEvents();

      expect(service.isOnline, isTrue);
      expect(onlineEvents, 0);

      connectivity.changes
        ..add(_offline)
        ..add(_wifi);
      await _flushEvents();
      expect(onlineEvents, 1);
    },
  );

  test(
    'rechecks network changes missed in the background on each resume',
    () async {
      final service = start();
      await service.initialized;

      await sendLifecycle(AppLifecycleState.paused);
      connectivity.snapshot = _wifi;
      await sendLifecycle(AppLifecycleState.resumed);
      await _flushEvents();
      expect(service.isOnline, isTrue);
      expect(onlineEvents, 1);

      await sendLifecycle(AppLifecycleState.paused);
      connectivity.snapshot = _offline;
      await sendLifecycle(AppLifecycleState.resumed);
      await _flushEvents();
      expect(service.isOnline, isFalse);
      expect(onlineEvents, 1);
      expect(connectivity.checks, 3);
    },
  );

  test(
    'withholds background events while database access is suspended',
    () async {
      final fixture = setUpInMemoryDatabase();
      final lifecycle = DatabaseLifecycle(fixture.database);
      addTearDown(lifecycle.dispose);
      final service = start();
      await service.initialized;

      final databaseAccess = service.onOnline.asyncMap(
        (_) => fixture.database.withDatabase((_) => true),
      );
      final accessOnResume = expectLater(databaseAccess, emits(true));

      await sendLifecycle(AppLifecycleState.paused);
      connectivity.changes.add(_wifi);
      await _flushEvents();
      expect(onlineEvents, 0);
      await expectLater(
        fixture.database.withDatabase((_) => true),
        throwsStateError,
      );

      connectivity.snapshot = _wifi;
      await sendLifecycle(AppLifecycleState.resumed);
      await _flushEvents();
      expect(onlineEvents, 1);
      await accessOnResume;
    },
  );

  test(
    'a newer stream event takes precedence over a pending snapshot',
    () async {
      final snapshot = Completer<List<ConnectivityResult>>();
      connectivity.checkOverride = () => snapshot.future;
      final service = start();

      connectivity.changes.add(_wifi);
      await _flushEvents();
      snapshot.complete(_offline);
      await service.initialized;

      expect(service.isOnline, isTrue);
      expect(onlineEvents, 0);
    },
  );

  test(
    'disposal cancels the subscription, closes the stream and stops checks',
    () async {
      final snapshot = Completer<List<ConnectivityResult>>();
      connectivity.checkOverride = () => snapshot.future;
      final service = ConnectivityService(connectivity: connectivity);
      final closed = expectLater(service.onOnline, emitsDone);

      service.dispose();
      snapshot.complete(_wifi);
      await service.initialized;
      await sendLifecycle(AppLifecycleState.paused);
      await sendLifecycle(AppLifecycleState.resumed);

      await closed;
      expect(service.isOnline, isFalse);
      expect(connectivity.cancellations, 1);
      expect(connectivity.changes.hasListener, isFalse);
      expect(connectivity.checks, 1);
    },
  );
}
