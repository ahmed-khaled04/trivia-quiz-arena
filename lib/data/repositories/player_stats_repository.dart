import '../models/category_accuracy.dart';
import '../models/match_result.dart';

/// Match history and statistics for the current player.
abstract interface class PlayerStatsRepository {
  /// Past matches, newest first.
  Future<List<MatchResult>> getMatchHistory();

  Future<List<CategoryAccuracy>> getCategoryAccuracy();

  Future<void> saveMatch(MatchResult result);
}
