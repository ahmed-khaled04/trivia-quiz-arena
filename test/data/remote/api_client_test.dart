import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/config/app_config.dart';
import 'package:quiz_arena/data/remote/api_client.dart';
import 'package:quiz_arena/data/remote/interceptors/logging_interceptor.dart';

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
}
