import 'dart:io' show HttpException, SocketException;
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/remote/api_exception.dart';
import 'package:quiz_arena/data/remote/interceptors/error_mapping_interceptor.dart';
import 'package:quiz_arena/data/remote/interceptors/logging_interceptor.dart';

/// Adapter answering with a canned status and body, or throwing [error].
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter({
    this.body = '{"response_code":0}',
    this.status = 200,
    this.error,
    this.delay = const Duration(milliseconds: 5),
  });

  final String body;
  final int status;
  final Object? error;
  final Duration delay;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    await Future<void>.delayed(delay);
    final e = error;
    if (e != null) throw e;
    return ResponseBody.fromString(
      body,
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

DioException _dioError(DioExceptionType type, {Object? error, int? status}) {
  final options = RequestOptions(path: '/api.php');
  return DioException(
    requestOptions: options,
    type: type,
    error: error,
    response: status == null
        ? null
        : Response<dynamic>(requestOptions: options, statusCode: status),
  );
}

void main() {
  group('mapResponseCode', () {
    test('0 is success', () => expect(mapResponseCode(0), isNull));
    test('1', () => expect(mapResponseCode(1), isA<NoResultsException>()));
    test('2', () => expect(mapResponseCode(2), isA<InvalidRequestException>()));
    test('3', () => expect(mapResponseCode(3), isA<ServerException>()));
    test(
      '4 (still empty after a reset: not enough questions)',
      () => expect(mapResponseCode(4), isA<NoResultsException>()),
    );
    test('5', () => expect(mapResponseCode(5), isA<RateLimitException>()));
    test('99', () => expect(mapResponseCode(99), isA<ServerException>()));
  });

  group('mapDioException', () {
    test('timeouts', () {
      for (final t in [
        DioExceptionType.connectionTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout,
        DioExceptionType.transformTimeout,
      ]) {
        expect(mapDioException(_dioError(t)), isA<ApiTimeoutException>());
      }
    });

    test('connectionError', () {
      expect(
        mapDioException(_dioError(DioExceptionType.connectionError)),
        isA<NoConnectionException>(),
      );
    });

    test('unknown with SocketException is no connection', () {
      expect(
        mapDioException(
          _dioError(
            DioExceptionType.unknown,
            error: const SocketException('down'),
          ),
        ),
        isA<NoConnectionException>(),
      );
    });

    test('unknown with HttpException (connection lost) is no connection', () {
      expect(
        mapDioException(
          _dioError(
            DioExceptionType.unknown,
            error: const HttpException(
              'Connection closed while receiving data',
            ),
          ),
        ),
        isA<NoConnectionException>(),
      );
    });

    test('unknown with another error is a server error', () {
      expect(
        mapDioException(
          _dioError(
            DioExceptionType.unknown,
            error: const FormatException('bad'),
          ),
        ),
        isA<ServerException>(),
      );
      expect(
        mapDioException(_dioError(DioExceptionType.unknown)),
        isA<ServerException>(),
      );
    });

    test('badResponse 429 and 400', () {
      expect(
        mapDioException(_dioError(DioExceptionType.badResponse, status: 429)),
        isA<RateLimitException>(),
      );
      expect(
        mapDioException(_dioError(DioExceptionType.badResponse, status: 400)),
        isA<InvalidRequestException>(),
      );
    });

    test('other badResponse keeps the status code', () {
      for (final s in [404, 500, 503]) {
        final e = mapDioException(
          _dioError(DioExceptionType.badResponse, status: s),
        );
        expect(e, isA<ServerException>());
        expect((e as ServerException).statusCode, s);
      }
    });

    test('badCertificate and cancel are server errors', () {
      expect(
        mapDioException(_dioError(DioExceptionType.badCertificate)),
        isA<ServerException>(),
      );
      expect(
        mapDioException(_dioError(DioExceptionType.cancel)),
        isA<ServerException>(),
      );
    });

    test('an existing ApiException is returned as is', () {
      const original = NoResultsException();
      final e = _dioError(DioExceptionType.connectionError, error: original);
      expect(identical(mapDioException(e), original), isTrue);
    });
  });

  group('ErrorMappingInterceptor with Dio', () {
    late List<String> logs;

    Dio build(_FakeAdapter adapter) {
      logs = [];
      return Dio(BaseOptions(baseUrl: 'https://example.test'))
        ..httpClientAdapter = adapter
        ..interceptors.addAll([
          ErrorMappingInterceptor(),
          LoggingInterceptor(log: logs.add),
        ]);
    }

    Future<DioException> failure(Dio dio, {CancelToken? cancelToken}) async {
      try {
        await dio.get<dynamic>('/api.php', cancelToken: cancelToken);
      } on DioException catch (e) {
        return e;
      }
      fail('expected a DioException');
    }

    for (final (code, matcher) in <(int, Matcher)>[
      (1, isA<NoResultsException>()),
      (2, isA<InvalidRequestException>()),
      (5, isA<RateLimitException>()),
    ]) {
      test(
        'response_code $code is rejected as the matching exception',
        () async {
          final dio = build(_FakeAdapter(body: '{"response_code":$code}'));
          final e = await failure(dio);

          expect(e.type, DioExceptionType.badResponse);
          expect(e.error, matcher);
          expect(e.message, (e.error! as ApiException).message);
          expect(e.response?.data, {'response_code': code});
        },
      );
    }

    test('HTTP 429 maps to RateLimitException', () async {
      final e = await failure(build(_FakeAdapter(status: 429, body: '{}')));
      expect(e.error, isA<RateLimitException>());
    });

    test('HTTP 500 maps to ServerException with status', () async {
      final e = await failure(build(_FakeAdapter(status: 500, body: '{}')));
      expect(e.error, isA<ServerException>());
      expect((e.error! as ServerException).statusCode, 500);
    });

    test('adapter connectionError maps to NoConnectionException', () async {
      final dio = build(
        _FakeAdapter(
          error: DioException(
            requestOptions: RequestOptions(path: '/api.php'),
            type: DioExceptionType.connectionError,
          ),
        ),
      );
      final e = await failure(dio);
      expect(e.type, DioExceptionType.connectionError);
      expect(e.error, isA<NoConnectionException>());
    });

    test(
      'a cancelled request stays a cancel without an ApiException',
      () async {
        final dio = build(
          _FakeAdapter(delay: const Duration(milliseconds: 200)),
        );
        final token = CancelToken();
        final future = failure(dio, cancelToken: token);
        await Future<void>.delayed(const Duration(milliseconds: 20));
        token.cancel();
        final e = await future;

        expect(e.type, DioExceptionType.cancel);
        expect(e.error, isNot(isA<ApiException>()));
      },
    );

    test('response_code 0 passes through with data intact', () async {
      final dio = build(
        _FakeAdapter(body: '{"response_code":0,"results":[1,2]}'),
      );
      final r = await dio.get<dynamic>('/api.php');
      expect(r.data, {
        'response_code': 0,
        'results': [1, 2],
      });
    });

    test('bodies without response_code pass through', () async {
      final dio = build(
        _FakeAdapter(
          body: '{"trivia_categories":[{"id":9,"name":"General Knowledge"}]}',
        ),
      );
      final r = await dio.get<dynamic>('/api_category.php');
      expect(r.data, {
        'trivia_categories': [
          {'id': 9, 'name': 'General Knowledge'},
        ],
      });
    });

    test('logging after it still logs a mapped response_code', () async {
      final dio = build(_FakeAdapter(body: '{"response_code":1}'));
      await failure(dio);

      expect(logs.where((l) => l.startsWith('✕')), hasLength(1));
      expect(logs.where((l) => l.startsWith('←')), isEmpty);
    });
  });
}
