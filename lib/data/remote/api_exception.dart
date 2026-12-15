/// Base type for errors thrown by the data layer.
///
/// The error-mapping interceptor converts raw Dio errors and Open Trivia DB
/// `response_code` values into these types, so screens can show friendly
/// messages instead of raw Dio errors. The class is sealed so that switches
/// over it are exhaustive.
///
/// Response codes 3 and 4 (token not found / token empty) are handled by the
/// token interceptor first. A 4 that is still there after a reset means there
/// are not enough questions ([NoResultsException]); a 3 that is still there
/// means no new token could be fetched ([ServerException]).
sealed class ApiException implements Exception {
  /// Creates an exception with a user-friendly [message].
  const ApiException(this.message);

  /// A message that is safe to show to the user.
  final String message;

  @override
  String toString() => message;
}

/// Thrown when the device has no network connection.
final class NoConnectionException extends ApiException {
  /// Creates a [NoConnectionException].
  const NoConnectionException([
    super.message = 'No internet connection. Check your network and try again.',
  ]);
}

/// Thrown when a request times out (connect, send or receive).
final class ApiTimeoutException extends ApiException {
  /// Creates an [ApiTimeoutException].
  const ApiTimeoutException([
    super.message = 'The server took too long to respond. Please try again.',
  ]);
}

/// Thrown when the API returns `response_code` 1 (no results).
final class NoResultsException extends ApiException {
  /// Creates a [NoResultsException].
  const NoResultsException([
    super.message =
        'Not enough questions for this category and difficulty. '
        'Try another combination.',
  ]);
}

/// Thrown when the API returns `response_code` 2 (invalid parameter).
final class InvalidRequestException extends ApiException {
  /// Creates an [InvalidRequestException].
  const InvalidRequestException([
    super.message = 'Something was wrong with the request. Please try again.',
  ]);
}

/// Thrown when the API returns `response_code` 5 (rate limit).
final class RateLimitException extends ApiException {
  /// Creates a [RateLimitException].
  const RateLimitException([
    super.message =
        'Too many requests. Please wait a few seconds and try again.',
  ]);
}

/// Thrown for 5xx responses or any unexpected failure.
final class ServerException extends ApiException {
  /// Creates a [ServerException], optionally with the HTTP [statusCode].
  const ServerException({
    String message = 'Something went wrong. Please try again later.',
    this.statusCode,
  }) : super(message);

  /// The HTTP status code, if one was received.
  final int? statusCode;
}
