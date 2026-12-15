import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/remote/api_exception.dart';

String describe(ApiException e) => switch (e) {
  NoConnectionException() => 'noConnection',
  ApiTimeoutException() => 'timeout',
  NoResultsException() => 'noResults',
  InvalidRequestException() => 'invalidRequest',
  RateLimitException() => 'rateLimit',
  ServerException() => 'server',
};

void main() {
  const all = <ApiException>[
    NoConnectionException(),
    ApiTimeoutException(),
    NoResultsException(),
    InvalidRequestException(),
    RateLimitException(),
    ServerException(),
  ];

  test(
    'every type is an ApiException and Exception with a default message',
    () {
      for (final e in all) {
        expect(e, isA<ApiException>());
        expect(e, isA<Exception>());
        expect(e.message, isNotEmpty);
      }
    },
  );

  test('toString returns the message', () {
    for (final e in all) {
      expect(e.toString(), e.message);
    }
  });

  test('custom message overrides the default', () {
    expect(const NoConnectionException('x').message, 'x');
    expect(const ApiTimeoutException('x').message, 'x');
    expect(const NoResultsException('x').message, 'x');
    expect(const InvalidRequestException('x').message, 'x');
    expect(const RateLimitException('x').message, 'x');
    expect(const ServerException(message: 'x').message, 'x');
  });

  test('ServerException keeps statusCode, null by default', () {
    expect(const ServerException().statusCode, isNull);
    expect(const ServerException(statusCode: 503).statusCode, 503);
  });

  test('exhaustive switch covers all types', () {
    expect(all.map(describe).toSet().length, 6);
  });
}
