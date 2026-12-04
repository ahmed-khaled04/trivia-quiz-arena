import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/game/lifelines.dart';
import 'package:quiz_arena/data/mock/mock_data.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/data/models/question.dart';

void _check(Question q, List<String> removed) {
  expect(removed, hasLength(2));
  expect(removed.toSet(), hasLength(2), reason: 'removals are distinct');
  expect(removed, isNot(contains(q.correctAnswer)));
  for (final r in removed) {
    expect(q.incorrectAnswers, contains(r));
  }
}

void main() {
  const fixture = Question(
    id: 'q1',
    category: 'Test',
    difficulty: Difficulty.easy,
    text: 'Q?',
    correctAnswer: 'right',
    incorrectAnswers: ['w1', 'w2', 'w3'],
  );

  group('fiftyFiftyRemovals', () {
    test('50/50 removes exactly two distinct wrong answers for any seed', () {
      for (var seed = 0; seed <= 200; seed++) {
        _check(fixture, fiftyFiftyRemovals(fixture, random: Random(seed)));
      }
    });

    test('50/50 never removes the correct answer', () {
      for (var seed = 0; seed <= 200; seed++) {
        expect(
          fiftyFiftyRemovals(fixture, random: Random(seed)),
          isNot(contains('right')),
        );
      }
    });

    test('works without an explicit Random', () {
      for (var i = 0; i < 50; i++) {
        _check(fixture, fiftyFiftyRemovals(fixture));
      }
    });

    test('is deterministic for the same seed', () {
      expect(
        fiftyFiftyRemovals(fixture, random: Random(7)),
        fiftyFiftyRemovals(fixture, random: Random(7)),
      );
    });

    test('every wrong answer can be removed across seeds', () {
      final seen = <String>{};
      for (var seed = 0; seed <= 200; seed++) {
        seen.addAll(fiftyFiftyRemovals(fixture, random: Random(seed)));
      }
      expect(seen, {'w1', 'w2', 'w3'});
    });

    test('does not mutate the question', () {
      fiftyFiftyRemovals(fixture, random: Random(1));
      expect(fixture.incorrectAnswers, ['w1', 'w2', 'w3']);
    });

    test('holds for every mock question and many seeds', () {
      expect(MockData.questions, isNotEmpty);
      for (final q in MockData.questions) {
        for (var seed = 0; seed <= 200; seed++) {
          _check(q, fiftyFiftyRemovals(q, random: Random(seed)));
        }
      }
    });
  });
}
