import 'package:dio/dio.dart';

import '../models/category.dart';
import '../models/difficulty.dart';
import '../models/question.dart';
import 'api_exception.dart';
import 'interceptors/error_mapping_interceptor.dart';

/// Open Trivia DB data source.
///
/// Uses the shared main [Dio] (with all interceptors). Callers only see
/// [ApiException]s; a request cancelled through its [CancelToken] is rethrown
/// as a [DioException] with type [DioExceptionType.cancel]. A non-zero
/// `response_code` is also checked here, so the contract holds even on a Dio
/// without the error-mapping interceptor.
class TriviaApi {
  /// Creates the data source on top of a configured [Dio].
  TriviaApi(this._dio);

  final Dio _dio;

  /// Fetches all trivia categories.
  Future<List<Category>> getCategories({CancelToken? cancelToken}) async {
    final data = await _get('/api_category.php', cancelToken: cancelToken);
    return _parse(() {
      final list = _asMap(data)['trivia_categories'] as List;
      return [
        for (final c in list) Category.fromJson(c as Map<String, dynamic>),
      ];
    });
  }

  /// Fetches up to [amount] (clamped to 1..50) multiple-choice questions,
  /// optionally filtered by [categoryId] and [difficulty].
  Future<List<Question>> getQuestions({
    int amount = 10,
    int? categoryId,
    Difficulty? difficulty,
    CancelToken? cancelToken,
  }) async {
    final data = await _get(
      '/api.php',
      queryParameters: {
        'amount': amount.clamp(1, 50),
        'type': 'multiple',
        'encode': 'url3986',
        'category': ?categoryId,
        'difficulty': ?difficulty?.apiValue,
      },
      cancelToken: cancelToken,
    );
    return _parse(() {
      final body = _asMap(data);
      final code = body['response_code'];
      final failure = code is int ? mapResponseCode(code) : null;
      if (failure != null) throw failure;
      final list = body['results'] as List;
      return [
        for (final q in list) Question.fromApiJson(q as Map<String, dynamic>),
      ];
    });
  }

  Future<Object?> _get(
    String path, {
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<Object?>(
        path,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
      );
      return response.data;
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) rethrow;
      throw mapDioException(e);
    }
  }

  Map<String, dynamic> _asMap(Object? data) =>
      data is Map<String, dynamic> ? data : throw const FormatException();

  /// Runs [parse], turning malformed data into a [ServerException].
  T _parse<T>(T Function() parse) {
    try {
      return parse();
    } on FormatException {
      throw const ServerException();
    } on TypeError {
      throw const ServerException();
    } on ArgumentError {
      // Uri.decodeComponent rejects broken percent-encoding this way.
      throw const ServerException();
    }
  }
}
