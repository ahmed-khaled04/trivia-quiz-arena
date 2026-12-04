import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/mock/mock_data.dart';
import 'package:quiz_arena/data/mock/mock_quiz_repository.dart';
import 'package:quiz_arena/data/models/difficulty.dart';

void main() {
  final repo = MockQuizRepository();

  test('a category request returns only that category', () async {
    for (final c in MockData.categories) {
      final qs = await repo.getQuestions(
        categoryId: c.id,
        difficulty: Difficulty.easy,
        amount: 10,
      );
      expect(qs, isNotEmpty);
      expect(qs.every((q) => q.category == c.name), isTrue, reason: c.name);
    }
  });

  test('amount is honoured when enough questions exist', () async {
    final qs = await repo.getQuestions(
      categoryId: 21,
      difficulty: Difficulty.hard,
      amount: 12,
    );
    expect(qs, hasLength(12));
    expect(qs.map((q) => q.id).toSet(), hasLength(12));
  });

  test('prefers the requested difficulty', () async {
    final qs = await repo.getQuestions(
      categoryId: 21,
      difficulty: Difficulty.hard,
      amount: 3,
    );
    expect(qs.every((q) => q.difficulty == Difficulty.hard), isTrue);
  });

  test('asking for 50 returns only the category, at most its size', () async {
    final size = MockData.questions.where((q) => q.category == 'Sports').length;
    final qs = await repo.getQuestions(categoryId: 21, amount: 50);
    expect(qs.length, size);
    expect(qs.every((q) => q.category == 'Sports'), isTrue);
  });

  test('no category returns questions from the whole bank', () async {
    final qs = await repo.getQuestions(amount: 50);
    expect(qs, hasLength(50));
  });

  test('every category has 12+ questions with 3+ of each difficulty', () {
    for (final c in MockData.categories) {
      final qs = MockData.questions.where((q) => q.category == c.name);
      expect(qs.length, greaterThanOrEqualTo(12), reason: c.name);
      for (final d in Difficulty.values) {
        expect(
          qs.where((q) => q.difficulty == d).length,
          greaterThanOrEqualTo(3),
          reason: '${c.name} ${d.name}',
        );
      }
    }
  });

  test('question ids are unique and options are 4 distinct values', () {
    final ids = MockData.questions.map((q) => q.id).toSet();
    expect(ids, hasLength(MockData.questions.length));
    for (final q in MockData.questions) {
      expect(q.incorrectAnswers, hasLength(3), reason: q.id);
      expect(q.options.toSet(), hasLength(4), reason: q.id);
    }
  });

  test('correct answer position is reasonably spread', () {
    final counts = List.filled(4, 0);
    for (final q in MockData.questions) {
      counts[q.options.indexOf(q.correctAnswer)]++;
    }
    for (final n in counts) {
      expect(n, greaterThan(MockData.questions.length ~/ 8));
    }
  });
}
