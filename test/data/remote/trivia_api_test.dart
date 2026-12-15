import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/models/category.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/data/remote/api_exception.dart';
import 'package:quiz_arena/data/remote/interceptors/error_mapping_interceptor.dart';
import 'package:quiz_arena/data/remote/trivia_api.dart';

/// Records requests and answers with a canned status/body, or throws [error].
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter({this.body = '', this.status = 200, this.error});

  final String body;
  final int status;
  final Object? error;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final e = error;
    if (e != null) throw e;
    return ResponseBody.fromString(
      body,
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> _question({List<String>? wrong}) => {
  'category': 'Science%20%26%20Nature',
  'type': 'multiple',
  'difficulty': 'hard',
  'question': 'What%20is%20%22H2O%22%3F',
  'correct_answer': 'Water',
  'incorrect_answers': wrong ?? ['Fire', 'Air%20%26%20Wind', 'Earth'],
};

String _results(List<Map<String, dynamic>> r, {int code = 0}) =>
    jsonEncode({'response_code': code, 'results': r});

(TriviaApi, _FakeAdapter) _api(_FakeAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
    ..httpClientAdapter = adapter
    ..interceptors.add(ErrorMappingInterceptor());
  return (TriviaApi(dio), adapter);
}

void main() {
  group('getQuestions request', () {
    test('sends all parameters when given', () async {
      final (api, adapter) = _api(_FakeAdapter(body: _results([])));
      await api.getQuestions(
        amount: 7,
        categoryId: 17,
        difficulty: Difficulty.hard,
      );
      final r = adapter.requests.single;
      expect(r.path, '/api.php');
      expect(r.queryParameters, {
        'amount': 7,
        'type': 'multiple',
        'encode': 'url3986',
        'category': 17,
        'difficulty': 'hard',
      });
    });

    test('omits category and difficulty when null', () async {
      final (api, adapter) = _api(_FakeAdapter(body: _results([])));
      await api.getQuestions();
      final q = adapter.requests.single.queryParameters;
      expect(q['amount'], 10);
      expect(q.containsKey('category'), isFalse);
      expect(q.containsKey('difficulty'), isFalse);
    });

    test('clamps amount to 1..50', () async {
      final (api, adapter) = _api(_FakeAdapter(body: _results([])));
      await api.getQuestions(amount: 0);
      await api.getQuestions(amount: 99);
      expect(adapter.requests[0].queryParameters['amount'], 1);
      expect(adapter.requests[1].queryParameters['amount'], 50);
    });
  });

  group('getQuestions parsing', () {
    test('decodes url3986 text', () async {
      final (api, _) = _api(_FakeAdapter(body: _results([_question()])));
      final q = (await api.getQuestions()).single;
      expect(q.text, 'What is "H2O"?');
      expect(q.category, 'Science & Nature');
      expect(q.correctAnswer, 'Water');
      expect(q.incorrectAnswers, ['Fire', 'Air & Wind', 'Earth']);
      expect(q.difficulty, Difficulty.hard);
    });

    test('empty results give an empty list', () async {
      final (api, _) = _api(_FakeAdapter(body: _results([])));
      expect(await api.getQuestions(), isEmpty);
    });
  });

  group('getCategories', () {
    test('parses categories from /api_category.php', () async {
      final (api, adapter) = _api(
        _FakeAdapter(
          body: jsonEncode({
            'trivia_categories': [
              {'id': 9, 'name': 'General Knowledge'},
              {'id': 17, 'name': 'Science & Nature'},
            ],
          }),
        ),
      );
      final cats = await api.getCategories();
      expect(adapter.requests.single.path, '/api_category.php');
      expect(cats, const [
        Category(id: 9, name: 'General Knowledge'),
        Category(id: 17, name: 'Science & Nature'),
      ]);
    });
  });

  group('errors', () {
    test('response_code 1 gives NoResultsException', () async {
      final (api, _) = _api(_FakeAdapter(body: _results([], code: 1)));
      expect(api.getQuestions(), throwsA(isA<NoResultsException>()));
    });

    test('connection error gives NoConnectionException', () async {
      final (api, _) = _api(
        _FakeAdapter(
          error: DioException(
            requestOptions: RequestOptions(path: '/api.php'),
            type: DioExceptionType.connectionError,
          ),
        ),
      );
      expect(api.getQuestions(), throwsA(isA<NoConnectionException>()));
    });

    test('HTTP 500 gives ServerException with status code', () async {
      final (api, _) = _api(_FakeAdapter(status: 500, body: '{}'));
      expect(
        api.getQuestions(),
        throwsA(
          isA<ServerException>().having((e) => e.statusCode, 'status', 500),
        ),
      );
    });

    test('a cancelled token is rethrown as a cancel DioException', () async {
      final adapter = _FakeAdapter(body: _results([_question()]));
      final (api, _) = _api(adapter);
      final token = CancelToken()..cancel();
      await expectLater(
        api.getQuestions(cancelToken: token),
        throwsA(
          isA<DioException>().having(
            (e) => e.type,
            'type',
            DioExceptionType.cancel,
          ),
        ),
      );
      expect(adapter.requests, isEmpty);
    });

    test('response_code is checked even without the interceptor', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
        ..httpClientAdapter = _FakeAdapter(body: _results([], code: 1));
      await expectLater(
        TriviaApi(dio).getQuestions(),
        throwsA(isA<NoResultsException>()),
      );
    });
  });

  group('malformed bodies give ServerException', () {
    Future<void> expectServer(
      String body,
      Future<Object?> Function(TriviaApi) call,
    ) {
      final (api, _) = _api(_FakeAdapter(body: body));
      return expectLater(call(api), throwsA(isA<ServerException>()));
    }

    test('missing results', () {
      return expectServer('{"response_code":0}', (a) => a.getQuestions());
    });

    test('question with 2 incorrect answers', () {
      return expectServer(
        _results([
          _question(wrong: ['a', 'b']),
        ]),
        (a) => a.getQuestions(),
      );
    });

    test('broken percent-encoding', () {
      return expectServer(
        _results([
          _question(wrong: ['a%E0%A4%A', 'b', 'c']),
        ]),
        (a) => a.getQuestions(),
      );
    });

    test('missing trivia_categories', () {
      return expectServer('{}', (a) => a.getCategories());
    });

    test('non-map body', () {
      return expectServer('[1,2]', (a) => a.getQuestions());
    });
  });
}
