import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/config/app_config.dart';
import 'package:quiz_arena/data/remote/api_client.dart';
import 'package:quiz_arena/data/remote/interceptors/error_mapping_interceptor.dart';
import 'package:quiz_arena/data/remote/interceptors/retry_interceptor.dart';
import 'package:quiz_arena/data/remote/interceptors/token_interceptor.dart';
import 'package:quiz_arena/data/remote/rate_limiter.dart';

import '../../features/game_setup/setup_fakes.dart';

/// Answers token requests with a token and question requests with
/// `respond(options, callNumberForThisId)`, where the call number counts the
/// requests that carried the same `id` query value.
class _ApiAdapter implements HttpClientAdapter {
  _ApiAdapter(this.respond);

  final String Function(RequestOptions options, int call) respond;
  final Map<Object?, int> _calls = {};
  int questionCalls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final String body;
    if (options.uri.path.endsWith('api_token.php')) {
      body = '{"response_code":0,"token":"t"}';
    } else {
      questionCalls++;
      final call = _calls.update(
        options.queryParameters['id'],
        (n) => n + 1,
        ifAbsent: () => 1,
      );
      body = respond(options, call);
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

const _ok = '{"response_code":0,"results":[1]}';
const _rate = '{"response_code":5}';
const _expired = '{"response_code":3}';

void main() {
  late DateTime clock;
  late List<Duration> limiterDelays;
  late List<Duration> retryDelays;
  late Dio dio;

  /// Builds both clients the way main.dart does, over one [adapter].
  void build(_ApiAdapter adapter) {
    final limiter = RateLimiter(
      now: () => clock,
      delay: (d) async {
        limiterDelays.add(d);
        clock = clock.add(d);
      },
    );
    final tokenClient = createDio(AppConfig.prod, rateLimiter: limiter)
      ..httpClientAdapter = adapter;
    late final Dio main;
    main = createDio(
      AppConfig.prod,
      rateLimiter: limiter,
      interceptors: [
        TokenInterceptor(
          tokenClient: tokenClient,
          settings: FakeSettingsRepository(),
        ),
        RetryInterceptor(
          client: () => main,
          delay: (d) async => retryDelays.add(d),
        ),
        ErrorMappingInterceptor(),
      ],
    )..httpClientAdapter = adapter;
    dio = main;
  }

  Future<Response<dynamic>> get(int id) => dio
      .get<dynamic>('/api.php', queryParameters: {'amount': 5, 'id': id})
      .timeout(const Duration(seconds: 5));

  setUp(() {
    clock = DateTime(2026);
    limiterDelays = [];
    retryDelays = [];
  });

  test('response_code 5 then success', () async {
    final adapter = _ApiAdapter((o, call) => call == 1 ? _rate : _ok);
    build(adapter);

    final response = await get(1);

    expect((response.data as Map)['response_code'], 0);
    expect(adapter.questionCalls, 2);
    expect(retryDelays, [const Duration(seconds: 1)]);
  });

  test('expired token, recovery, then code 5, then success', () async {
    final script = [_expired, _rate, _ok];
    final adapter = _ApiAdapter((o, call) => script.removeAt(0));
    build(adapter);

    final response = await get(1);

    expect((response.data as Map)['response_code'], 0);
    expect(script, isEmpty);
  });

  test('two concurrent requests both get code 5, then succeed', () async {
    final adapter = _ApiAdapter((o, call) => call == 1 ? _rate : _ok);
    build(adapter);

    final responses = await Future.wait([get(1), get(2)]);

    for (final r in responses) {
      expect((r.data as Map)['response_code'], 0);
    }
    expect(adapter.questionCalls, 4);
  });
}
