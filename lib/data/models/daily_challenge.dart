import 'difficulty.dart';

/// Today's featured challenge.
class DailyChallenge {
  const DailyChallenge({
    required this.date,
    required this.categoryId,
    required this.category,
    required this.difficulty,
    required this.questionCount,
    this.isCompleted = false,
  });

  final DateTime date;
  final int categoryId;
  final String category;
  final Difficulty difficulty;
  final int questionCount;
  final bool isCompleted;

  DailyChallenge copyWith({bool? isCompleted}) => DailyChallenge(
    date: date,
    categoryId: categoryId,
    category: category,
    difficulty: difficulty,
    questionCount: questionCount,
    isCompleted: isCompleted ?? this.isCompleted,
  );

  @override
  bool operator ==(Object other) =>
      other is DailyChallenge &&
      other.date == date &&
      other.categoryId == categoryId &&
      other.difficulty == difficulty &&
      other.questionCount == questionCount &&
      other.isCompleted == isCompleted;

  @override
  int get hashCode =>
      Object.hash(date, categoryId, difficulty, questionCount, isCompleted);
}
