import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/features/auth/view_models/auth_view_model.dart';

import '../../helpers/fake_auth_repository.dart';

/// An exception whose toString() is neither "Exception: ..." nor useful.
class _OddException implements Exception {
  @override
  String toString() => 'Exception';
}

void main() {
  late FakeAuthRepository repository;
  late AuthViewModel viewModel;

  setUp(() {
    repository = FakeAuthRepository();
    viewModel = AuthViewModel(repository);
  });

  tearDown(() => viewModel.dispose());

  test('starts from the repository session', () {
    final signedIn = AuthViewModel(
      FakeAuthRepository(initialPlayer: FakeAuthRepository.player),
    );
    addTearDown(signedIn.dispose);

    expect(signedIn.currentPlayer, FakeAuthRepository.player);
    expect(signedIn.isSignedIn, isTrue);
    expect(viewModel.isSignedIn, isFalse);
  });

  group('success paths', () {
    test('signIn sets the player', () async {
      expect(await viewModel.signIn(' a@b.co ', 'secret1'), isTrue);
      expect(viewModel.currentPlayer, FakeAuthRepository.player);
      expect(viewModel.errorMessage, isNull);
    });

    test('register sets the new player', () async {
      expect(await viewModel.register('quiz_kid', 'a@b.co', 'secret1'), isTrue);
      expect(viewModel.currentPlayer?.nickname, 'quiz_kid');
    });

    test('continueAsGuest sets a guest player', () async {
      expect(await viewModel.continueAsGuest(), isTrue);
      expect(viewModel.currentPlayer, FakeAuthRepository.guest);
      expect(viewModel.isGuest, isTrue);
    });

    test('sendPasswordReset succeeds without changing the session', () async {
      expect(await viewModel.sendPasswordReset('a@b.co'), isTrue);
      expect(viewModel.currentPlayer, isNull);
      expect(repository.calls, ['sendPasswordReset']);
    });

    test('signOut clears the player', () async {
      await viewModel.signIn('a@b.co', 'secret1');
      expect(viewModel.isSignedIn, isTrue);

      expect(await viewModel.signOut(), isTrue);
      expect(viewModel.currentPlayer, isNull);
      expect(viewModel.isSignedIn, isFalse);
    });
  });

  group('errors', () {
    test('strips the "Exception: " prefix', () async {
      repository.error = Exception('Invalid email or password.');

      expect(await viewModel.signIn('a@b.co', 'secret1'), isFalse);
      expect(viewModel.errorMessage, 'Invalid email or password.');
      expect(viewModel.currentPlayer, isNull);
    });

    test('falls back to a generic message for odd exceptions', () async {
      repository.error = _OddException();

      expect(await viewModel.signIn('a@b.co', 'secret1'), isFalse);
      expect(viewModel.errorMessage, 'Something went wrong. Please try again.');
    });

    test('falls back to a generic message for an empty one', () async {
      repository.error = Exception('');

      expect(await viewModel.continueAsGuest(), isFalse);
      expect(viewModel.errorMessage, 'Something went wrong. Please try again.');
    });

    test('a new operation clears the previous error', () async {
      repository.error = Exception('Nope.');
      await viewModel.signIn('a@b.co', 'secret1');
      expect(viewModel.errorMessage, 'Nope.');

      repository
        ..error = null
        ..hold();
      final future = viewModel.signIn('a@b.co', 'secret1');
      expect(viewModel.errorMessage, isNull);
      repository.release();
      expect(await future, isTrue);
    });
  });

  group('busy state', () {
    test('pendingAction is set while busy and cleared afterwards', () async {
      final cases = <AuthAction, Future<bool> Function()>{
        AuthAction.signIn: () => viewModel.signIn('a@b.co', 'secret1'),
        AuthAction.register: () =>
            viewModel.register('quiz_kid', 'a@b.co', 'secret1'),
        AuthAction.passwordReset: () => viewModel.sendPasswordReset('a@b.co'),
        AuthAction.guest: viewModel.continueAsGuest,
        AuthAction.signOut: viewModel.signOut,
      };

      for (final MapEntry(key: action, value: run) in cases.entries) {
        repository.hold();
        final future = run();

        expect(viewModel.pendingAction, action, reason: '$action');
        expect(viewModel.isLoading, isTrue, reason: '$action');

        repository.release();
        await future;

        expect(viewModel.pendingAction, isNull, reason: '$action');
        expect(viewModel.isLoading, isFalse, reason: '$action');
      }
    });

    test('pendingAction is cleared after a failure too', () async {
      repository
        ..error = Exception('Nope.')
        ..hold();
      final future = viewModel.signIn('a@b.co', 'secret1');
      expect(viewModel.pendingAction, AuthAction.signIn);

      repository.release();
      expect(await future, isFalse);
      expect(viewModel.pendingAction, isNull);
    });

    test('a second call while one is in flight returns false and does not '
        'reach the repository', () async {
      repository.hold();
      final first = viewModel.signIn('a@b.co', 'secret1');

      expect(await viewModel.continueAsGuest(), isFalse);
      expect(await viewModel.signIn('a@b.co', 'secret1'), isFalse);
      expect(repository.calls, ['signIn']);
      expect(viewModel.pendingAction, AuthAction.signIn);
      expect(viewModel.errorMessage, isNull);

      repository.release();
      expect(await first, isTrue);
      expect(viewModel.currentPlayer, FakeAuthRepository.player);
    });

    test('notifies listeners when starting and finishing', () async {
      var notifications = 0;
      viewModel.addListener(() => notifications++);

      repository.hold();
      final future = viewModel.signIn('a@b.co', 'secret1');
      expect(notifications, 1);

      repository.release();
      await future;
      expect(notifications, 2);
    });
  });
}
