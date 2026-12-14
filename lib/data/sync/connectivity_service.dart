import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';

/// Tracks network availability. Network requests still need their own error
/// handling, since an available interface can lack internet access.
class ConnectivityService extends ChangeNotifier with WidgetsBindingObserver {
  ConnectivityService({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity() {
    final state = _binding.lifecycleState;
    _suspended =
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached;
    _binding.addObserver(this);
    _listen();
    initialized = _latestCheck = _refresh();
  }

  final Connectivity _connectivity;
  final WidgetsBinding _binding = WidgetsBinding.instance;
  final _onlineEvents = StreamController<void>.broadcast();
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool? _lastKnownOnline;
  bool _initialCheckFailed = false;
  bool _suspended = false;
  bool _disposed = false;
  int _revision = 0;
  late Future<void> _latestCheck;

  /// Completes after the startup check. If suspended at startup, the first
  /// check runs on resume.
  late final Future<void> initialized;

  /// The startup or resume check currently in progress or last completed.
  Future<void> get latestCheck => _latestCheck;

  /// The last known availability, defaulting to offline before any result.
  bool get isOnline => _lastKnownOnline ?? false;

  /// True once a connectivity result confirms that no interface is available.
  bool get isOffline => _lastKnownOnline == false;

  /// Emits on an offline-to-online transition while the app is active.
  /// A successful initial sample only establishes the state.
  Stream<void> get onOnline => _onlineEvents.stream;

  void _listen() {
    if (_subscription != null) return;
    try {
      _subscription = _connectivity.onConnectivityChanged.listen(
        (results) {
          if (_suspended || _disposed) return;
          _revision++;
          _update(_hasNetwork(results));
        },
        onError: (Object _, StackTrace _) {
          // A plugin error says nothing about network availability.
        },
        onDone: () => _subscription = null,
      );
    } catch (_) {
      // A snapshot can still succeed. Retry the subscription on resume.
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_disposed) return;
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        _suspended = true;
      case AppLifecycleState.resumed:
        _suspended = false;
        _listen();
        _latestCheck = _refresh();
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        break;
    }
  }

  Future<void> _refresh() async {
    if (_suspended || _disposed) return;
    final revision = ++_revision;
    bool? online;
    try {
      online = _hasNetwork(await _connectivity.checkConnectivity());
    } catch (_) {
      // Keep the last known state when a check fails.
    }

    // A newer observation or check takes precedence over this snapshot.
    if (_suspended || _disposed || revision != _revision) return;
    if (online == null) {
      _initialCheckFailed = _lastKnownOnline == null;
      return;
    }
    _update(online);
  }

  static bool _hasNetwork(List<ConnectivityResult> results) =>
      results.any((result) => result != ConnectivityResult.none);

  void _update(bool online) {
    final previous = _lastKnownOnline;
    if (previous == online) return;
    _lastKnownOnline = online;
    if (online && (previous == false || _initialCheckFailed)) {
      _onlineEvents.add(null);
    }
    _initialCheckFailed = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _binding.removeObserver(this);
    unawaited(_cancelSubscription());
    unawaited(_onlineEvents.close());
    super.dispose();
  }

  Future<void> _cancelSubscription() async {
    try {
      await _subscription?.cancel();
    } catch (_) {
      // A platform cleanup failure cannot be recovered during disposal.
    }
  }
}
