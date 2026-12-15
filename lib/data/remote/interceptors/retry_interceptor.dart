import 'package:dio/dio.dart';

import '../api_exception.dart';

/// Retries failed requests with exponential backoff.
///
/// A failure is retried when it is not a cancel and:
///
/// | Failure                                              | Retried |
/// |------------------------------------------------------|---------|
/// | `err.error` is [RateLimitException]                  | yes     |
/// | `err.error` is any other [ApiException]              | no      |
/// | connect, send or receive timeout                     | once    |
/// | bad response with HTTP 429 or 5xx                    | yes     |
/// | connection error (offline), anything else            | no      |
///
/// Connection errors are not retried: the repository falls back to the cache.
/// `response_code` failures (1, 2, ...) are rejected by the error-mapping
/// interceptor as HTTP 200 `badResponse` with an [ApiException] in `error`,
/// which is why that check comes first.
///
/// Timeouts are retried only once: each timed-out attempt already costs the
/// full timeout (10 to 20 s), so three retries could keep a player waiting for
/// minutes. Rate limits, 429 and 5xx fail fast, so they get all [maxRetries].
/// On top of that, [maxTotalDuration] caps the whole call: no retry starts if
/// the time since the first attempt plus the next backoff would pass it.
/// The first attempt's start time is kept in the request's `extra`.
///
/// If the request is cancelled during the backoff, nothing is sent again.
///
/// Backoff: before retry number n (counting from 0) it waits
/// `baseDelay * 2^n`, so 1 s, 2 s and 4 s by default, for at most
/// [maxRetries] retries. The attempt number is kept in the request's `extra`.
///
/// The retry goes through the main client ([client]) with the same options, so
/// every interceptor runs again: the token is attached again and the rate
/// limiter spaces the request. This is safe because this is a plain
/// [Interceptor], not a queued one, so the nested request is not stuck behind
/// the one being handled. The nested request has its own error handling, and
/// it retries further while attempts remain; this outer call never retries
/// again, it only passes the nested result on.
///
/// [client] is a function because the [Dio] is built with this interceptor
/// inside it, so it cannot exist yet when this object is created.
///
/// Placement: after the token interceptor and before the error-mapping
/// interceptor, so it sees raw transport and HTTP errors and also the
/// `response_code` rejections made by error mapping (Dio runs every `onError`
/// in list order).
///
/// Handler results: [ErrorInterceptorHandler.resolve] has no `callFollowing`
/// option, so a successful retry resolves without running later interceptors
/// again. That is fine: the nested request already ran the whole chain
/// (error mapping, logging) once. A failed retry is passed on with `reject`
/// for the same reason, so nothing is mapped or logged twice.
class RetryInterceptor extends Interceptor {
  /// Creates the interceptor. [delay] can be replaced in tests.
  RetryInterceptor({
    required this._client,
    this.maxRetries = 3,
    this.baseDelay = const Duration(seconds: 1),
    this.maxTotalDuration = const Duration(seconds: 30),
    DateTime Function()? now,
    Future<void> Function(Duration)? delay,
  }) : _now = now ?? DateTime.now,
       _delay = delay ?? Future<void>.delayed;

  /// Maximum number of retries after the first attempt.
  final int maxRetries;

  /// Wait before the first retry; doubled for each following retry.
  final Duration baseDelay;

  /// Longest the first attempt plus all retries and waits may take.
  final Duration maxTotalDuration;

  final DateTime Function() _now;
  final Dio Function() _client;
  final Future<void> Function(Duration) _delay;

  static const _attemptKey = '_retryAttempt';
  static const _startKey = '_retryStart';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    // Keep the first attempt's start; retries carry it in `extra`.
    options.extra.putIfAbsent(_startKey, () => _now().millisecondsSinceEpoch);
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    Response<dynamic>? response;
    DioException? failure;
    try {
      final options = err.requestOptions;
      final attempt = options.extra[_attemptKey] as int? ?? 0;
      final backoff = baseDelay * (1 << attempt);
      final startMs =
          options.extra[_startKey] as int? ?? _now().millisecondsSinceEpoch;
      final elapsed = Duration(
        milliseconds: _now().millisecondsSinceEpoch - startMs,
      );
      if (_isRetryable(err, attempt) &&
          attempt < maxRetries &&
          elapsed + backoff <= maxTotalDuration) {
        await _delay(backoff);
        if (!(options.cancelToken?.isCancelled ?? false)) {
          response = await _client().fetch<dynamic>(
            options.copyWith(
              extra: {
                ...options.extra,
                _attemptKey: attempt + 1,
                _startKey: startMs,
              },
            ),
          );
        }
      }
    } on DioException catch (e) {
      failure = e;
    } catch (_) {
      // Unexpected: pass the original error on.
    } finally {
      // Exactly one handler call on every path.
      if (response != null) {
        handler.resolve(response);
      } else if (failure != null) {
        handler.reject(failure);
      } else {
        handler.next(err);
      }
    }
  }

  static bool _isRetryable(DioException err, int attempt) {
    if (err.type == DioExceptionType.cancel) return false;
    final error = err.error;
    if (error is RateLimitException) return true;
    if (error is ApiException) return false;
    switch (err.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return attempt == 0;
      case DioExceptionType.badResponse:
        final status = err.response?.statusCode;
        return status == 429 || (status != null && status >= 500);
      default:
        return false;
    }
  }
}
