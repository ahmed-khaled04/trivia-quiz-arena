import 'package:dio/dio.dart';

import '../../core/config/app_config.dart';
import 'interceptors/logging_interceptor.dart';
import 'rate_limiter.dart';

/// Builds the one [Dio] client shared by every API call.
///
/// Base URL, timeouts and headers come from [config]. Interceptors (token,
/// retry, error mapping) are plugged in via [interceptors] and are added in the
/// given order. If a [rateLimiter] is given, a [RateLimitInterceptor] is added
/// after them, so it is the last request step before sending (after the token
/// interceptor has added its token). Pass the same limiter to every client that
/// talks to the API. When `config.enableLogging` is true, a [LoggingInterceptor]
/// is added last so it sees the final URL, including the session token.
Dio createDio(
  AppConfig config, {
  List<Interceptor> interceptors = const [],
  RateLimiter? rateLimiter,
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: config.apiBaseUrl,
      connectTimeout: config.connectTimeout,
      receiveTimeout: config.receiveTimeout,
      sendTimeout: config.sendTimeout,
      // Copy: BaseOptions may mutate headers, and defaultHeaders is const.
      headers: Map<String, dynamic>.of(config.defaultHeaders),
      responseType: ResponseType.json,
    ),
  );
  dio.interceptors.addAll(interceptors);
  if (rateLimiter != null) {
    dio.interceptors.add(RateLimitInterceptor(rateLimiter));
  }
  if (config.enableLogging) dio.interceptors.add(LoggingInterceptor());
  return dio;
}
