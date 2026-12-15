import 'package:flutter/foundation.dart' show debugPrint;

import '../local/category_dao.dart';
import '../local/question_cache_dao.dart';
import '../models/category.dart';
import '../models/daily_challenge.dart';
import '../models/difficulty.dart';
import '../models/question.dart';
import '../remote/api_exception.dart';
import '../remote/trivia_api.dart';
import '../sync/connectivity_service.dart';
import 'quiz_repository.dart';

/// Real [QuizRepository]: Open Trivia DB first, SQLite cache as a fallback.
///
/// Every successful API answer is saved to SQLite. When the device is offline
/// or the API fails, the saved copy is used, so the game still works.
class ApiQuizRepository implements QuizRepository {
  /// Creates the repository. [now] can be replaced in tests.
  ApiQuizRepository({
    required this._api,
    required this._categoryDao,
    required this._questionDao,
    required this._connectivity,
    this._now = DateTime.now,
  });

  final TriviaApi _api;
  final CategoryDao _categoryDao;
  final QuestionCacheDao _questionDao;
  final ConnectivityService _connectivity;
  final DateTime Function() _now;

  /// Order used when filling a request from the cache and no difficulty is
  /// preferred.
  static const _difficultyOrder = [
    Difficulty.easy,
    Difficulty.medium,
    Difficulty.hard,
  ];

  /// Categories fetched from the API this session. Kept in memory so the
  /// network is asked at most once (the rate limiter spaces requests 5 s).
  List<Category>? _categories;

  /// isOnline is false until the first check finishes, so we only skip the
  /// network when we are sure the device is offline.
  bool get _offline => _connectivity.isOffline;

  /// Returns the categories from the API (and caches them), asking the API
  /// at most once per session. If the API fails
  /// or the device is offline, returns the cached ones. Throws the original
  /// error only when the cache is empty too.
  @override
  Future<List<Category>> getCategories() async {
    final inMemory = _categories;
    if (inMemory != null) return inMemory;

    final ApiException error;
    if (_offline) {
      error = const NoConnectionException();
    } else {
      try {
        final categories = await _api.getCategories();
        await _tryCache(() => _categoryDao.saveAll(categories));
        _categories = categories;
        return categories;
      } on ApiException catch (e) {
        error = e;
      }
    }
    final cached = await _readCachedCategories();
    if (cached.isEmpty) throw error;
    return cached;
  }

  /// Returns up to [amount] questions. Online they come from the API and are
  /// cached; otherwise they come from the cache. Throws the original error if
  /// the cache has nothing either.
  @override
  Future<List<Question>> getQuestions({
    int? categoryId,
    Difficulty? difficulty,
    int amount = 10,
  }) async {
    final ApiException error;
    if (_offline) {
      error = const NoConnectionException();
    } else {
      try {
        final questions = await _api.getQuestions(
          amount: amount,
          categoryId: categoryId,
          difficulty: difficulty,
        );
        await _tryCache(() => _cacheQuestions(questions, categoryId));
        return questions;
      } on ApiException catch (e) {
        // Includes NoResultsException: the cache may still have some.
        error = e;
      }
    }
    final cached = await _questionsFromCache(categoryId, difficulty, amount);
    if (cached.isEmpty) throw error;
    return cached;
  }

  /// Today's challenge: the category is picked from the date, so every
  /// device shows the same one on the same day.
  ///
  /// Completion tracking belongs to the stats/sync code, so [isCompleted] is
  /// always false here.
  @override
  Future<DailyChallenge> getDailyChallenge() async {
    final categories = [...await getCategories()]
      ..sort((a, b) => a.id.compareTo(b.id));
    if (categories.isEmpty) throw const ServerException();

    final now = _now();
    // Local midnight of today, as the mock does.
    final today = DateTime(now.year, now.month, now.day);
    // Whole days since 1970 using UTC so daylight saving cannot shift it.
    final days = DateTime.utc(
      today.year,
      today.month,
      today.day,
    ).difference(DateTime.utc(1970)).inDays;
    final category = categories[days % categories.length];

    return DailyChallenge(
      date: today,
      categoryId: category.id,
      category: category.name,
      difficulty: Difficulty.medium,
      questionCount: 10,
      isCompleted: false,
    );
  }

  /// Saves [questions] to SQLite. cached_questions has a foreign key to the
  /// categories table, so a question is only saved when its category is
  /// already cached. With a [categoryId] that id must be cached; without one
  /// the id is looked up from the question's category name. Questions whose
  /// category is not cached are skipped. No network call is made here.
  Future<void> _cacheQuestions(
    List<Question> questions,
    int? categoryId,
  ) async {
    final categories = await _categoryDao.getAll();
    if (categories.isEmpty) {
      debugPrint('No cached categories, skipping question caching');
      return;
    }

    if (categoryId != null) {
      if (!categories.any((c) => c.id == categoryId)) {
        debugPrint('Category $categoryId is not cached, skipping questions');
        return;
      }
      await _questionDao.saveQuestions(questions, categoryId: categoryId);
      return;
    }

    final idByName = {for (final c in categories) c.name: c.id};

    // Group the questions by category id, then save each group.
    final groups = <int, List<Question>>{};
    for (final question in questions) {
      final id = idByName[question.category];
      if (id != null) (groups[id] ??= []).add(question);
    }
    for (final entry in groups.entries) {
      await _questionDao.saveQuestions(entry.value, categoryId: entry.key);
    }
  }

  /// Collects up to [amount] unused cached questions. The preferred
  /// difficulty is tried first, then the others of the same category.
  /// A null [categoryId] means any cached category that has questions left.
  Future<List<Question>> _questionsFromCache(
    int? categoryId,
    Difficulty? difficulty,
    int amount,
  ) async {
    try {
      final difficulties = [
        ?difficulty,
        for (final d in _difficultyOrder)
          if (d != difficulty) d,
      ];
      final categoryIds = <int>[];
      if (categoryId != null) {
        categoryIds.add(categoryId);
      } else {
        final cached = await _categoryDao.getAll();
        // Prefer categories that still have unused questions.
        for (final c in cached) {
          if (await _hasUnused(c.id, difficulties)) categoryIds.add(c.id);
        }
        // Everything used: try all, so takeUnused can restart a cycle.
        if (categoryIds.isEmpty) {
          for (final c in cached) {
            categoryIds.add(c.id);
          }
        }
      }

      final result = <Question>[];
      for (final id in categoryIds) {
        for (final d in difficulties) {
          final missing = amount - result.length;
          if (missing <= 0) return result;
          result.addAll(await _questionDao.takeUnused(id, d, missing));
        }
      }
      return result;
    } catch (e) {
      // A broken cache just means "nothing cached"; the caller rethrows the
      // original network error.
      debugPrint('Question cache read failed: $e');
      return const [];
    }
  }

  Future<bool> _hasUnused(int categoryId, List<Difficulty> difficulties) async {
    for (final d in difficulties) {
      if (await _questionDao.countUnused(categoryId, d) > 0) return true;
    }
    return false;
  }

  Future<List<Category>> _readCachedCategories() async {
    try {
      return await _categoryDao.getAll();
    } catch (e) {
      debugPrint('Category cache read failed: $e');
      return const [];
    }
  }

  /// Runs a cache write and ignores failures: caching must never break the
  /// game. (ApiException from fetching categories inside is ignored too.)
  Future<void> _tryCache(Future<void> Function() write) async {
    try {
      await write();
    } catch (e) {
      debugPrint('Cache write failed: $e');
    }
  }
}
