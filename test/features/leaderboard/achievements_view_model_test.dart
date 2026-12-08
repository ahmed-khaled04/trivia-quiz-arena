import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/models/player.dart';
import 'package:quiz_arena/features/leaderboard/view_models/achievements_view_model.dart';

import '../../helpers/fake_auth_repository.dart';
import 'achievements_fakes.dart';

AchievementsViewModel _viewModel(
  FakeStatsRepository stats, {
  int gamesPlayed = 0,
}) => AchievementsViewModel(
  authRepository: FakeAuthRepository(
    initialPlayer: Player(
      id: 'p1',
      nickname: 'tester',
      gamesPlayed: gamesPlayed,
    ),
  ),
  statsRepository: stats,
  quizRepository: FakeQuizRepository(),
);

Map<String, AchievementProgress> _byId(AchievementsViewModel vm) => {
  for (final badge in vm.achievements) badge.achievement.id: badge,
};

void main() {
  test('works out every badge from the history and the player', () async {
    final vm = _viewModel(
      FakeStatsRepository([
        testMatch('ccccc', category: 'Science'),
        testMatch('wwwc', category: 'History'),
      ]),
      gamesPlayed: 12,
    );

    expect(vm.hasData, isFalse);
    await vm.load();

    expect(vm.hasData, isTrue);
    expect(vm.isLoading, isFalse);
    expect(vm.errorMessage, isNull);
    expect(vm.totalCount, 5);

    final badges = _byId(vm);
    expect(badges['first_win']!.isUnlocked, isTrue);
    expect(badges['streak_5']!.isUnlocked, isTrue);
    expect(badges['perfect_game']!.isUnlocked, isTrue);
    expect(badges['all_categories']!.isUnlocked, isTrue);

    final dedicated = badges['games_25']!;
    expect(dedicated.isUnlocked, isFalse);
    expect(dedicated.current, 12);
    expect(dedicated.target, 25);
    expect(dedicated.fraction, closeTo(0.48, 0.001));

    expect(vm.unlockedCount, 4);
  });

  test('a new player has everything locked', () async {
    final vm = _viewModel(FakeStatsRepository());

    await vm.load();

    expect(vm.unlockedCount, 0);
    expect(vm.achievements.every((b) => !b.isUnlocked), isTrue);
    expect(_byId(vm)['all_categories']!.target, testCategories.length);
  });

  test('a failed load shows an error and retry recovers', () async {
    final stats = FakeStatsRepository([testMatch('cc')])
      ..error = Exception('offline');
    final vm = _viewModel(stats);

    await vm.load();
    expect(vm.hasData, isFalse);
    expect(
      vm.errorMessage,
      "Couldn't load your achievements. Please try again.",
    );

    stats.error = null;
    await vm.load();
    expect(vm.hasData, isTrue);
    expect(vm.errorMessage, isNull);
    expect(_byId(vm)['first_win']!.isUnlocked, isTrue);
  });

  test('loads started while one is running share it', () async {
    final stats = FakeStatsRepository()..gate = Completer<void>();
    final vm = _viewModel(stats);

    final first = vm.load();
    final second = vm.load();
    expect(vm.isLoading, isTrue);

    stats.gate!.complete();
    await Future.wait([first, second]);

    expect(stats.historyCalls, 1);
    expect(vm.isLoading, isFalse);
  });
}
