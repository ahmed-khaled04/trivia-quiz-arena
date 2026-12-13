import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/remote/interceptors/logging_interceptor.dart';

/// Adapter that returns a canned response or throws a canned error.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter({this.status = 200, this.body = '{"ok":true}', this.error});

  final int status;
  final String body;
  final DioException? error;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (error != null) {
      throw DioException(
        requestOptions: options,
        type: error!.type,
        error: error!.error,
      );
    }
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

void main() {
  late List<String> lines;
  late Dio dio;

  Dio build(_FakeAdapter adapter) {
    final d = Dio(BaseOptions(baseUrl: 'https://example.test'));
    d.httpClientAdapter = adapter;
    d.interceptors.add(LoggingInterceptor(log: lines.add));
    return d;
  }

  setUp(() => lines = []);

  test('200 logs request and response lines', () async {
    dio = build(_FakeAdapter());
    final res = await dio.get<dynamic>(
      '/api.php',
      queryParameters: {'amount': 5},
    );

    expect(res.data, {'ok': true});
    expect(lines, hasLength(2));
    expect(lines[0], startsWith('→ GET'));
    expect(lines[0], contains('https://example.test/api.php?amount=5'));
    expect(lines[1], startsWith('← 200 GET'));
    expect(lines[1], contains('https://example.test/api.php?amount=5'));
    expect(lines[1], matches(RegExp(r'\(\d+ ms\)$')));
  });

  test('500 logs an error line with the status code', () async {
    dio = build(_FakeAdapter(status: 500, body: '{}'));

    await expectLater(
      dio.get<dynamic>('/api.php'),
      throwsA(isA<DioException>()),
    );

    expect(lines, hasLength(2));
    expect(lines[1], startsWith('✕ 500 GET'));
    expect(lines[1], contains('ms)'));
  });

  test('connection error logs the error type name', () async {
    dio = build(
      _FakeAdapter(
        error: DioException.connectionError(
          requestOptions: RequestOptions(),
          reason: 'offline',
        ),
      ),
    );

    await expectLater(
      dio.post<dynamic>('/api.php'),
      throwsA(isA<DioException>()),
    );

    expect(lines, hasLength(2));
    expect(lines[1], startsWith('✕ connectionError POST'));
  });

  test('masks the token and never logs the real value', () async {
    dio = build(_FakeAdapter());
    await dio.get<dynamic>(
      '/api.php',
      queryParameters: {'token': 'SECRET123', 'amount': 5},
    );

    for (final line in lines) {
      expect(line, isNot(contains('SECRET123')));
      expect(line, contains('token=***'));
      expect(line, contains('amount=5'));
    }
  });

  test('leaves URLs without a token unchanged', () async {
    dio = build(_FakeAdapter());
    await dio.get<dynamic>('/api.php', queryParameters: {'amount': 5});

    expect(lines.first, isNot(contains('***')));
  });
}
