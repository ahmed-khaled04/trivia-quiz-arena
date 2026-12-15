import 'dart:developer' as developer;

import 'package:dio/dio.dart';

/// Dev-only interceptor that logs one line per request, response and error.
///
/// [createDio] adds it last, and only when `config.enableLogging` is true, so
/// it sees the final URL (including the session token). It logs the method,
/// URL, status code and elapsed time. The `token` query value is masked as
/// `***`. Request and response bodies are never logged, and nothing is
/// modified.
class LoggingInterceptor extends Interceptor {
  /// Creates the interceptor. [log] receives each line; it defaults to
  /// `dart:developer` `log` under the name `API`.
  LoggingInterceptor({void Function(String line)? log})
    : _log = log ?? _defaultLog;

  static const _startKey = '_loggingInterceptorStart';
  static final _tokenPattern = RegExp(r'(?<=[?&]token=)[^&#]*');

  final void Function(String line) _log;

  static void _defaultLog(String line) => developer.log(line, name: 'API');

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra[_startKey] = DateTime.now().millisecondsSinceEpoch;
    _log('→ ${options.method} ${_maskedUrl(options)}');
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    final o = response.requestOptions;
    _log(
      '← ${response.statusCode} ${o.method} ${_maskedUrl(o)} '
      '(${_elapsedMs(o)} ms)',
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final o = err.requestOptions;
    final what = err.response?.statusCode ?? err.type.name;
    _log('✕ $what ${o.method} ${_maskedUrl(o)} (${_elapsedMs(o)} ms)');
    handler.next(err);
  }

  static String _maskedUrl(RequestOptions options) =>
      options.uri.toString().replaceAll(_tokenPattern, '***');

  static int _elapsedMs(RequestOptions options) {
    final start = options.extra[_startKey];
    if (start is! int) return 0;
    return DateTime.now().millisecondsSinceEpoch - start;
  }
}
