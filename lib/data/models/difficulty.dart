/// Question difficulty, matching the Open Trivia DB values.
enum Difficulty {
  easy,
  medium,
  hard;

  /// Value used by the Open Trivia DB `difficulty` parameter.
  String get apiValue => name;

  /// Human readable label, e.g. "Easy".
  String get label => name[0].toUpperCase() + name.substring(1);

  /// Parses an API/JSON value, defaulting to [medium] when unknown.
  static Difficulty fromName(String? value) => Difficulty.values.firstWhere(
    (d) => d.name == value,
    orElse: () => Difficulty.medium,
  );
}
