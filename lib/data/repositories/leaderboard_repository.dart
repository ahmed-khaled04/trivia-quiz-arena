import '../models/leaderboard_entry.dart';

/// Provides ranked player scores.
abstract interface class LeaderboardRepository {
  Future<List<LeaderboardEntry>> getGlobalLeaderboard();

  Future<List<LeaderboardEntry>> getWeeklyLeaderboard();
}
