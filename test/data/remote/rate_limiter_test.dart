import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/remote/rate_limiter.dart';

/// Fake clock: [delay] moves time forward instead of waiting.
class _FakeTime {
  DateTime time = DateTime(2026);
  final List<Duration> delays = [];

  DateTime now() => time;

  Future<void> delay(Duration d) async {
    delays.add(d);
    time = time.add(d);
  }
}

void main() {
  late _FakeTime fake;
  late RateLimiter limiter;

  setUp(() {
    fake = _FakeTime();
    limiter = RateLimiter(now: fake.now, delay: fake.delay);
  });

  group('RateLimiter', () {
    test('first acquire does not wait', () async {
      await limiter.acquire();

      expect(fake.delays, isEmpty);
    });

    test('second acquire waits for the remaining time', () async {
      await limiter.acquire();
      fake.time = fake.time.add(const Duration(seconds: 2));
      await limiter.acquire();

      expect(fake.delays, [const Duration(seconds: 3)]);
    });

    test('no wait when the interval has already passed', () async {
      await limiter.acquire();
      fake.time = fake.time.add(const Duration(seconds: 6));
      await limiter.acquire();

      expect(fake.delays, isEmpty);
    });

    test('concurrent acquires start 5 seconds apart', () async {
      final start = fake.time;
      final starts = <Duration>[];
      Future<void> run() async {
        await limiter.acquire();
        starts.add(fake.now().difference(start));
      }

      await Future.wait([run(), run(), run()]);

      expect(starts, [
        Duration.zero,
        const Duration(seconds: 5),
        const Duration(seconds: 10),
      ]);
      expect(fake.delays, [
        const Duration(seconds: 5),
        const Duration(seconds: 5),
      ]);
    });
  });

  group('RateLimiter errors and cancel', () {
    test('a failed acquire does not block the next one', () async {
      var failures = 1;
      final l = RateLimiter(
        now: fake.now,
        delay: (d) async {
          if (failures-- > 0) throw StateError('boom');
          await fake.delay(d);
        },
      );
      await l.acquire();
      final order = <int>[];
      final second = l.acquire().then<void>(
        (_) {},
        onError: (Object _) => order.add(2),
      );
      final third = l.acquire().then((_) => order.add(3));

      await Future.wait([second, third]).timeout(const Duration(seconds: 5));

      expect(order, [2, 3]);
    });

    test('a request cancelled while waiting does not use up a turn', () async {
      final token = CancelToken();
      final l = RateLimiter(
        now: fake.now,
        delay: (d) async {
          await fake.delay(d);
          token.cancel();
        },
      );
      await l.acquire();
      await l.acquire(cancelToken: token);
      fake.delays.clear();

      await l.acquire();

      expect(fake.delays, isEmpty);
    });
  });

  group('RateLimitInterceptor', () {
    test('calls next once and completes normally when acquire fails', () async {
      final failing = RateLimiter(
        now: fake.now,
        delay: (_) => throw StateError('boom'),
      );
      await failing.acquire();
      final handler = _CountingHandler();

      await RateLimitInterceptor(failing)
          .onRequest(RequestOptions(path: '/api.php'), handler);

      expect(handler.nextCalls, 1);
    });

    test('token requests skip the limiter and take no turn', () async {
      final interceptor = RateLimitInterceptor(limiter);
      await interceptor.onRequest(
        RequestOptions(path: '/api.php'),
        _CountingHandler(),
      );

      final handler = _CountingHandler();
      await interceptor.onRequest(
        RequestOptions(
          baseUrl: 'https://opentdb.com',
          path: '/api_token.php',
          queryParameters: {'command': 'request'},
        ),
        handler,
      );
      expect(handler.nextCalls, 1);
      expect(fake.delays, isEmpty); // no wait for the token request

      await interceptor.onRequest(
        RequestOptions(path: '/api.php'),
        _CountingHandler(),
      );
      // The next question waits the full interval: the token took no turn.
      expect(fake.delays, [const Duration(seconds: 5)]);
    });

    test('calls next after a normal acquire', () async {
      final interceptor = RateLimitInterceptor(limiter);
      final handler = _CountingHandler();

      await interceptor.onRequest(RequestOptions(path: '/x'), handler);

      expect(handler.nextCalls, 1);
    });
  });
}

class _CountingHandler extends RequestInterceptorHandler {
  int nextCalls = 0;

  @override
  void next(RequestOptions requestOptions) {
    nextCalls++;
  }
}
