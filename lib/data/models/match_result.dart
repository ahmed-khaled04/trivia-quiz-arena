import 'answer_record.dart';
import 'difficulty.dart';
import 'game_mode.dart';

/// A player's name and score in a pass-and-play match.
class PlayerScore {
  const PlayerScore({required this.name, required this.score});

  factory PlayerScore.fromJson(Map<String, dynamic> json) =>
      PlayerScore(name: json['name'] as String, score: json['score'] as int);

  final String name;
  final int score;

  Map<String, dynamic> toJson() => {'name': name, 'score': score};

  @override
  bool operator ==(Object other) =>
      other is PlayerScore && other.name == name && other.score == score;

  @override
  int get hashCode => Object.hash(name, score);
}

/// The outcome of a finished match.
class MatchResult {
  const MatchResult({
    required this.id,
    required this.mode,
    required this.category,
    required this.difficulty,
    required this.playedAt,
    required this.totalScore,
    required this.answers,
    this.playerScores = const [],
    this.challengeId,
  });

  factory MatchResult.fromJson(Map<String, dynamic> json) => MatchResult(
    id: json['id'] as String,
    mode: GameMode.fromName(json['mode'] as String?),
    category: json['category'] as String,
    difficulty: Difficulty.fromName(json['difficulty'] as String?),
    playedAt: DateTime.parse(json['playedAt'] as String),
    totalScore: json['totalScore'] as int,
    answers: [
      for (final a in json['answers'] as List)
        AnswerRecord.fromJson(a as Map<String, dynamic>),
    ],
    playerScores: [
      for (final p in (json['playerScores'] as List? ?? const []))
        PlayerScore.fromJson(p as Map<String, dynamic>),
    ],
    challengeId: json['challengeId'] as String?,
  );

  final String id;
  final GameMode mode;

  /// Category name (or pack title for custom packs).
  final String category;
  final Difficulty difficulty;
  final DateTime playedAt;
  final int totalScore;
  final List<AnswerRecord> answers;

  /// Per-player scores; only filled for pass-and-play.
  final List<PlayerScore> playerScores;

  /// The friend challenge this match answered; null for any other match.
  /// Its score is queued with this id so only the first attempt counts.
  final String? challengeId;

  int get correctCount => answers.where((a) => a.isCorrect).length;

  /// Fraction of correct answers from 0.0 to 1.0.
  double get accuracy => answers.isEmpty ? 0 : correctCount / answers.length;

  Map<String, dynamic> toJson() => {
    'id': id,
    'mode': mode.name,
    'category': category,
    'difficulty': difficulty.name,
    'playedAt': playedAt.toIso8601String(),
    'totalScore': totalScore,
    'answers': [for (final a in answers) a.toJson()],
    'playerScores': [for (final p in playerScores) p.toJson()],
    if (challengeId != null) 'challengeId': challengeId,
  };

  @override
  bool operator ==(Object other) => other is MatchResult && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
