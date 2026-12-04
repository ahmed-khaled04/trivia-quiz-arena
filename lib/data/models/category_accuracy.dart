/// Correct vs total answers in one category (for accuracy charts).
class CategoryAccuracy {
  const CategoryAccuracy({
    required this.categoryName,
    required this.correct,
    required this.total,
  });

  final String categoryName;
  final int correct;
  final int total;

  /// Fraction of correct answers from 0.0 to 1.0.
  double get accuracy => total == 0 ? 0 : correct / total;

  @override
  bool operator ==(Object other) =>
      other is CategoryAccuracy &&
      other.categoryName == categoryName &&
      other.correct == correct &&
      other.total == total;

  @override
  int get hashCode => Object.hash(categoryName, correct, total);
}
