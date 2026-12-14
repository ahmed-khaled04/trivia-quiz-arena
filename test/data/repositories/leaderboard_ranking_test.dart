import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/models/leaderboard_entry.dart';
import 'package:quiz_arena/data/repositories/leaderboard_ranking.dart';

LeaderboardScore _score(String nickname, int score) => LeaderboardScore(
  playerId: 'p_${nickname.toLowerCase()}',
  nickname: nickname,
  score: score,
);

List<String> _names(List<LeaderboardEntry> entries) => [
  for (final e in entries) e.nickname,
];

List<int> _ranks(List<LeaderboardEntry> entries) => [
  for (final e in entries) e.rank,
];

void main() {
  group('LeaderboardRanking.rank', () {
    test('puts the highest score first', () {
      final entries = LeaderboardRanking.rank([
        _score('Mid', 500),
        _score('Top', 900),
        _score('Low', 100),
      ]);

      expect(_names(entries), ['Top', 'Mid', 'Low']);
      expect(_ranks(entries), [1, 2, 3]);
      expect([for (final e in entries) e.score], [900, 500, 100]);
    });

    test('keeps the player id and nickname of each row', () {
      final entry = LeaderboardRanking.rank([_score('QuizNinja', 10)]).single;

      expect(entry.playerId, 'p_quizninja');
      expect(entry.nickname, 'QuizNinja');
    });

    test('equal scores share a rank and the next rank skips', () {
      final entries = LeaderboardRanking.rank([
        _score('A', 900),
        _score('B', 700),
        _score('C', 700),
        _score('D', 500),
      ]);

      expect(_ranks(entries), [1, 2, 2, 4]);
    });

    test('a tie at the top shares rank 1', () {
      final entries = LeaderboardRanking.rank([
        _score('A', 300),
        _score('B', 300),
        _score('C', 300),
      ]);

      expect(_ranks(entries), [1, 1, 1]);
    });

    test('equal scores are ordered by nickname, ignoring case', () {
      final entries = LeaderboardRanking.rank([
        _score('charlie', 400),
        _score('Bravo', 400),
        _score('alpha', 400),
      ]);

      expect(_names(entries), ['alpha', 'Bravo', 'charlie']);
    });

    test('gives the same order whatever order the scores come in', () {
      final scores = [
        _score('A', 400),
        _score('B', 400),
        _score('C', 900),
        _score('D', 100),
      ];

      expect(
        _names(LeaderboardRanking.rank(scores.reversed)),
        _names(LeaderboardRanking.rank(scores)),
      );
    });

    test('shows at most the top 50', () {
      final entries = LeaderboardRanking.rank([
        for (var i = 0; i < 60; i++) _score('P$i', i),
      ]);

      expect(LeaderboardRanking.topCount, 50);
      expect(entries, hasLength(50));
      expect(entries.first.score, 59);
      expect(entries.last.score, 10);
      expect(entries.last.rank, 50);
    });

    test('a smaller limit cuts the list after sorting', () {
      final entries = LeaderboardRanking.rank([
        _score('Low', 1),
        _score('Top', 3),
        _score('Mid', 2),
      ], limit: 2);

      expect(_names(entries), ['Top', 'Mid']);
    });

    test('marks only the current player', () {
      final entries = LeaderboardRanking.rank([
        _score('Top', 900),
        _score('QuizNinja', 500),
        _score('Low', 100),
      ], currentPlayerId: 'p_quizninja');

      expect(
        [for (final e in entries) e.isCurrentPlayer],
        [false, true, false],
      );
    });

    test('marks nobody when the current player is outside the top', () {
      final entries = LeaderboardRanking.rank(
        [_score('Top', 900), _score('QuizNinja', 5)],
        currentPlayerId: 'p_quizninja',
        limit: 1,
      );

      expect(entries.any((e) => e.isCurrentPlayer), isFalse);
    });

    test('marks nobody without a current player', () {
      final entries = LeaderboardRanking.rank([_score('Top', 900)]);

      expect(entries.single.isCurrentPlayer, isFalse);
    });

    test('an empty board gives no rows', () {
      expect(LeaderboardRanking.rank(const []), isEmpty);
    });

    test('the rows cannot be changed', () {
      final entries = LeaderboardRanking.rank([_score('Top', 900)]);

      expect(() => entries.add(entries.first), throwsUnsupportedError);
    });
  });
}
