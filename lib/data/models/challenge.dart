import 'difficulty.dart';

/// Lifecycle of a friend challenge.
enum ChallengeStatus { pending, completed, expired }

/// Whether the current player sent or received a challenge.
enum ChallengeDirection { sent, received }

/// A challenge where a friend plays the same question set.
class Challenge {
  const Challenge({
    required this.id,
    required this.fromNickname,
    required this.toNickname,
    required this.category,
    required this.difficulty,
    required this.questionCount,
    required this.createdAt,
    required this.status,
    required this.senderScore,
    this.receiverScore,
    this.direction = ChallengeDirection.sent,
  });

  final String id;
  final String fromNickname;
  final String toNickname;
  final String category;
  final Difficulty difficulty;
  final int questionCount;
  final DateTime createdAt;
  final ChallengeStatus status;
  final int senderScore;

  /// Null until the receiver has played.
  final int? receiverScore;

  /// Whether the current player sent or received this challenge.
  final ChallengeDirection direction;

  bool get isSent => direction == ChallengeDirection.sent;

  /// Nickname of the other player, from the current player's point of view.
  String get opponentNickname => isSent ? toNickname : fromNickname;

  Challenge copyWith({
    String? id,
    String? fromNickname,
    String? toNickname,
    String? category,
    Difficulty? difficulty,
    int? questionCount,
    DateTime? createdAt,
    ChallengeStatus? status,
    int? senderScore,
    int? receiverScore,
    ChallengeDirection? direction,
  }) => Challenge(
    id: id ?? this.id,
    fromNickname: fromNickname ?? this.fromNickname,
    toNickname: toNickname ?? this.toNickname,
    category: category ?? this.category,
    difficulty: difficulty ?? this.difficulty,
    questionCount: questionCount ?? this.questionCount,
    createdAt: createdAt ?? this.createdAt,
    status: status ?? this.status,
    senderScore: senderScore ?? this.senderScore,
    receiverScore: receiverScore ?? this.receiverScore,
    direction: direction ?? this.direction,
  );

  @override
  bool operator ==(Object other) =>
      other is Challenge &&
      other.id == id &&
      other.status == status &&
      other.senderScore == senderScore &&
      other.receiverScore == receiverScore &&
      other.direction == direction;

  @override
  int get hashCode =>
      Object.hash(id, status, senderScore, receiverScore, direction);
}
