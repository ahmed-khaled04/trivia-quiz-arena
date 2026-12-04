import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/models/answer_record.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/data/models/question.dart';

const _q = Question(
  id: 'q1',
  category: 'Test',
  difficulty: Difficulty.easy,
  text: 'Q?',
  correctAnswer: 'a',
  incorrectAnswers: ['b', 'c', 'd'],
);

void main() {
  group('AnswerRecord', () {
    test('toJson/fromJson round trip keeps skipped true', () {
      const r = AnswerRecord(
        question: _q,
        chosenAnswer: null,
        isCorrect: false,
        timeTaken: Duration(seconds: 3),
        pointsEarned: 0,
        skipped: true,
      );
      final back = AnswerRecord.fromJson(r.toJson());
      expect(back.skipped, isTrue);
      expect(back, r);
    });

    test('fromJson without a skipped key defaults to false', () {
      final json = const AnswerRecord(
        question: _q,
        chosenAnswer: 'a',
        isCorrect: true,
        timeTaken: Duration(seconds: 1),
        pointsEarned: 150,
      ).toJson()..remove('skipped');
      expect(AnswerRecord.fromJson(json).skipped, isFalse);
    });

    test('timedOut is false when skipped, true for an unanswered timeout', () {
      const skipped = AnswerRecord(
        question: _q,
        chosenAnswer: null,
        isCorrect: false,
        timeTaken: Duration.zero,
        pointsEarned: 0,
        skipped: true,
      );
      const timeout = AnswerRecord(
        question: _q,
        chosenAnswer: null,
        isCorrect: false,
        timeTaken: Duration(seconds: 20),
        pointsEarned: 0,
      );
      expect(skipped.timedOut, isFalse);
      expect(timeout.timedOut, isTrue);
    });

    test('skipped takes part in equality', () {
      const a = AnswerRecord(
        question: _q,
        chosenAnswer: null,
        isCorrect: false,
        timeTaken: Duration.zero,
        pointsEarned: 0,
      );
      const b = AnswerRecord(
        question: _q,
        chosenAnswer: null,
        isCorrect: false,
        timeTaken: Duration.zero,
        pointsEarned: 0,
        skipped: true,
      );
      expect(a == b, isFalse);
    });
  });
}
