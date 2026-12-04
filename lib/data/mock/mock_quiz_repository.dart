import '../models/category.dart';
import '../models/daily_challenge.dart';
import '../models/difficulty.dart';
import '../models/question.dart';
import '../repositories/quiz_repository.dart';
import 'mock_data.dart';
import 'mock_delay.dart';

/// [QuizRepository] backed by [MockData].
class MockQuizRepository implements QuizRepository {
  @override
  Future<List<Category>> getCategories() async {
    await simulateNetworkDelay();
    return MockData.categories;
  }

  /// Behaves like Open Trivia DB: questions never mix categories.
  ///
  /// With a [categoryId], only that category is used (an unknown id yields an
  /// empty list). The requested [difficulty] is preferred; if there are not
  /// enough, the same category's other difficulties fill the rest. If it is
  /// still short, fewer than [amount] questions are returned. Without a
  /// [categoryId], any category is used with the same difficulty preference.
  /// Each batch is shuffled before taking, so equal filters do not always
  /// return the same first questions.
  @override
  Future<List<Question>> getQuestions({
    int? categoryId,
    Difficulty? difficulty,
    int amount = 10,
  }) async {
    await simulateNetworkDelay();
    var pool = MockData.questions;
    if (categoryId != null) {
      final matches = MockData.categories.where((c) => c.id == categoryId);
      if (matches.isEmpty) return const [];
      final name = matches.first.name;
      pool = pool.where((q) => q.category == name).toList();
    }

    final preferred = [
      ...pool.where((q) => difficulty == null || q.difficulty == difficulty),
    ]..shuffle();
    final others = [
      ...pool.where((q) => difficulty != null && q.difficulty != difficulty),
    ]..shuffle();

    return [...preferred, ...others].take(amount).toList()..shuffle();
  }

  @override
  Future<DailyChallenge> getDailyChallenge() async {
    await simulateNetworkDelay();
    final now = DateTime.now();
    return DailyChallenge(
      date: DateTime(now.year, now.month, now.day),
      categoryId: 17,
      category: 'Science & Nature',
      difficulty: Difficulty.medium,
      questionCount: 10,
      isCompleted: false,
    );
  }
}
