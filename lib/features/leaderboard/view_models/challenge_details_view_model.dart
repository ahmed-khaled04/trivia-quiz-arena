import 'package:flutter/foundation.dart';

import '../../../core/game/game_config.dart';
import '../../../data/models/challenge.dart';
import '../../../data/models/game_mode.dart';
import '../../../data/models/gameplay_prefs.dart';
import '../../../data/models/question.dart';
import '../../../data/repositories/challenge_repository.dart';

/// Play action of the Challenge Details page: fetches the challenge's own
/// questions and builds the game settings for them.
///
/// Starting the game itself is left to the view, which owns navigation (as
/// on Game Setup).
class ChallengeDetailsViewModel extends ChangeNotifier {
  ChallengeDetailsViewModel({
    required this.challenge,
    required this._challengeRepository,
    this._gameplayPrefs = const GameplayPrefs(),
  });

  static const loadError =
      "Couldn't load this challenge's questions. Please try again.";

  final Challenge challenge;
  final ChallengeRepository _challengeRepository;
  final GameplayPrefs _gameplayPrefs;

  bool _isPreparing = false;
  String? _errorMessage;
  bool _disposed = false;

  /// Only a challenge sent to the player that they have not played yet.
  static bool isPlayable(Challenge c) =>
      !c.isSent && c.status == ChallengeStatus.pending;

  bool get canPlay => isPlayable(challenge);

  /// True while the questions are being fetched.
  bool get isPreparing => _isPreparing;

  /// User-friendly message for the last failed fetch; null when fine.
  String? get errorMessage => _errorMessage;

  /// Settings for playing this challenge: its category, difficulty and
  /// question count. The timer is the default one, not the player's own
  /// choice, so both players get the same time per question; the other
  /// preferences only affect how the game feels, so they are kept. The
  /// challenge id goes with the score, so only the first attempt counts.
  GameConfig get gameConfig => GameConfig(
    mode: GameMode.challenge,
    categoryName: challenge.category,
    difficulty: challenge.difficulty,
    questionCount: challenge.questionCount,
    showCorrectAnswer: _gameplayPrefs.showCorrectAnswer,
    vibrateOnAnswer: _gameplayPrefs.vibrateOnAnswer,
    challengeId: challenge.id,
  );

  /// Fetches the challenge's questions. Returns null, with [errorMessage]
  /// set, when it cannot be played, the fetch fails or nothing comes back;
  /// also null while a fetch is already running (double taps).
  Future<List<Question>?> prepareQuestions() async {
    if (!canPlay || _isPreparing) return null;
    _isPreparing = true;
    _errorMessage = null;
    _notify();

    List<Question>? questions;
    try {
      final fetched = await _challengeRepository.getChallengeQuestions(
        challenge.id,
      );
      if (fetched.isNotEmpty) questions = fetched;
    } catch (_) {
      // Handled below like an empty result.
    }
    if (questions == null) _errorMessage = loadError;
    _isPreparing = false;
    _notify();
    return questions;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
