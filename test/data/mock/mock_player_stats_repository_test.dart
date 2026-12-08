import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/mock/mock_data.dart';
import 'package:quiz_arena/data/mock/mock_player_stats_repository.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/data/models/game_mode.dart';
import 'package:quiz_arena/data/models/match_result.dart';

void main() {
  group('getMatch', () {
    test('finds a match from the history by id', () async {
      final repo = MockPlayerStatsRepository();
      final first = MockData.matchHistory.first;

      final match = await repo.getMatch(first.id);

      expect(match, isNotNull);
      expect(match!.id, first.id);
      expect(match.answers, hasLength(first.answers.length));
    });

    test('finds a match saved this session', () async {
      final repo = MockPlayerStatsRepository();
      final saved = MatchResult(
        id: 'match-new',
        mode: GameMode.solo,
        category: 'Art',
        difficulty: Difficulty.easy,
        playedAt: DateTime(2026, 12, 8),
        totalScore: 0,
        answers: const [],
      );
      await repo.saveMatch(saved);

      expect((await repo.getMatch('match-new'))?.category, 'Art');
    });

    test('an unknown id gives null', () async {
      expect(await MockPlayerStatsRepository().getMatch('nope'), isNull);
    });
  });
}
