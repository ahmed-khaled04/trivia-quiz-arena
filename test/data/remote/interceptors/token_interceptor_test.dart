import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/remote/interceptors/token_interceptor.dart';

import '../../../features/game_setup/setup_fakes.dart';

/// Adapter that records requested URIs and answers with a canned body.
class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter({
    this.body = '{"response_code":0}',
    this.throwError = false,
  });

  final String body;
  final bool throwError;
  final List<Uri> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options.uri);
    await Future<void>.delayed(const Duration(milliseconds: 5));
    if (throwError) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      );
    }
    return ResponseBody.fromString(
      body,
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

const _okToken =
    '{"response_code":0,"response_message":"Token Generated","token":"tok1"}';

void main() {
  late _RecordingAdapter tokenAdapter;
  late _RecordingAdapter mainAdapter;
  late FakeSettingsRepository settings;
  late Dio dio;

  void build({String body = _okToken, bool throwError = false}) {
    tokenAdapter = _RecordingAdapter(body: body, throwError: throwError);
    mainAdapter = _RecordingAdapter();
    final tokenClient = Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = tokenAdapter;
    dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = mainAdapter
      ..interceptors.add(
        TokenInterceptor(tokenClient: tokenClient, settings: settings),
      );
  }

  Future<void> getQuestions() =>
      dio.get<dynamic>('/api.php', queryParameters: {'amount': 5});

  setUp(() => settings = FakeSettingsRepository());

  test('first question request fetches, adds and saves the token', () async {
    build();
    await getQuestions();

    expect(tokenAdapter.requests, hasLength(1));
    expect(tokenAdapter.requests.single.path, '/api_token.php');
    expect(tokenAdapter.requests.single.queryParameters, {
      'command': 'request',
    });
    expect(mainAdapter.requests.single.queryParameters, {
      'amount': '5',
      'token': 'tok1',
    });
    expect(settings.apiToken, 'tok1');
  });

  test('second request reuses the token without fetching again', () async {
    build();
    await getQuestions();
    await getQuestions();

    expect(tokenAdapter.requests, hasLength(1));
    expect(mainAdapter.requests, hasLength(2));
    expect(mainAdapter.requests.last.queryParameters['token'], 'tok1');
  });

  test('uses a token saved earlier without fetching', () async {
    settings.apiToken = 'saved';
    build();
    await getQuestions();

    expect(tokenAdapter.requests, isEmpty);
    expect(mainAdapter.requests.single.queryParameters['token'], 'saved');
  });

  test('category and token requests pass through untouched', () async {
    build();
    await dio.get<dynamic>('/api_category.php');
    await dio.get<dynamic>(
      '/api_token.php',
      queryParameters: {'command': 'reset', 'token': 'x'},
    );

    expect(tokenAdapter.requests, isEmpty);
    expect(mainAdapter.requests[0].queryParameters, isEmpty);
    expect(mainAdapter.requests[1].queryParameters, {
      'command': 'reset',
      'token': 'x',
    });
    expect(settings.apiToken, isNull);
  });

  test('concurrent requests share a single token fetch', () async {
    build();
    await Future.wait([getQuestions(), getQuestions()]);

    expect(tokenAdapter.requests, hasLength(1));
    expect(mainAdapter.requests, hasLength(2));
    for (final uri in mainAdapter.requests) {
      expect(uri.queryParameters['token'], 'tok1');
    }
  });

  group('token fetch failure still sends the request without a token', () {
    void expectUntokened() {
      expect(mainAdapter.requests, hasLength(1));
      expect(mainAdapter.requests.single.queryParameters, {'amount': '5'});
      expect(settings.apiToken, isNull);
    }

    test('network error', () async {
      build(throwError: true);
      await getQuestions();
      expectUntokened();
    });

    test('non-zero response_code', () async {
      build(body: '{"response_code":5,"response_message":"Rate limit"}');
      await getQuestions();
      expectUntokened();
    });

    test('missing token', () async {
      build(body: '{"response_code":0,"response_message":"ok"}');
      await getQuestions();
      expectUntokened();
    });

    test(
      'reading the saved token throws, without stalling the queue',
      () async {
        settings = _ThrowingSettings();
        build();
        // Two requests: the second would hang if the first stalled the queue.
        await Future.wait([getQuestions(), getQuestions()]);
        expect(tokenAdapter.requests, isEmpty);
        expect(mainAdapter.requests, hasLength(2));
        for (final uri in mainAdapter.requests) {
          expect(uri.queryParameters.containsKey('token'), isFalse);
        }
      },
    );
  });
}

class _ThrowingSettings extends FakeSettingsRepository {
  @override
  String? loadApiToken() => throw StateError('corrupt value');
}
