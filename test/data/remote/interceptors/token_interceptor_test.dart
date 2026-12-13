import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/remote/interceptors/logging_interceptor.dart';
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

/// Adapter that answers each request with [respond]; it may throw.
class _ScriptedAdapter implements HttpClientAdapter {
  _ScriptedAdapter(this.respond);

  final String Function(RequestOptions options) respond;
  final List<Uri> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options.uri);
    await Future<void>.delayed(const Duration(milliseconds: 5));
    return ResponseBody.fromString(
      respond(options),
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

  group('renewal on response_code 3 and 4', () {
    const good = '{"response_code":0,"results":[]}';
    String codeBody(int c) => '{"response_code":$c}';
    String tokenBody(String t) => '{"response_code":0,"token":"$t"}';

    late _ScriptedAdapter mainScript;
    late _ScriptedAdapter tokenScript;
    late List<String> logs;

    // Main adapter answers api.php first call with [first]; the token client
    // answers token commands and retried api.php calls via the callbacks.
    void buildScripted({
      required String first,
      String Function(RequestOptions)? onTokenPath,
      String Function(RequestOptions)? onRetry,
    }) {
      logs = [];
      mainScript = _ScriptedAdapter((_) => first);
      tokenScript = _ScriptedAdapter((o) {
        if (o.path.endsWith('api_token.php')) {
          return onTokenPath!(o);
        }
        return onRetry!(o);
      });
      final tokenClient = Dio(BaseOptions(baseUrl: 'https://example.test'))
        ..httpClientAdapter = tokenScript;
      dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
        ..httpClientAdapter = mainScript
        ..interceptors.addAll([
          TokenInterceptor(tokenClient: tokenClient, settings: settings),
          LoggingInterceptor(log: logs.add),
        ]);
    }

    Future<Response<dynamic>> ask() =>
        dio.get<dynamic>('/api.php', queryParameters: {'amount': 5});

    test(
      'code 3 clears, fetches and saves a new token, retries once',
      () async {
        settings.apiToken = 'old';
        buildScripted(
          first: codeBody(3),
          onTokenPath: (_) => tokenBody('new'),
          onRetry: (_) => good,
        );
        final r = await ask();

        expect(r.data, {'response_code': 0, 'results': []});
        expect(settings.apiToken, 'new');
        expect(mainScript.requests, hasLength(1));
        expect(mainScript.requests.single.queryParameters['token'], 'old');
        expect(tokenScript.requests, hasLength(2));
        expect(tokenScript.requests[0].queryParameters, {'command': 'request'});
        // Relative path and baseUrl resolve correctly through the token client.
        expect(
          tokenScript.requests[1].toString(),
          startsWith('https://example.test/api.php?'),
        );
        expect(tokenScript.requests[1].queryParameters, {
          'amount': '5',
          'token': 'new',
        });
      },
    );

    test('code 4 resets the same token and retries with it', () async {
      settings.apiToken = 'same';
      buildScripted(
        first: codeBody(4),
        onTokenPath: (_) => '{"response_code":0,"token":"same"}',
        onRetry: (_) => good,
      );
      final r = await ask();

      expect(r.data, {'response_code': 0, 'results': []});
      expect(settings.apiToken, 'same');
      expect(tokenScript.requests, hasLength(2));
      expect(tokenScript.requests[0].path, '/api_token.php');
      expect(tokenScript.requests[0].queryParameters, {
        'command': 'reset',
        'token': 'same',
      });
      expect(tokenScript.requests[1].queryParameters['token'], 'same');
    });

    test('retry returning 3/4 again is not retried a second time', () async {
      settings.apiToken = 'old';
      buildScripted(
        first: codeBody(3),
        onTokenPath: (_) => tokenBody('new'),
        onRetry: (_) => codeBody(4),
      );
      final r = await ask();

      expect(r.data, {'response_code': 4});
      expect(tokenScript.requests, hasLength(2)); // fetch + one retry only
    });

    test('code 3 with failing token fetch passes the original on', () async {
      settings.apiToken = 'old';
      buildScripted(
        first: codeBody(3),
        onTokenPath: (_) => throw StateError('boom'),
        onRetry: (_) => good,
      );
      final r = await ask();

      expect(r.data, {'response_code': 3});
      expect(tokenScript.requests, hasLength(1));
      expect(settings.apiToken, isNull);
    });

    for (final bad in ['{"response_code":2}', 'not json at all']) {
      test('code 4 with failing reset ($bad) passes the original on', () async {
        settings.apiToken = 'same';
        buildScripted(
          first: codeBody(4),
          onTokenPath: (_) => bad,
          onRetry: (_) => good,
        );
        final r = await ask();

        expect(r.data, {'response_code': 4});
        expect(tokenScript.requests, hasLength(1));
      });
    }

    test('code 4 with throwing reset passes the original on', () async {
      settings.apiToken = 'same';
      buildScripted(
        first: codeBody(4),
        onTokenPath: (_) => throw StateError('boom'),
        onRetry: (_) => good,
      );
      final r = await ask();

      expect(r.data, {'response_code': 4});
      expect(tokenScript.requests, hasLength(1));
    });

    test('a failing retry request gives the caller a DioException', () async {
      settings.apiToken = 'old';
      buildScripted(
        first: codeBody(3),
        onTokenPath: (_) => tokenBody('new'),
        onRetry: (o) => throw DioException(
          requestOptions: o,
          type: DioExceptionType.connectionError,
        ),
      );

      await expectLater(ask(), throwsA(isA<DioException>()));
    });

    for (final c in [0, 1]) {
      test('response_code $c is left alone', () async {
        settings.apiToken = 'tok';
        buildScripted(
          first: codeBody(c),
          onTokenPath: (_) => tokenBody('new'),
          onRetry: (_) => good,
        );
        final r = await ask();

        expect(r.data, {'response_code': c});
        expect(tokenScript.requests, isEmpty);
        expect(mainScript.requests, hasLength(1));
      });
    }

    test('code 3 on api.php without a token is left alone', () async {
      buildScripted(
        first: codeBody(3),
        onTokenPath: (_) => throw StateError('no token available'),
        onRetry: (_) => good,
      );
      final r = await ask();

      expect(r.data, {'response_code': 3});
      expect(
        mainScript.requests.single.queryParameters.containsKey('token'),
        isFalse,
      );
      // Only the failed initial token fetch; no recovery or retry.
      expect(tokenScript.requests, hasLength(1));
    });

    test('parallel code 3 responses renew once and both retry', () async {
      settings.apiToken = 'old';
      buildScripted(
        first: codeBody(3),
        onTokenPath: (_) => tokenBody('new'),
        onRetry: (_) => good,
      );
      final results = await Future.wait([ask(), ask()]);

      for (final r in results) {
        expect(r.data, {'response_code': 0, 'results': []});
      }
      final renewals = tokenScript.requests.where(
        (u) => u.path.endsWith('api_token.php'),
      );
      expect(renewals, hasLength(1));
      expect(renewals.single.queryParameters['command'], 'request');
      final retries = tokenScript.requests.where(
        (u) => u.path.endsWith('api.php'),
      );
      expect(retries, hasLength(2));
      for (final u in retries) {
        expect(u.queryParameters['token'], 'new');
      }
      expect(settings.apiToken, 'new');
    });

    test('parallel code 4 responses reset once and both retry', () async {
      settings.apiToken = 'same';
      buildScripted(
        first: codeBody(4),
        onTokenPath: (_) => '{"response_code":0,"token":"same"}',
        onRetry: (_) => good,
      );
      final results = await Future.wait([ask(), ask()]);

      for (final r in results) {
        expect(r.data, {'response_code': 0, 'results': []});
      }
      final resets = tokenScript.requests.where(
        (u) => u.path.endsWith('api_token.php'),
      );
      expect(resets, hasLength(1));
      expect(resets.single.queryParameters['command'], 'reset');
      final retries = tokenScript.requests.where(
        (u) => u.path.endsWith('api.php'),
      );
      expect(retries, hasLength(2));
      for (final u in retries) {
        expect(u.queryParameters['token'], 'same');
      }
    });

    test('a later interceptor sees the final result (callFollowing)', () async {
      settings.apiToken = 'old';
      buildScripted(
        first: codeBody(3),
        onTokenPath: (_) => tokenBody('new'),
        onRetry: (_) => good,
      );
      await ask();

      expect(logs.where((l) => l.startsWith('←')), hasLength(1));
      expect(logs.last, startsWith('← 200 GET'));
      expect(logs.last, contains('token=***'));
    });
  });
}

class _ThrowingSettings extends FakeSettingsRepository {
  @override
  String? loadApiToken() => throw StateError('corrupt value');
}
