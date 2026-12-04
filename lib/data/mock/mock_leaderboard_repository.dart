import '../models/leaderboard_entry.dart';
import '../repositories/leaderboard_repository.dart';
import 'mock_data.dart';
import 'mock_delay.dart';

/// [LeaderboardRepository] backed by [MockData].
class MockLeaderboardRepository implements LeaderboardRepository {
  @override
  Future<List<LeaderboardEntry>> getGlobalLeaderboard() async {
    await simulateNetworkDelay();
    return List.unmodifiable(MockData.globalLeaderboard);
  }

  @override
  Future<List<LeaderboardEntry>> getWeeklyLeaderboard() async {
    await simulateNetworkDelay();
    return List.unmodifiable(MockData.weeklyLeaderboard);
  }
}
