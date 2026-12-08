import '../models/category_accuracy.dart';
import '../models/match_result.dart';
import '../repositories/player_stats_repository.dart';
import 'mock_data.dart';
import 'mock_delay.dart';

/// In-memory [PlayerStatsRepository]. Saved matches also update the
/// per-category accuracy for the session.
class MockPlayerStatsRepository implements PlayerStatsRepository {
  final List<MatchResult> _matches = [...MockData.matchHistory];
  final Map<String, CategoryAccuracy> _accuracy = {
    for (final a in MockData.categoryAccuracy) a.categoryName: a,
  };

  @override
  Future<List<MatchResult>> getMatchHistory() async {
    await simulateNetworkDelay();
    return List.unmodifiable(_matches);
  }

  /// Searches the session's history, so matches saved this session are
  /// found too.
  @override
  Future<MatchResult?> getMatch(String id) async {
    await simulateNetworkDelay();
    for (final match in _matches) {
      if (match.id == id) return match;
    }
    return null;
  }

  @override
  Future<List<CategoryAccuracy>> getCategoryAccuracy() async {
    await simulateNetworkDelay();
    return List.unmodifiable(_accuracy.values);
  }

  @override
  Future<void> saveMatch(MatchResult result) async {
    await simulateNetworkDelay();
    _matches.insert(0, result);
    for (final answer in result.answers) {
      final name = answer.question.category;
      final old = _accuracy[name];
      _accuracy[name] = CategoryAccuracy(
        categoryName: name,
        correct: (old?.correct ?? 0) + (answer.isCorrect ? 1 : 0),
        total: (old?.total ?? 0) + 1,
      );
    }
  }
}
