/// The ways a match can be played.
enum GameMode {
  solo,
  passAndPlay,
  challenge,
  customPack;

  /// Human readable label for the UI.
  String get label => switch (this) {
    GameMode.solo => 'Solo',
    GameMode.passAndPlay => 'Pass & Play',
    GameMode.challenge => 'Challenge',
    GameMode.customPack => 'Custom Pack',
  };

  /// Parses a JSON value, defaulting to [solo] when unknown.
  static GameMode fromName(String? value) => GameMode.values.firstWhere(
    (m) => m.name == value,
    orElse: () => GameMode.solo,
  );
}
