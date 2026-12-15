import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/config/app_config.dart';
import 'package:quiz_arena/data/remote/api_client.dart';
import 'package:quiz_arena/data/remote/api_exception.dart';
import 'package:quiz_arena/data/remote/interceptors/error_mapping_interceptor.dart';
import 'package:quiz_arena/data/remote/interceptors/logging_interceptor.dart';
import 'package:quiz_arena/data/remote/interceptors/token_interceptor.dart';
import 'package:quiz_arena/data/remote/rate_limiter.dart';

import '../../features/game_setup/setup_fakes.dart';

/// Adapter answering every request with the same JSON [body].
class _JsonAdapter implements HttpClientAdapter {
  _JsonAdapter(this.body);

  final String body;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString(
    body,
    200,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  @override
  void close({bool force = false}) {}
}

void main() {
  for (final entry in {'dev': AppConfig.dev, 'prod': AppConfig.prod}.entries) {
    final config = entry.value;

    group('createDio (${entry.key})', () {
      test('options match the config', () {
        final dio = createDio(config);

        expect(dio.options.baseUrl, config.apiBaseUrl);
        expect(dio.options.connectTimeout, config.connectTimeout);
        expect(dio.options.receiveTimeout, config.receiveTimeout);
        expect(dio.options.sendTimeout, config.sendTimeout);
        expect(dio.options.headers['Accept'], 'application/json');
        expect(dio.options.responseType, ResponseType.json);
      });

      test('does not mutate the config headers', () {
        final dio = createDio(config);
        dio.options.headers['X-Test'] = '1';

        expect(config.defaultHeaders.containsKey('X-Test'), isFalse);
      });

      test('adds passed interceptors in order', () {
        final a = InterceptorsWrapper();
        final b = InterceptorsWrapper();
        final dio = createDio(config, interceptors: [a, b]);

        final list = dio.interceptors.toList();
        final ia = list.indexWhere((i) => identical(i, a));
        final ib = list.indexWhere((i) => identical(i, b));
        expect(ia, isNonNegative);
        expect(ib, ia + 1);
      });

      test('works with no interceptors', () {
        final dio = createDio(config);

        expect(dio.interceptors.whereType<InterceptorsWrapper>(), isEmpty);
      });

      test('adds the rate limiter after passed interceptors', () {
        final a = InterceptorsWrapper();
        final dio = createDio(
          config,
          interceptors: [a],
          rateLimiter: RateLimiter(),
        );
        final list = dio.interceptors.toList();

        final ia = list.indexWhere((i) => identical(i, a));
        expect(list[ia + 1], isA<RateLimitInterceptor>());
        if (config.enableLogging) {
          expect(list.last, isA<LoggingInterceptor>());
          expect(list[list.length - 2], isA<RateLimitInterceptor>());
        }
      });

      test('adds no rate limiter without one', () {
        final dio = createDio(config);

        expect(dio.interceptors.whereType<RateLimitInterceptor>(), isEmpty);
      });

      test('adds logging last only when logging is enabled', () {
        final a = InterceptorsWrapper();
        final dio = createDio(config, interceptors: [a]);
        final list = dio.interceptors.toList();

        if (config.enableLogging) {
          expect(list.last, isA<LoggingInterceptor>());
          expect(
            list.indexWhere((i) => identical(i, a)),
            lessThan(list.length - 1),
          );
        } else {
          expect(list.whereType<LoggingInterceptor>(), isEmpty);
        }
      });
    });
  }

  test(
    'token and error mapping interceptors work together as in main',
    () async {
      final tokenClient = createDio(AppConfig.dev)
        ..httpClientAdapter = _JsonAdapter('{"response_code":0,"token":"t"}');
      final dio = createDio(
        AppConfig.dev,
        interceptors: [
          TokenInterceptor(
            tokenClient: tokenClient,
            settings: FakeSettingsRepository(),
          ),
          ErrorMappingInterceptor(),
        ],
      )..httpClientAdapter = _JsonAdapter('{"response_code":1,"results":[]}');

      await expectLater(
        dio.get<dynamic>('/api.php', queryParameters: {'amount': 5}),
        throwsA(
          isA<DioException>().having(
            (e) => e.error,
            'error',
            isA<NoResultsException>(),
          ),
        ),
      );
    },
  );

  test('token requests skip the shared limiter; questions share it', () async {
    var now = DateTime(2026);
    final delays = <Duration>[];
    final limiter = RateLimiter(
      now: () => now,
      delay: (d) async {
        delays.add(d);
        now = now.add(d);
      },
    );
    final tokenClient = createDio(AppConfig.prod, rateLimiter: limiter)
      ..httpClientAdapter = _JsonAdapter('{"response_code":0,"token":"t"}');
    final dio = createDio(
      AppConfig.prod,
      rateLimiter: limiter,
      interceptors: [
        TokenInterceptor(
          tokenClient: tokenClient,
          settings: FakeSettingsRepository(),
        ),
      ],
    )..httpClientAdapter = _JsonAdapter('{"response_code":0,"results":[]}');

    await dio.get<dynamic>('/api.php', queryParameters: {'amount': 5});

    // The token request took no turn, so the first question did not wait.
    expect(delays, isEmpty);

    // A token reset through the token client does not wait either...
    await tokenClient.get<dynamic>(
      '/api_token.php',
      queryParameters: {'command': 'reset', 'token': 't'},
    );
    expect(delays, isEmpty);

    // ...but the next question request waits its full 5 s turn.
    await dio.get<dynamic>('/api.php', queryParameters: {'amount': 5});
    expect(delays, [const Duration(seconds: 5)]);
  });
}
