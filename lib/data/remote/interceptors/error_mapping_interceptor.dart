import 'dart:io' show HttpException, SocketException;

import 'package:dio/dio.dart';

import '../api_exception.dart';

/// Maps an Open Trivia DB `response_code` to an [ApiException].
///
/// Returns null for 0 (success). The token interceptor has already tried to
/// recover from codes 3 and 4, so any that reach here are leftovers:
/// - 4 means the token was reset and still has no questions for the query.
///   With a token the API answers 4, not 1, when the category and difficulty
///   do not have enough questions, so it maps to [NoResultsException].
/// - 3 means a new token could not be obtained: [ServerException].
///
/// Unknown codes map to [ServerException].
ApiException? mapResponseCode(int code) => switch (code) {
  0 => null,
  1 || 4 => const NoResultsException(),
  2 => const InvalidRequestException(),
  5 => const RateLimitException(),
  _ => const ServerException(),
};

/// Converts any [DioException] into an [ApiException].
///
/// An [ApiException] already stored in [DioException.error] is returned as is.
/// Otherwise the mapping follows [DioException.type] (and the HTTP status for
/// bad responses). A `cancel` maps to a [ServerException] only so the function
/// is total; the [ErrorMappingInterceptor] never maps cancels, and callers
/// should check for [DioExceptionType.cancel] themselves first.
ApiException mapDioException(DioException e) {
  final error = e.error;
  if (error is ApiException) return error;
  switch (e.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
      return const ApiTimeoutException();
    case DioExceptionType.connectionError:
      return const NoConnectionException();
    case DioExceptionType.badResponse:
      final status = e.response?.statusCode;
      return switch (status) {
        429 => const RateLimitException(),
        400 => const InvalidRequestException(),
        _ => ServerException(statusCode: status),
      };
    case DioExceptionType.unknown:
      // Connection lost while the body was being read.
      if (error is SocketException || error is HttpException) {
        return const NoConnectionException();
      }
      return const ServerException();
    case DioExceptionType.badCertificate:
    case DioExceptionType.cancel:
      return const ServerException();
  }
}

/// Turns failures into friendly [ApiException]s carried by
/// [DioException.error].
///
/// Screens and repositories then show a clear message instead of a raw Dio
/// error. Two kinds of failure are mapped:
/// - transport and HTTP errors (timeouts, no connection, 400, 429, 5xx),
///   using [mapDioException];
/// - Open Trivia DB failures reported as HTTP 200 with a non-zero
///   `response_code` in the body, using [mapResponseCode]. These responses are
///   rejected as a [DioExceptionType.badResponse].
///
/// Order: add it after the token interceptor, and put the retry interceptor
/// (added later) before it. Dio runs every `onError` in list order, so the
/// retry interceptor sees transport and HTTP errors raw, but it also sees the
/// `response_code` rejections made here (HTTP 200, `badResponse`, with an
/// [ApiException] in `error`): it must check `err.error is ApiException`, and
/// only [RateLimitException] among those is worth retrying. Callers can unwrap
/// any [DioException] with [mapDioException]. Cancelled requests are left
/// untouched. The interceptor never ends the chain, so interceptors after it
/// (such as the dev logger) still run.
class ErrorMappingInterceptor extends Interceptor {
  /// Creates the interceptor.
  ErrorMappingInterceptor();

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    ApiException? mapped;
    try {
      final data = response.data;
      if (data is Map) {
        final code = data['response_code'];
        if (code is int) mapped = mapResponseCode(code);
      }
    } catch (_) {
      mapped = null;
    }
    if (mapped == null) {
      handler.next(response);
      return;
    }
    handler.reject(
      DioException(
        requestOptions: response.requestOptions,
        response: response,
        type: DioExceptionType.badResponse,
        error: mapped,
        message: mapped.message,
      ),
      true,
    );
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    DioException result = err;
    try {
      if (err.type != DioExceptionType.cancel && err.error is! ApiException) {
        final mapped = mapDioException(err);
        result = err.copyWith(error: mapped, message: mapped.message);
      }
    } catch (_) {
      result = err;
    }
    handler.next(result);
  }
}
