/// One row of a leaderboard.
class LeaderboardEntry {
  const LeaderboardEntry({
    required this.rank,
    required this.playerId,
    required this.nickname,
    required this.score,
    this.isCurrentPlayer = false,
  });

  final int rank;
  final String playerId;
  final String nickname;
  final int score;

  /// True when this row belongs to the signed-in player (for highlighting).
  final bool isCurrentPlayer;

  @override
  bool operator ==(Object other) =>
      other is LeaderboardEntry &&
      other.rank == rank &&
      other.playerId == playerId &&
      other.nickname == nickname &&
      other.score == score &&
      other.isCurrentPlayer == isCurrentPlayer;

  @override
  int get hashCode =>
      Object.hash(rank, playerId, nickname, score, isCurrentPlayer);
}
