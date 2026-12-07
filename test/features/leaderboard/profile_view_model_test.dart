import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/models/player.dart';
import 'package:quiz_arena/features/leaderboard/view_models/profile_view_model.dart';

import '../../helpers/fake_auth_repository.dart';

const _player = Player(
  id: 'p1',
  nickname: 'QuizNinja',
  totalScore: 18450,
  gamesPlayed: 42,
  correctAnswers: 286,
  totalAnswers: 400,
  bestStreakDays: 12,
);

void main() {
  test('load reads the signed-in player and notifies', () {
    final vm = ProfileViewModel(FakeAuthRepository(initialPlayer: _player));
    var notified = 0;
    vm.addListener(() => notified++);

    vm.load();

    expect(notified, 1);
    expect(vm.nickname, 'QuizNinja');
    expect(vm.isGuest, isFalse);
    expect(vm.gamesPlayed, 42);
    expect(vm.totalScore, 18450);
    expect(vm.bestStreakDays, 12);
  });

  test('accuracyPercent rounds to a whole percentage', () {
    final vm = ProfileViewModel(FakeAuthRepository(initialPlayer: _player));

    vm.load();

    // 286 / 400 = 71.5% -> 72.
    expect(vm.accuracyPercent, 72);
  });

  test('a guest is marked as guest with zero stats', () {
    final vm = ProfileViewModel(
      FakeAuthRepository(initialPlayer: FakeAuthRepository.guest),
    );

    vm.load();

    expect(vm.isGuest, isTrue);
    expect(vm.nickname, 'Guest');
    expect(vm.gamesPlayed, 0);
    expect(vm.accuracyPercent, 0);
  });

  test('signed out shows the guest name and zeros', () {
    final vm = ProfileViewModel(FakeAuthRepository());

    vm.load();

    expect(vm.nickname, ProfileViewModel.guestName);
    expect(vm.isGuest, isFalse);
    expect(vm.totalScore, 0);
    expect(vm.accuracyPercent, 0);
  });

  test('a blank nickname falls back to the guest name', () {
    final vm = ProfileViewModel(
      FakeAuthRepository(
        initialPlayer: const Player(id: 'p2', nickname: '   '),
      ),
    );

    vm.load();

    expect(vm.nickname, ProfileViewModel.guestName);
  });
}
