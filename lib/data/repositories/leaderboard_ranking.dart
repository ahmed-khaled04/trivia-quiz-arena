import '../models/leaderboard_entry.dart';

/// One player's score as a leaderboard stores it: `totalScore` in the
/// global board, `bestScore` in a weekly board.
class LeaderboardScore {
  const LeaderboardScore({
    required this.playerId,
    required this.nickname,
    required this.score,
  });

  final String playerId;
  final String nickname;
  final int score;
}

/// Turns stored scores into the rows the Leaderboard page shows.
abstract final class LeaderboardRanking {
  /// How many rows a leaderboard shows.
  static const topCount = 50;

  /// The best [limit] of [scores] as ranked rows, highest score first.
  ///
  /// Equal scores share a rank and the next rank skips accordingly
  /// (1, 2, 2, 4). Players with equal scores are ordered by nickname, so the
  /// order never changes between loads. The row of [currentPlayerId], when
  /// it is in the top [limit], is marked as the current player's.
  static List<LeaderboardEntry> rank(
    Iterable<LeaderboardScore> scores, {
    String? currentPlayerId,
    int limit = topCount,
  }) {
    final sorted = [...scores]..sort(_bestFirst);
    final top = sorted.take(limit).toList();

    final entries = <LeaderboardEntry>[];
    for (var i = 0; i < top.length; i++) {
      final score = top[i];
      // A tie keeps the rank of the first player with that score.
      final rank = i > 0 && score.score == top[i - 1].score
          ? entries[i - 1].rank
          : i + 1;
      entries.add(
        LeaderboardEntry(
          rank: rank,
          playerId: score.playerId,
          nickname: score.nickname,
          score: score.score,
          isCurrentPlayer: score.playerId == currentPlayerId,
        ),
      );
    }
    return List.unmodifiable(entries);
  }

  static int _bestFirst(LeaderboardScore a, LeaderboardScore b) {
    final byScore = b.score.compareTo(a.score);
    if (byScore != 0) return byScore;
    final byName = a.nickname.toLowerCase().compareTo(b.nickname.toLowerCase());
    if (byName != 0) return byName;
    return a.playerId.compareTo(b.playerId);
  }
}
