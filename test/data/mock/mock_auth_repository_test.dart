import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/mock/mock_auth_repository.dart';

void main() {
  group('upgradeGuest', () {
    test('keeps the guest id and progress and makes a real account', () async {
      final repository = MockAuthRepository();
      final guest = await repository.signInAsGuest();

      final player = await repository.upgradeGuest(
        ' quiz_kid ',
        ' kid@b.co ',
        'secret1',
      );

      expect(player.id, guest.id);
      expect(player.isGuest, isFalse);
      expect(player.nickname, 'quiz_kid');
      expect(player.email, 'kid@b.co');
      expect(player.totalScore, guest.totalScore);
      expect(player.gamesPlayed, guest.gamesPlayed);
      expect(repository.currentPlayer, player);

      // The chosen password is now the account's password.
      await repository.changePassword(
        currentPassword: 'secret1',
        newPassword: 'secret2',
      );
    });

    test('only guests can upgrade', () async {
      final repository = MockAuthRepository();
      await repository.signIn('a@b.co', 'secret1');

      await expectLater(
        repository.upgradeGuest('quiz_kid', 'kid@b.co', 'secret1'),
        throwsA(isA<Exception>()),
      );
    });
  });

  group('changePassword', () {
    test('checks the current password and replaces it', () async {
      final repository = MockAuthRepository();
      await repository.signIn('a@b.co', 'secret1');

      await expectLater(
        repository.changePassword(
          currentPassword: 'wrong-one',
          newPassword: 'secret2',
        ),
        throwsA(
          isA<Exception>().having(
            (e) => '$e',
            'message',
            contains('Current password is incorrect.'),
          ),
        ),
      );

      await repository.changePassword(
        currentPassword: 'secret1',
        newPassword: 'secret2',
      );

      // The new password is now the current one.
      await expectLater(
        repository.changePassword(
          currentPassword: 'secret1',
          newPassword: 'secret3',
        ),
        throwsA(isA<Exception>()),
      );
      await repository.changePassword(
        currentPassword: 'secret2',
        newPassword: 'secret3',
      );
    });

    test('guests cannot change a password', () async {
      final repository = MockAuthRepository();
      await repository.signInAsGuest();

      await expectLater(
        repository.changePassword(
          currentPassword: 'secret1',
          newPassword: 'secret2',
        ),
        throwsA(isA<Exception>()),
      );
    });
  });
}
