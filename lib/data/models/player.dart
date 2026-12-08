/// A player profile with lifetime stats.
class Player {
  const Player({
    required this.id,
    required this.nickname,
    this.email,
    this.avatarId,
    this.isGuest = false,
    this.totalScore = 0,
    this.gamesPlayed = 0,
    this.correctAnswers = 0,
    this.totalAnswers = 0,
    this.currentStreakDays = 0,
    this.bestStreakDays = 0,
  });

  factory Player.fromJson(Map<String, dynamic> json) => Player(
    id: json['id'] as String,
    nickname: json['nickname'] as String,
    email: json['email'] as String?,
    avatarId: json['avatarId'] as String?,
    isGuest: json['isGuest'] as bool? ?? false,
    totalScore: json['totalScore'] as int? ?? 0,
    gamesPlayed: json['gamesPlayed'] as int? ?? 0,
    correctAnswers: json['correctAnswers'] as int? ?? 0,
    totalAnswers: json['totalAnswers'] as int? ?? 0,
    currentStreakDays: json['currentStreakDays'] as int? ?? 0,
    bestStreakDays: json['bestStreakDays'] as int? ?? 0,
  );

  final String id;
  final String nickname;

  /// Account email; null for guests.
  final String? email;

  /// Preset avatar chosen in Edit Profile; null shows the nickname initial.
  final String? avatarId;
  final bool isGuest;
  final int totalScore;
  final int gamesPlayed;
  final int correctAnswers;
  final int totalAnswers;

  /// Consecutive days with at least one completed game.
  final int currentStreakDays;
  final int bestStreakDays;

  /// Fraction of correct answers from 0.0 to 1.0 (0 when nothing answered).
  double get accuracy => totalAnswers == 0 ? 0 : correctAnswers / totalAnswers;

  Player copyWith({
    String? id,
    String? nickname,
    String? email,
    String? avatarId,
    bool? isGuest,
    int? totalScore,
    int? gamesPlayed,
    int? correctAnswers,
    int? totalAnswers,
    int? currentStreakDays,
    int? bestStreakDays,
  }) => Player(
    id: id ?? this.id,
    nickname: nickname ?? this.nickname,
    email: email ?? this.email,
    avatarId: avatarId ?? this.avatarId,
    isGuest: isGuest ?? this.isGuest,
    totalScore: totalScore ?? this.totalScore,
    gamesPlayed: gamesPlayed ?? this.gamesPlayed,
    correctAnswers: correctAnswers ?? this.correctAnswers,
    totalAnswers: totalAnswers ?? this.totalAnswers,
    currentStreakDays: currentStreakDays ?? this.currentStreakDays,
    bestStreakDays: bestStreakDays ?? this.bestStreakDays,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'nickname': nickname,
    'email': email,
    'avatarId': avatarId,
    'isGuest': isGuest,
    'totalScore': totalScore,
    'gamesPlayed': gamesPlayed,
    'correctAnswers': correctAnswers,
    'totalAnswers': totalAnswers,
    'currentStreakDays': currentStreakDays,
    'bestStreakDays': bestStreakDays,
  };

  @override
  bool operator ==(Object other) =>
      other is Player &&
      other.id == id &&
      other.nickname == nickname &&
      other.email == email &&
      other.avatarId == avatarId &&
      other.isGuest == isGuest &&
      other.totalScore == totalScore &&
      other.gamesPlayed == gamesPlayed &&
      other.correctAnswers == correctAnswers &&
      other.totalAnswers == totalAnswers &&
      other.currentStreakDays == currentStreakDays &&
      other.bestStreakDays == bestStreakDays;

  @override
  int get hashCode => Object.hash(
    id,
    nickname,
    email,
    avatarId,
    isGuest,
    totalScore,
    gamesPlayed,
    correctAnswers,
    totalAnswers,
    currentStreakDays,
    bestStreakDays,
  );
}
