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

  /// Filters by category and difficulty. If too few match, relaxes the
  /// difficulty first, then the category, so the player still gets [amount]
  /// questions (or all that exist).
  @override
  Future<List<Question>> getQuestions({
    int? categoryId,
    Difficulty? difficulty,
    int amount = 10,
  }) async {
    await simulateNetworkDelay();
    // An unknown categoryId leaves this null, i.e. falls back to any category.
    String? categoryName;
    if (categoryId != null) {
      for (final c in MockData.categories) {
        if (c.id == categoryId) categoryName = c.name;
      }
    }
    bool inCategory(Question q) =>
        categoryName == null || q.category == categoryName;
    bool inDifficulty(Question q) =>
        difficulty == null || q.difficulty == difficulty;

    final picked = <Question>[];
    // Each batch is shuffled before taking, so equal filters do not always
    // return the same first questions.
    void fill(bool Function(Question) test) {
      if (picked.length >= amount) return;
      final batch =
          MockData.questions
              .where((q) => test(q) && !picked.contains(q))
              .toList()
            ..shuffle();
      picked.addAll(batch);
    }

    fill((q) => inCategory(q) && inDifficulty(q));
    fill(inCategory);
    fill(inDifficulty);
    fill((_) => true);

    return picked.take(amount).toList()..shuffle();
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
