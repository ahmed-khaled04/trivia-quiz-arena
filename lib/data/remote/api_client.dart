import 'package:dio/dio.dart';

import '../../core/config/app_config.dart';
import 'interceptors/logging_interceptor.dart';

/// Builds the one [Dio] client shared by every API call.
///
/// Base URL, timeouts and headers come from [config]. Interceptors (token,
/// retry, error mapping) are plugged in via [interceptors] and are added in the
/// given order. When `config.enableLogging` is true, a [LoggingInterceptor] is
/// added last so it sees the final URL, including the session token.
Dio createDio(AppConfig config, {List<Interceptor> interceptors = const []}) {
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
  if (config.enableLogging) dio.interceptors.add(LoggingInterceptor());
  return dio;
}
