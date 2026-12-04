import '../models/category.dart';
import '../models/daily_challenge.dart';
import '../models/difficulty.dart';
import '../models/question.dart';

/// Provides categories, questions and the daily challenge.
abstract interface class QuizRepository {
  Future<List<Category>> getCategories();

  /// Returns up to [amount] questions. A null [categoryId] or [difficulty]
  /// means "any".
  Future<List<Question>> getQuestions({
    int? categoryId,
    Difficulty? difficulty,
    int amount = 10,
  });

  Future<DailyChallenge> getDailyChallenge();
}
