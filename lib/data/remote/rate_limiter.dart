import 'dart:async';

import 'package:dio/dio.dart';

/// Spaces requests so the API's rate limit is respected.
///
/// Open Trivia DB allows about one request per 5 seconds per IP address.
/// [acquire] hands out turns one at a time: a caller returns only after at
/// least [minInterval] has passed since the previous caller started. The first
/// call never waits.
class RateLimiter {
  /// Creates a limiter. [now] and [delay] can be replaced in tests to fake time.
  RateLimiter({
    this.minInterval = const Duration(seconds: 5),
    DateTime Function()? now,
    Future<void> Function(Duration)? delay,
  }) : _now = now ?? DateTime.now,
       _delay = delay ?? Future<void>.delayed;

  /// Minimum time between the starts of two requests.
  final Duration minInterval;

  final DateTime Function() _now;
  final Future<void> Function(Duration) _delay;

  /// The end of the chain of callers; each caller waits for the one before.
  Future<void> _tail = Future<void>.value();
  DateTime? _lastStart;

  /// Completes when the caller may send its request.
  ///
  /// Callers are served one at a time, in call order. If [cancelToken] is
  /// cancelled by the time the wait ends, the request will never be sent, so
  /// it does not use up a turn: the next caller is not delayed because of it.
  Future<void> acquire({CancelToken? cancelToken}) {
    final previous = _tail;
    final done = Completer<void>();
    _tail = done.future;
    return () async {
      try {
        await previous;
        final last = _lastStart;
        if (last != null) {
          final wait = last.add(minInterval).difference(_now());
          if (wait > Duration.zero) await _delay(wait);
        }
        if (cancelToken?.isCancelled ?? false) return;
        _lastStart = _now();
      } finally {
        done.complete();
      }
    }();
  }
}

/// Makes each request wait for its turn from a [RateLimiter].
///
/// One limiter is shared by the main client and the token client, because the
/// API counts every request per IP address, whichever client sends it. This
/// must be the last `onRequest` step before sending, after the token
/// interceptor has fetched its token, so the wait is not spent before extra
/// requests that are still to come. [createDio] adds it in that position.
///
/// Session token requests (`api_token.php`) skip the limiter: the live API
/// answers them at once even right after a question request, so making them
/// wait would only delay the first game by 5 s. Question retries sent through
/// the token client go to `api.php` and still wait their turn.
class RateLimitInterceptor extends Interceptor {
  /// Creates the interceptor.
  RateLimitInterceptor(this._limiter);

  final RateLimiter _limiter;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (_isTokenRequest(options)) {
      handler.next(options);
      return;
    }
    try {
      await _limiter.acquire(cancelToken: options.cancelToken);
    } catch (_) {
      // Send anyway rather than block the request.
    }
    // Exactly once, and nothing is rethrown after the handler is completed.
    handler.next(options);
  }

  /// True for `api_token.php` (request or reset), which the API does not limit.
  static bool _isTokenRequest(RequestOptions options) {
    final path = options.uri.path;
    return path == 'api_token.php' || path.endsWith('/api_token.php');
  }
}
