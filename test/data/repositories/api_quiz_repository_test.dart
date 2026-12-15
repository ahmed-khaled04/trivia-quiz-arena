import 'package:dio/dio.dart' show CancelToken;
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/local/category_dao.dart';
import 'package:quiz_arena/data/local/question_cache_dao.dart';
import 'package:quiz_arena/data/models/category.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/data/models/question.dart';
import 'package:quiz_arena/data/remote/api_exception.dart';
import 'package:quiz_arena/data/remote/trivia_api.dart';
import 'package:quiz_arena/data/repositories/api_quiz_repository.dart';
import 'package:quiz_arena/data/sync/connectivity_service.dart';

const _science = Category(id: 17, name: 'Science & Nature');
const _history = Category(id: 23, name: 'History');

Question _q(String id, String category, Difficulty d) => Question(
  id: id,
  category: category,
  difficulty: d,
  text: 'Question $id?',
  correctAnswer: 'a',
  incorrectAnswers: const ['b', 'c', 'd'],
);

/// Fake API: returns the given lists, or throws [error] when it is set.
class _FakeApi implements TriviaApi {
  List<Category> categories = [_science, _history];
  List<Question> questions = [];
  ApiException? error;
  int categoryCalls = 0;
  int questionCalls = 0;

  @override
  Future<List<Category>> getCategories({CancelToken? cancelToken}) async {
    categoryCalls++;
    if (error != null) throw error!;
    return categories;
  }

  @override
  Future<List<Question>> getQuestions({
    int amount = 10,
    int? categoryId,
    Difficulty? difficulty,
    CancelToken? cancelToken,
  }) async {
    questionCalls++;
    if (error != null) throw error!;
    return questions;
  }
}

class _FakeCategoryDao implements CategoryDao {
  final saved = <Category>[];
  bool failOnSave = false;

  @override
  Future<void> saveAll(
    Iterable<Category> categories, {
    DateTime? fetchedAt,
  }) async {
    if (failOnSave) throw StateError('disk full');
    saved
      ..clear()
      ..addAll(categories);
  }

  @override
  Future<List<Category>> getAll() async => List.of(saved);
}

/// In-memory cache that copies the real DAO: takeUnused marks questions as
/// used, and restarts the cycle only when the whole category is used.
class _FakeQuestionDao implements QuestionCacheDao {
  /// categoryId -> questions saved for it.
  final stored = <int, List<Question>>{};
  final used = <String>{};

  List<Question> _unused(int categoryId, Difficulty? d) => [
    for (final q in stored[categoryId] ?? <Question>[])
      if (!used.contains(q.id) && (d == null || q.difficulty == d)) q,
  ];

  @override
  Future<void> saveQuestions(
    Iterable<Question> questions, {
    required int categoryId,
    DateTime? fetchedAt,
  }) async {
    stored.putIfAbsent(categoryId, () => []).addAll(questions);
  }

  @override
  Future<int> countUnused(int categoryId, Difficulty difficulty) async =>
      _unused(categoryId, difficulty).length;

  @override
  Future<List<Question>> takeUnused(
    int categoryId,
    Difficulty difficulty,
    int amount,
  ) async {
    var taken = _unused(categoryId, difficulty).take(amount).toList();
    if (taken.isEmpty && _unused(categoryId, null).isEmpty) {
      // Whole category used: start a new cycle.
      used.removeAll((stored[categoryId] ?? []).map((q) => q.id));
      taken = _unused(categoryId, difficulty).take(amount).toList();
    }
    used.addAll(taken.map((q) => q.id));
    return taken;
  }
}

/// Real ConnectivityService on a fake plugin (same approach as the sync tests).
class _FakeConnectivity implements Connectivity {
  _FakeConnectivity(this.snapshot);
  final List<ConnectivityResult> snapshot;

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async => snapshot;

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      const Stream.empty();
}

Future<ConnectivityService> _connectivity({required bool online}) async {
  final service = ConnectivityService(
    connectivity: _FakeConnectivity([
      online ? ConnectivityResult.wifi : ConnectivityResult.none,
    ]),
  );
  addTearDown(service.dispose);
  await service.initialized;
  return service;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeApi api;
  late _FakeCategoryDao categoryDao;
  late _FakeQuestionDao questionDao;

  setUp(() {
    api = _FakeApi();
    categoryDao = _FakeCategoryDao();
    questionDao = _FakeQuestionDao();
  });

  Future<ApiQuizRepository> build({
    bool online = true,
    DateTime Function()? now,
  }) async => ApiQuizRepository(
    api: api,
    categoryDao: categoryDao,
    questionDao: questionDao,
    connectivity: await _connectivity(online: online),
    now: now ?? DateTime.now,
  );

  group('getCategories', () {
    test('online returns API data and caches it', () async {
      final repo = await build();
      expect(await repo.getCategories(), [_science, _history]);
      expect(categoryDao.saved, [_science, _history]);
    });

    test('API error falls back to cached categories', () async {
      categoryDao.saved.add(_science);
      api.error = const ServerException();
      final repo = await build();
      expect(await repo.getCategories(), [_science]);
    });

    test('API is asked only once per session', () async {
      final repo = await build();
      await repo.getCategories();
      await repo.getCategories();
      expect(api.categoryCalls, 1);
    });

    test('offline skips the network and uses the cache', () async {
      categoryDao.saved.add(_history);
      final repo = await build(online: false);
      expect(await repo.getCategories(), [_history]);
      expect(api.categoryCalls, 0);
    });

    test('offline with empty cache throws NoConnectionException', () async {
      final repo = await build(online: false);
      expect(repo.getCategories(), throwsA(isA<NoConnectionException>()));
    });

    test('API error with empty cache rethrows the API error', () async {
      api.error = const ApiTimeoutException();
      final repo = await build();
      expect(repo.getCategories(), throwsA(isA<ApiTimeoutException>()));
    });
  });

  group('getQuestions', () {
    test(
      'online with category returns API questions and caches them',
      () async {
        categoryDao.saved.add(_history);
        api.questions = [_q('1', 'History', Difficulty.easy)];
        final repo = await build();
        final result = await repo.getQuestions(categoryId: 23);
        expect(result, api.questions);
        expect(questionDao.stored[23], api.questions);
      },
    );

    test('caching is skipped when the category is not cached', () async {
      categoryDao.saved.add(_science); // 23 (History) is missing
      api.questions = [_q('1', 'History', Difficulty.easy)];
      final repo = await build();
      expect(await repo.getQuestions(categoryId: 23), api.questions);
      expect(questionDao.stored, isEmpty);
    });

    test('caching makes no extra network call for categories', () async {
      api.questions = [_q('1', 'History', Difficulty.easy)];
      final repo = await build();
      await repo.getQuestions(); // categories cache is empty
      expect(api.categoryCalls, 0);
      expect(questionDao.stored, isEmpty);
    });

    test('null category maps question category names to ids', () async {
      api.questions = [
        _q('1', 'History', Difficulty.easy),
        _q('2', 'Science & Nature', Difficulty.easy),
        _q('3', 'Unknown', Difficulty.easy), // skipped
      ];
      categoryDao.saved.addAll([_science, _history]);
      final repo = await build();
      await repo.getQuestions();
      expect(questionDao.stored[23]!.map((q) => q.id), ['1']);
      expect(questionDao.stored[17]!.map((q) => q.id), ['2']);
      expect(questionDao.stored.length, 2);
    });

    test('a cache write failure does not break the game', () async {
      categoryDao.failOnSave = true;
      api.questions = [_q('1', 'History', Difficulty.easy)];
      final repo = await build();
      expect(await repo.getQuestions(), api.questions);
    });

    test('API error falls back to the cache', () async {
      questionDao.stored[23] = [_q('1', 'History', Difficulty.hard)];
      api.error = const RateLimitException();
      final repo = await build();
      final result = await repo.getQuestions(
        categoryId: 23,
        difficulty: Difficulty.hard,
        amount: 5,
      );
      expect(result.map((q) => q.id), ['1']);
    });

    test('NoResultsException also tries the cache', () async {
      questionDao.stored[23] = [_q('1', 'History', Difficulty.easy)];
      api.error = const NoResultsException();
      final repo = await build();
      final result = await repo.getQuestions(
        categoryId: 23,
        difficulty: Difficulty.easy,
      );
      expect(result.length, 1);
    });

    test('offline skips the network', () async {
      questionDao.stored[23] = [_q('1', 'History', Difficulty.easy)];
      final repo = await build(online: false);
      final result = await repo.getQuestions(
        categoryId: 23,
        difficulty: Difficulty.easy,
      );
      expect(result.length, 1);
      expect(api.questionCalls, 0);
    });

    test('preferred difficulty first, then fills from the others', () async {
      questionDao.stored[23] = [
        _q('e1', 'History', Difficulty.easy),
        _q('h1', 'History', Difficulty.hard),
        _q('m1', 'History', Difficulty.medium),
      ];
      final repo = await build(online: false);
      final result = await repo.getQuestions(
        categoryId: 23,
        difficulty: Difficulty.hard,
        amount: 3,
      );
      expect(result.map((q) => q.id), ['h1', 'e1', 'm1']);
    });

    test('null category and difficulty use cached categories', () async {
      categoryDao.saved.addAll([_science, _history]);
      questionDao.stored[23] = [
        _q('m1', 'History', Difficulty.medium),
        _q('e1', 'History', Difficulty.easy),
      ];
      final repo = await build(online: false);
      final result = await repo.getQuestions(amount: 2);
      // Science has nothing cached, so everything comes from History;
      // easy is tried before medium.
      expect(result.map((q) => q.id), ['e1', 'm1']);
    });

    test('offline any-category restarts a cycle when all are used', () async {
      categoryDao.saved.addAll([_science, _history]);
      questionDao.stored[23] = [_q('e1', 'History', Difficulty.easy)];
      questionDao.used.add('e1');
      final repo = await build(online: false);
      final result = await repo.getQuestions(amount: 1);
      expect(result.map((q) => q.id), ['e1']);
    });

    test('offline with empty cache throws NoConnectionException', () async {
      final repo = await build(online: false);
      expect(repo.getQuestions(), throwsA(isA<NoConnectionException>()));
    });

    test('API error with empty cache rethrows the API error', () async {
      api.error = const ServerException();
      final repo = await build();
      expect(
        repo.getQuestions(categoryId: 23),
        throwsA(isA<ServerException>()),
      );
    });
  });

  group('getDailyChallenge', () {
    test('is deterministic for a fixed date', () async {
      final fixed = DateTime(2026, 3, 10, 15, 30);
      final a = await (await build(now: () => fixed)).getDailyChallenge();
      final b = await (await build(now: () => fixed)).getDailyChallenge();
      expect(a, b);
      expect(a.date, DateTime(2026, 3, 10));
      expect(a.difficulty, Difficulty.medium);
      expect(a.questionCount, 10);
      expect(a.isCompleted, isFalse);

      // Same formula as the repository: days since 1970 modulo categories.
      final days = DateTime.utc(
        2026,
        3,
        10,
      ).difference(DateTime.utc(1970)).inDays;
      final expected = [_science, _history][days % 2];
      expect(a.categoryId, expected.id);
      expect(a.category, expected.name);
    });

    test('changes category on the next day', () async {
      final day1 = await (await build(now: () => DateTime(2026, 3, 10)))
          .getDailyChallenge();
      final day2 = await (await build(now: () => DateTime(2026, 3, 11)))
          .getDailyChallenge();
      expect(day1.categoryId, isNot(day2.categoryId));
    });
  });
}
