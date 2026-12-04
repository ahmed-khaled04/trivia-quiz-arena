import 'difficulty.dart';

/// A multiple-choice trivia question with one correct and three wrong answers.
class Question {
  const Question({
    required this.id,
    required this.category,
    required this.difficulty,
    required this.text,
    required this.correctAnswer,
    required this.incorrectAnswers,
  });

  /// Builds a question from an Open Trivia DB result requested with
  /// `encode=url3986`. All text fields are URL-decoded here.
  ///
  /// Only multiple-choice results (exactly 3 wrong answers) are supported;
  /// otherwise a [FormatException] is thrown. The real repository must
  /// request `type=multiple`.
  factory Question.fromApiJson(Map<String, dynamic> json, {String? id}) {
    String d(Object? v) => Uri.decodeComponent(v as String);
    final wrong = json['incorrect_answers'] as List;
    if (wrong.length != 3) {
      throw FormatException(
        'Expected 3 incorrect answers (type=multiple), got ${wrong.length}.',
      );
    }
    final text = d(json['question']);
    final category = d(json['category']);
    final correct = d(json['correct_answer']);
    return Question(
      id: id ?? _stableHash('$category|$text|$correct').toRadixString(16),
      category: category,
      difficulty: Difficulty.fromName(json['difficulty'] as String?),
      text: text,
      correctAnswer: correct,
      incorrectAnswers: [for (final a in wrong) d(a)],
    );
  }

  /// Reads the app's own (already decoded) JSON format.
  factory Question.fromJson(Map<String, dynamic> json) => Question(
    id: json['id'] as String,
    category: json['category'] as String,
    difficulty: Difficulty.fromName(json['difficulty'] as String?),
    text: json['text'] as String,
    correctAnswer: json['correctAnswer'] as String,
    incorrectAnswers: List<String>.from(json['incorrectAnswers'] as List),
  );

  final String id;

  /// Category name, e.g. "Science & Nature".
  final String category;
  final Difficulty difficulty;
  final String text;
  final String correctAnswer;
  final List<String> incorrectAnswers;

  /// All answers in a stable order: the wrong answers keep their order and
  /// the correct one is inserted at an index derived from [id]. The same
  /// question always yields the same order, so UI rebuilds do not reshuffle.
  List<String> get options {
    final index = _stableHash(id) % (incorrectAnswers.length + 1);
    return [...incorrectAnswers]..insert(index, correctAnswer);
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'category': category,
    'difficulty': difficulty.name,
    'text': text,
    'correctAnswer': correctAnswer,
    'incorrectAnswers': incorrectAnswers,
  };

  @override
  bool operator ==(Object other) => other is Question && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Deterministic string hash (unlike [String.hashCode], which may differ
/// between runs). Always non-negative.
int _stableHash(String value) {
  var hash = 0;
  for (final unit in value.codeUnits) {
    hash = (hash * 31 + unit) & 0x7fffffff;
  }
  return hash;
}
