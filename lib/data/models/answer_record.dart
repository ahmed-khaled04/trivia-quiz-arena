import 'question.dart';

/// How a player answered one question during a match.
class AnswerRecord {
  const AnswerRecord({
    required this.question,
    required this.chosenAnswer,
    required this.isCorrect,
    required this.timeTaken,
    required this.pointsEarned,
  });

  factory AnswerRecord.fromJson(Map<String, dynamic> json) => AnswerRecord(
    question: Question.fromJson(json['question'] as Map<String, dynamic>),
    chosenAnswer: json['chosenAnswer'] as String?,
    isCorrect: json['isCorrect'] as bool,
    timeTaken: Duration(milliseconds: json['timeTakenMs'] as int),
    pointsEarned: json['pointsEarned'] as int,
  );

  final Question question;

  /// The selected answer, or null if skipped or timed out.
  final String? chosenAnswer;
  final bool isCorrect;
  final Duration timeTaken;
  final int pointsEarned;

  bool get timedOut => chosenAnswer == null;

  Map<String, dynamic> toJson() => {
    'question': question.toJson(),
    'chosenAnswer': chosenAnswer,
    'isCorrect': isCorrect,
    'timeTakenMs': timeTaken.inMilliseconds,
    'pointsEarned': pointsEarned,
  };

  @override
  bool operator ==(Object other) =>
      other is AnswerRecord &&
      other.question == question &&
      other.chosenAnswer == chosenAnswer &&
      other.isCorrect == isCorrect &&
      other.timeTaken == timeTaken &&
      other.pointsEarned == pointsEarned;

  @override
  int get hashCode =>
      Object.hash(question, chosenAnswer, isCorrect, timeTaken, pointsEarned);
}
