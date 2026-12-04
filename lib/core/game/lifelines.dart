import 'dart:math';

import '../../data/models/question.dart';

/// Returns exactly 2 distinct answers taken from `question.incorrectAnswers`
/// (never the correct one). [random] lets tests make it deterministic.
List<String> fiftyFiftyRemovals(Question question, {Random? random}) {
  final pool = question.incorrectAnswers
      .where((a) => a != question.correctAnswer)
      .toSet()
      .toList();
  if (pool.length < 2) {
    throw ArgumentError('Question needs at least 2 distinct wrong answers.');
  }
  pool.shuffle(random ?? Random());
  return List.unmodifiable(pool.take(2));
}
