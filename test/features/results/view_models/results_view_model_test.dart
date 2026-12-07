import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/game/game_engine.dart';
import 'package:quiz_arena/data/models/answer_record.dart';
import 'package:quiz_arena/features/results/view_models/results_view_model.dart';

import '../../game/game_test_helpers.dart';

AnswerRecord _record(
  int i, {
  String? chosen,
  bool correct = false,
  bool skipped = false,
  Duration time = const Duration(seconds: 2),
  int points = 0,
}) => AnswerRecord(
  question: makeQuestions(i + 1).last,
  chosenAnswer: chosen,
  isCorrect: correct,
  timeTaken: time,
  pointsEarned: points,
  skipped: skipped,
);

PlayerResult _player(
  String name,
  int score, {
  List<AnswerRecord> answers = const [],
  int bestStreak = 0,
}) => PlayerResult(
  name: name,
  score: score,
  answers: answers,
  bestStreak: bestStreak,
);

ResultsViewModel _solo(List<PlayerResult> results) =>
    ResultsViewModel(results: results, config: soloConfig());

ResultsViewModel _party(List<PlayerResult> results) => ResultsViewModel(
  results: results,
  config: passAndPlayConfig(names: [for (final r in results) r.name]),
);

void main() {
  group('share text', () {
    test('a solo game shows the score, accuracy and best streak', () {
      final vm = _solo([
        _player(
          'You',
          220,
          answers: [
            _record(0, correct: true),
            _record(1),
            _record(2, correct: true),
          ],
          bestStreak: 1,
        ),
      ]);
      addTearDown(vm.dispose);

      expect(
        vm.shareText,
        'Quiz Arena: Science (Easy)\n'
        'I scored 220 points: 2/3 correct (67%), best streak 1.',
      );
    });

    test('pass-and-play lists the winner and every player', () {
      final vm = _party([
        _player('Ann', 40, answers: [_record(0)]),
        _player('Bob', 90, answers: [_record(0, correct: true)]),
      ]);
      addTearDown(vm.dispose);

      expect(
        vm.shareText,
        'Quiz Arena: Science (Easy)\n'
        'Bob wins!\n'
        '1. Bob: 90 points (1/1 correct)\n'
        '2. Ann: 40 points (0/1 correct)',
      );
    });
  });

  group('player stats', () {
    test('accuracy is correct answers over resolved questions', () {
      final vm = _solo([
        _player(
          'You',
          100,
          answers: [
            _record(0, chosen: 'Right 0', correct: true),
            _record(1, chosen: 'x'),
            _record(2),
          ],
        ),
      ]);

      final p = vm.players.single;
      expect(p.correctCount, 1);
      expect(p.totalQuestions, 3);
      expect(p.accuracy, closeTo(1 / 3, 1e-9));
      expect(p.accuracyPercent, 33);
    });

    test('accuracy is zero (not NaN) with no answers', () {
      final p = _solo([_player('You', 0)]).players.single;

      expect(p.totalQuestions, 0);
      expect(p.accuracy, 0);
      expect(p.accuracyPercent, 0);
    });

    test('total time sums the time of every question', () {
      final p = _solo([
        _player(
          'You',
          0,
          answers: [
            _record(0, time: const Duration(milliseconds: 1500)),
            _record(1, time: const Duration(seconds: 20)),
            _record(2, time: Duration.zero),
          ],
        ),
      ]).players.single;

      expect(p.totalTime, const Duration(milliseconds: 21500));
    });

    test('best streak and score come from the engine result', () {
      final p = _solo([_player('You', 480, bestStreak: 4)]).players.single;

      expect(p.bestStreak, 4);
      expect(p.score, 480);
      expect(p.name, 'You');
    });

    test('review status tells correct, wrong, skipped and timed out apart', () {
      expect(
        ReviewStatus.of(_record(0, chosen: 'Right 0', correct: true)),
        ReviewStatus.correct,
      );
      expect(ReviewStatus.of(_record(0, chosen: 'x')), ReviewStatus.wrong);
      expect(ReviewStatus.of(_record(0, skipped: true)), ReviewStatus.skipped);
      expect(ReviewStatus.of(_record(0)), ReviewStatus.timedOut);
    });
  });

  group('ranking', () {
    test('tied scores share a rank and the next rank is skipped', () {
      final vm = _party([_player('A', 50), _player('B', 50), _player('C', 30)]);

      expect([for (final p in vm.standings) p.rank], [1, 1, 3]);
      expect([for (final p in vm.standings) p.isWinner], [true, true, false]);
    });

    test('standings keep turn order among equal scores', () {
      final vm = _party([
        _player('A', 30),
        _player('B', 50),
        _player('C', 50),
        _player('D', 50),
      ]);

      expect([for (final p in vm.standings) p.name], ['B', 'C', 'D', 'A']);
      expect([for (final p in vm.standings) p.rank], [1, 1, 1, 4]);
    });

    test('players stay in turn order and keep their index', () {
      final vm = _party([_player('A', 10), _player('B', 90)]);

      expect([for (final p in vm.players) p.name], ['A', 'B']);
      expect([for (final p in vm.players) p.index], [0, 1]);
      expect(vm.players[0].rank, 2);
      expect(vm.players[1].rank, 1);
    });

    test('winners are everyone with the top score, in turn order', () {
      final vm = _party([_player('A', 50), _player('B', 20), _player('C', 50)]);

      expect([for (final w in vm.winners) w.name], ['A', 'C']);
    });
  });

  group('headline', () {
    test('names the single winner', () {
      final vm = _party([_player('Alex', 90), _player('Sam', 50)]);

      expect(vm.headline, 'Alex wins!');
    });

    test('announces a two-way tie', () {
      final vm = _party([
        _player('Alex', 90),
        _player('Sam', 90),
        _player('Kim', 10),
      ]);

      expect(vm.headline, "It's a tie between Alex and Sam!");
    });

    test('announces a three-way tie with commas', () {
      final vm = _party([
        _player('Alex', 90),
        _player('Sam', 90),
        _player('Kim', 90),
      ]);

      expect(vm.headline, "It's a tie between Alex, Sam and Kim!");
    });

    test('everyone on zero points is a tie', () {
      final vm = _party([_player('Alex', 0), _player('Sam', 0)]);

      expect(vm.headline, "It's a tie between Alex and Sam!");
    });

    test('solo games have no standings and no headline', () {
      final vm = _solo([_player('You', 120)]);

      expect(vm.isPassAndPlay, isFalse);
      expect(vm.hasStandings, isFalse);
      expect(vm.headline, isNull);
    });

    test('headlineFor handles empty and joinNames handles one name', () {
      expect(ResultsViewModel.headlineFor(const []), isNull);
      expect(ResultsViewModel.joinNames(const ['Alex']), 'Alex');
      expect(ResultsViewModel.joinNames(const []), '');
    });
  });

  group('selected player', () {
    test('starts on the first player', () {
      final vm = _party([_player('A', 1), _player('B', 2)]);

      expect(vm.selectedIndex, 0);
      expect(vm.selected!.name, 'A');
    });

    test('switching notifies listeners and changes the selection', () {
      final vm = _party([_player('A', 1), _player('B', 2)]);
      var notified = 0;
      vm.addListener(() => notified++);

      vm.selectPlayer(1);

      expect(vm.selected!.name, 'B');
      expect(notified, 1);
    });

    test('re-selecting the same or an invalid player does nothing', () {
      final vm = _party([_player('A', 1), _player('B', 2)]);
      var notified = 0;
      vm.addListener(() => notified++);

      vm
        ..selectPlayer(0)
        ..selectPlayer(-1)
        ..selectPlayer(2);

      expect(vm.selectedIndex, 0);
      expect(notified, 0);
    });

    test('there is no selection without players', () {
      final vm = _solo(const []);

      expect(vm.selected, isNull);
      expect(vm.headline, isNull);
      expect(vm.winners, isEmpty);
    });
  });

  group('formatDuration', () {
    test('shows tenths of a second under a minute', () {
      expect(ResultsViewModel.formatDuration(Duration.zero), '0.0s');
      expect(
        ResultsViewModel.formatDuration(const Duration(milliseconds: 4200)),
        '4.2s',
      );
      expect(
        ResultsViewModel.formatDuration(const Duration(milliseconds: 59900)),
        '59.9s',
      );
    });

    test('shows minutes and padded seconds from one minute', () {
      expect(
        ResultsViewModel.formatDuration(const Duration(seconds: 65)),
        '1:05',
      );
      expect(
        ResultsViewModel.formatDuration(const Duration(seconds: 60)),
        '1:00',
      );
      expect(
        ResultsViewModel.formatDuration(
          const Duration(minutes: 12, seconds: 30),
        ),
        '12:30',
      );
    });

    test('rounding up to a full minute reads 1:00, not 60.0s', () {
      expect(
        ResultsViewModel.formatDuration(const Duration(milliseconds: 59960)),
        '1:00',
      );
    });
  });
}
