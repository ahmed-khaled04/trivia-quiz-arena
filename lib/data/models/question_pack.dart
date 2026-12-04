import 'difficulty.dart';
import 'question.dart';

/// A user-written question inside a [QuestionPack].
class PackQuestion {
  /// [options] is copied into an unmodifiable list.
  PackQuestion({
    required this.id,
    required this.text,
    required List<String> options,
    required this.correctIndex,
  }) : options = List.unmodifiable(options);

  factory PackQuestion.fromJson(Map<String, dynamic> json) => PackQuestion(
    id: json['id'] as String,
    text: json['text'] as String,
    options: List<String>.from(json['options'] as List),
    correctIndex: json['correctIndex'] as int,
  );

  final String id;
  final String text;

  /// The four answer options in display order.
  final List<String> options;
  final int correctIndex;

  String get correctAnswer => options[correctIndex];

  /// Converts this pack question into a game [Question] so custom packs can
  /// be played like API questions. Packs have no category or difficulty of
  /// their own, so the caller supplies them (e.g. the pack title).
  Question toQuestion({
    required String category,
    required Difficulty difficulty,
  }) => Question(
    id: id,
    category: category,
    difficulty: difficulty,
    text: text,
    correctAnswer: correctAnswer,
    incorrectAnswers: [
      for (var i = 0; i < options.length; i++)
        if (i != correctIndex) options[i],
    ],
  );

  PackQuestion copyWith({
    String? id,
    String? text,
    List<String>? options,
    int? correctIndex,
  }) => PackQuestion(
    id: id ?? this.id,
    text: text ?? this.text,
    options: options ?? this.options,
    correctIndex: correctIndex ?? this.correctIndex,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'text': text,
    'options': options,
    'correctIndex': correctIndex,
  };

  @override
  bool operator ==(Object other) =>
      other is PackQuestion &&
      other.id == id &&
      other.text == text &&
      other.correctIndex == correctIndex &&
      _listEq(other.options, options);

  @override
  int get hashCode =>
      Object.hash(id, text, correctIndex, Object.hashAll(options));
}

/// A custom set of questions created by a player.
class QuestionPack {
  /// [questions] is copied into an unmodifiable list.
  QuestionPack({
    required this.id,
    required this.title,
    required this.description,
    required this.authorName,
    required this.updatedAt,
    required List<PackQuestion> questions,
    this.isShared = false,
  }) : questions = List.unmodifiable(questions);

  factory QuestionPack.fromJson(Map<String, dynamic> json) => QuestionPack(
    id: json['id'] as String,
    title: json['title'] as String,
    description: json['description'] as String? ?? '',
    authorName: json['authorName'] as String,
    isShared: json['isShared'] as bool? ?? false,
    updatedAt: DateTime.parse(json['updatedAt'] as String),
    questions: [
      for (final q in json['questions'] as List)
        PackQuestion.fromJson(q as Map<String, dynamic>),
    ],
  );

  final String id;
  final String title;
  final String description;
  final String authorName;
  final bool isShared;
  final DateTime updatedAt;
  final List<PackQuestion> questions;

  QuestionPack copyWith({
    String? id,
    String? title,
    String? description,
    String? authorName,
    bool? isShared,
    DateTime? updatedAt,
    List<PackQuestion>? questions,
  }) => QuestionPack(
    id: id ?? this.id,
    title: title ?? this.title,
    description: description ?? this.description,
    authorName: authorName ?? this.authorName,
    isShared: isShared ?? this.isShared,
    updatedAt: updatedAt ?? this.updatedAt,
    questions: questions ?? this.questions,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'authorName': authorName,
    'isShared': isShared,
    'updatedAt': updatedAt.toIso8601String(),
    'questions': [for (final q in questions) q.toJson()],
  };

  @override
  bool operator ==(Object other) =>
      other is QuestionPack &&
      other.id == id &&
      other.title == title &&
      other.description == description &&
      other.authorName == authorName &&
      other.isShared == isShared &&
      other.updatedAt == updatedAt &&
      _listEq(other.questions, questions);

  @override
  int get hashCode => Object.hash(
    id,
    title,
    description,
    authorName,
    isShared,
    updatedAt,
    Object.hashAll(questions),
  );
}

bool _listEq<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
