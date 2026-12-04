import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/utils/validators.dart';

void main() {
  group('Validators.required', () {
    test('rejects null, empty and blank values', () {
      expect(Validators.required(null), isNotNull);
      expect(Validators.required(''), isNotNull);
      expect(Validators.required('   '), isNotNull);
    });

    test('uses the field name in the message', () {
      expect(Validators.required('', fieldName: 'Title'), 'Title is required');
    });

    test('accepts any non-blank value', () {
      expect(Validators.required('x'), isNull);
    });
  });

  group('Validators.email', () {
    test('rejects empty input', () {
      expect(Validators.email(null), isNotNull);
      expect(Validators.email('  '), isNotNull);
    });

    test('rejects malformed addresses', () {
      for (final email in [
        'plainaddress',
        'missing@tld',
        '@no-user.com',
        'two@@at.com',
        'spa ce@mail.com',
      ]) {
        expect(Validators.email(email), isNotNull, reason: email);
      }
    });

    test('accepts valid addresses, ignoring surrounding spaces', () {
      expect(Validators.email('player@quiz.com'), isNull);
      expect(Validators.email('first.last+tag@uni.edu.eg'), isNull);
      expect(Validators.email('  player@quiz.com  '), isNull);
    });
  });

  group('Validators.password', () {
    test('rejects empty and short passwords', () {
      expect(Validators.password(null), isNotNull);
      expect(Validators.password(''), isNotNull);
      expect(Validators.password('12345'), isNotNull);
    });

    test('accepts 6 or more characters', () {
      expect(Validators.password('123456'), isNull);
      expect(Validators.password('a much longer password'), isNull);
    });
  });

  group('Validators.confirmPassword', () {
    test('rejects empty confirmation', () {
      expect(Validators.confirmPassword(null, 'secret1'), isNotNull);
      expect(Validators.confirmPassword('', 'secret1'), isNotNull);
    });

    test('rejects a mismatch', () {
      expect(
        Validators.confirmPassword('secret2', 'secret1'),
        'Passwords do not match',
      );
    });

    test('accepts an exact match', () {
      expect(Validators.confirmPassword('secret1', 'secret1'), isNull);
    });
  });

  group('Validators.nickname', () {
    test('rejects empty input', () {
      expect(Validators.nickname(null), isNotNull);
      expect(Validators.nickname(''), isNotNull);
    });

    test('enforces 3-15 characters', () {
      expect(Validators.nickname('ab'), isNotNull);
      expect(Validators.nickname('a' * 16), isNotNull);
      expect(Validators.nickname('abc'), isNull);
      expect(Validators.nickname('a' * 15), isNull);
    });

    test('allows only letters, digits and underscore', () {
      expect(Validators.nickname('quiz_master_42'), isNull);
      expect(Validators.nickname('quiz master'), isNotNull);
      expect(Validators.nickname('quiz-master'), isNotNull);
      expect(Validators.nickname('quiz!'), isNotNull);
    });
  });
}
