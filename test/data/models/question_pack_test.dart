import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/data/models/question_pack.dart';

void main() {
  group('PackQuestion.toQuestion', () {
    final packQuestion = PackQuestion(
      id: 'pq7',
      text: 'Which language is used to write Flutter apps?',
      options: const ['Kotlin', 'Swift', 'Dart', 'Java'],
      correctIndex: 2,
    );

    test('copies id and text and uses the given category/difficulty', () {
      final q = packQuestion.toQuestion(
        category: 'CSE 431 Review',
        difficulty: Difficulty.hard,
      );

      expect(q.id, 'pq7');
      expect(q.text, packQuestion.text);
      expect(q.category, 'CSE 431 Review');
      expect(q.difficulty, Difficulty.hard);
    });

    test('splits options into the correct and the three wrong answers', () {
      final q = packQuestion.toQuestion(
        category: 'x',
        difficulty: Difficulty.easy,
      );

      expect(q.correctAnswer, 'Dart');
      expect(q.incorrectAnswers, ['Kotlin', 'Swift', 'Java']);
      expect(q.options.toSet(), {'Kotlin', 'Swift', 'Dart', 'Java'});
    });

    test('works when the correct answer is first or last', () {
      for (final index in [0, 3]) {
        final q = packQuestion
            .copyWith(correctIndex: index)
            .toQuestion(category: 'x', difficulty: Difficulty.medium);
        expect(q.correctAnswer, packQuestion.options[index]);
        expect(q.incorrectAnswers, hasLength(3));
        expect(q.incorrectAnswers, isNot(contains(q.correctAnswer)));
      }
    });
  });
}
