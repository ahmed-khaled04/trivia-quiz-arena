/// Pure form validators. Each returns an error message, or null when the
/// value is valid, so they plug straight into `TextFormField.validator` and
/// are easy to unit test.
abstract final class Validators {
  /// Minimum password length accepted by the app.
  static const int minPasswordLength = 6;

  /// Allowed nickname length range (inclusive).
  static const int minNicknameLength = 3;
  static const int maxNicknameLength = 15;

  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _nicknamePattern = RegExp(r'^[A-Za-z0-9_]+$');

  /// Fails when [value] is null or only whitespace.
  static String? required(String? value, {String fieldName = 'This field'}) {
    if (value == null || value.trim().isEmpty) return '$fieldName is required';
    return null;
  }

  /// A non-empty, plausible email address (`name@domain.tld`).
  static String? email(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Please enter your email';
    if (!_emailPattern.hasMatch(email)) return 'Please enter a valid email';
    return null;
  }

  /// At least [minPasswordLength] characters.
  static String? password(String? value) {
    final password = value ?? '';
    if (password.isEmpty) return 'Please enter your password';
    if (password.length < minPasswordLength) {
      return 'Password must be at least $minPasswordLength characters';
    }
    return null;
  }

  /// Must equal [password] (the value of the first password field).
  static String? confirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) return 'Please confirm your password';
    if (value != password) return 'Passwords do not match';
    return null;
  }

  /// 3-15 characters made of letters, digits and underscores.
  ///
  /// This only checks the format. Whether the nickname is already taken is
  /// decided by the AuthRepository when registering: the MS1 mock accepts any
  /// nickname, and the real backend (MS2) rejects duplicates with an error
  /// that AuthViewModel shows to the player.
  static String? nickname(String? value) {
    final nickname = value?.trim() ?? '';
    if (nickname.isEmpty) return 'Please choose a nickname';
    if (nickname.length < minNicknameLength ||
        nickname.length > maxNicknameLength) {
      return 'Nickname must be $minNicknameLength-$maxNicknameLength '
          'characters';
    }
    if (!_nicknamePattern.hasMatch(nickname)) {
      return 'Use only letters, digits and _';
    }
    return null;
  }

  /// Number of answer options every custom question has.
  static const int packOptionCount = 4;

  /// A custom question's answers: four different, non-empty options and
  /// exactly one correct answer ([correctIndex] points at it).
  ///
  /// Options are compared without surrounding spaces and ignoring case, so
  /// "Paris" and " paris" count as the same option.
  static String? packOptions(List<String> options, int? correctIndex) {
    final cleaned = [for (final option in options) option.trim().toLowerCase()];
    if (cleaned.length != packOptionCount) {
      return 'A question needs exactly $packOptionCount options';
    }
    if (cleaned.any((option) => option.isEmpty)) {
      return 'Please fill in all $packOptionCount options';
    }
    if (cleaned.toSet().length != packOptionCount) {
      return 'The options must all be different';
    }
    if (correctIndex == null ||
        correctIndex < 0 ||
        correctIndex >= packOptionCount) {
      return 'Please choose the correct answer';
    }
    return null;
  }
}
