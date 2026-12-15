import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/remote/api_exception.dart';
import 'package:quiz_arena/data/remote/interceptors/error_mapping_interceptor.dart';
import 'package:quiz_arena/data/remote/interceptors/logging_interceptor.dart';
import 'package:quiz_arena/data/remote/interceptors/retry_interceptor.dart';

/// Answers each call with the next scripted step, in order.
///
/// A step is either a JSON body string (HTTP 200), an int (HTTP status with an
/// empty body) or a [DioExceptionType] (thrown as a transport error).
class _ScriptedAdapter implements HttpClientAdapter {
  _ScriptedAdapter(this.steps);

  final List<Object> steps;
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final step = steps[calls < steps.length ? calls : steps.length - 1];
    calls++;
    if (step is DioExceptionType) {
      throw DioException(requestOptions: options, type: step);
    }
    if (step is int) return ResponseBody.fromString('{}', step);
    return ResponseBody.fromString(
      step as String,
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

const _ok = '{"response_code":0,"results":[1]}';

void main() {
  late List<Duration> delays;
  late List<String> logs;

  Dio build(
    List<Object> steps, {
    _ScriptedAdapter? adapter,
    DateTime Function()? now,
    Future<void> Function(Duration)? delay,
  }) {
    late final Dio dio;
    dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..interceptors.addAll([
        RetryInterceptor(
          client: () => dio,
          now: now,
          delay: delay ?? (d) async => delays.add(d),
        ),
        ErrorMappingInterceptor(),
        LoggingInterceptor(log: logs.add),
      ])
      ..httpClientAdapter = adapter ?? _ScriptedAdapter(steps);
    return dio;
  }

  setUp(() {
    delays = [];
    logs = [];
  });

  test('timeout then success returns data after one retry', () async {
    final adapter = _ScriptedAdapter([DioExceptionType.receiveTimeout, _ok]);
    final dio = build([], adapter: adapter);

    final response = await dio.get<dynamic>('/api.php');

    expect((response.data as Map)['response_code'], 0);
    expect(adapter.calls, 2);
    expect(delays, [const Duration(seconds: 1)]);
  });

  test('three failures then success uses 1s, 2s, 4s backoff', () async {
    final adapter = _ScriptedAdapter([503, 429, '{"response_code":5}', _ok]);
    final dio = build([], adapter: adapter);

    final response = await dio.get<dynamic>('/api.php');

    expect((response.data as Map)['response_code'], 0);
    expect(adapter.calls, 4);
    expect(delays, [
      const Duration(seconds: 1),
      const Duration(seconds: 2),
      const Duration(seconds: 4),
    ]);
  });

  test('gives up after the retries and surfaces the mapped error', () async {
    final adapter = _ScriptedAdapter([503]);
    final dio = build([], adapter: adapter);

    await expectLater(
      dio.get<dynamic>('/api.php'),
      throwsA(
        isA<DioException>().having(
          (e) => e.error,
          'error',
          isA<ServerException>(),
        ),
      ),
    );
    expect(adapter.calls, 4);
    expect(delays.length, 3);
  });

  test('HTTP 503 is retried', () async {
    final adapter = _ScriptedAdapter([503, _ok]);
    final dio = build([], adapter: adapter);

    await dio.get<dynamic>('/api.php');

    expect(adapter.calls, 2);
    expect(delays, [const Duration(seconds: 1)]);
  });

  test('response_code 5 is retried, then succeeds', () async {
    final adapter = _ScriptedAdapter(['{"response_code":5}', _ok]);
    final dio = build([], adapter: adapter);

    final response = await dio.get<dynamic>('/api.php');

    expect((response.data as Map)['response_code'], 0);
    expect(adapter.calls, 2);
  });

  for (final code in [1, 2]) {
    test('response_code $code is not retried', () async {
      final adapter = _ScriptedAdapter(['{"response_code":$code}']);
      final dio = build([], adapter: adapter);

      await expectLater(
        dio.get<dynamic>('/api.php'),
        throwsA(
          isA<DioException>().having(
            (e) => e.error,
            'error',
            isA<ApiException>(),
          ),
        ),
      );
      expect(adapter.calls, 1);
      expect(delays, isEmpty);
    });
  }

  test('connection error is not retried', () async {
    final adapter = _ScriptedAdapter([DioExceptionType.connectionError]);
    final dio = build([], adapter: adapter);

    await expectLater(
      dio.get<dynamic>('/api.php'),
      throwsA(
        isA<DioException>().having(
          (e) => e.error,
          'error',
          isA<NoConnectionException>(),
        ),
      ),
    );
    expect(adapter.calls, 1);
    expect(delays, isEmpty);
  });

  test('cancelled request is not retried', () async {
    final adapter = _ScriptedAdapter([_ok]);
    final dio = build([], adapter: adapter);
    final token = CancelToken()..cancel();

    await expectLater(
      dio.get<dynamic>('/api.php', cancelToken: token),
      throwsA(
        isA<DioException>().having(
          (e) => e.type,
          'type',
          DioExceptionType.cancel,
        ),
      ),
    );
    expect(adapter.calls, 0);
    expect(delays, isEmpty);
  });

  test('a logger after the retry interceptor logs the final result', () async {
    final adapter = _ScriptedAdapter([DioExceptionType.receiveTimeout, _ok]);
    final dio = build([], adapter: adapter);

    await dio.get<dynamic>('/api.php');

    expect(logs.where((l) => l.startsWith('←')), hasLength(1));
    // The retried failure is absorbed before the logger; only the final
    // result is logged.
    expect(logs.where((l) => l.startsWith('✕')), isEmpty);
  });

  test('a logger after the retry interceptor logs the final failure', () async {
    final dio = build([DioExceptionType.receiveTimeout]);

    await expectLater(
      dio.get<dynamic>('/api.php'),
      throwsA(isA<DioException>()),
    );

    expect(logs.where((l) => l.startsWith('✕')), hasLength(1));
  });

  test('HTTP 429 is retried', () async {
    final adapter = _ScriptedAdapter([429, _ok]);
    final dio = build([], adapter: adapter);

    await dio.get<dynamic>('/api.php');

    expect(adapter.calls, 2);
  });

  test('a timeout is retried only once', () async {
    final adapter = _ScriptedAdapter([DioExceptionType.receiveTimeout]);
    final dio = build([], adapter: adapter);

    await expectLater(
      dio.get<dynamic>('/api.php'),
      throwsA(
        isA<DioException>().having(
          (e) => e.error,
          'error',
          isA<ApiTimeoutException>(),
        ),
      ),
    );
    expect(adapter.calls, 2);
    expect(delays, [const Duration(seconds: 1)]);
  });

  test('the time budget stops further retries', () async {
    var time = DateTime(2026);
    final adapter = _ScriptedAdapter([503]);
    final dio = build(
      [],
      adapter: adapter,
      now: () => time,
      delay: (d) async {
        delays.add(d);
        time = time.add(const Duration(seconds: 40));
      },
    );

    await expectLater(
      dio.get<dynamic>('/api.php'),
      throwsA(isA<DioException>()),
    );

    expect(adapter.calls, 2);
    expect(delays, [const Duration(seconds: 1)]);
  });

  test('cancel during the backoff sends nothing more', () async {
    final token = CancelToken();
    final adapter = _ScriptedAdapter([503, _ok]);
    final dio = build([], adapter: adapter, delay: (d) async => token.cancel());

    await expectLater(
      dio.get<dynamic>('/api.php', cancelToken: token),
      throwsA(
        isA<DioException>().having(
          (e) => e.type,
          'type',
          DioExceptionType.cancel,
        ),
      ),
    );
    expect(adapter.calls, 1);
  });
}
