import 'package:flutter/foundation.dart';

import '../../../data/models/gameplay_prefs.dart';
import '../../../data/repositories/settings_repository.dart';

/// State of the Gameplay Preferences page. Every change is saved at once.
///
/// Screen-scoped: GameplayPreferencesView creates it.
class GameplayPreferencesViewModel extends ChangeNotifier {
  GameplayPreferencesViewModel(this._repository)
    : _prefs = _repository.loadGameplayPrefs();

  final SettingsRepository _repository;
  GameplayPrefs _prefs;

  GameplayPrefs get prefs => _prefs;

  void setSecondsPerQuestion(int seconds) {
    // Only the lengths offered on the page are allowed.
    if (!GameplayPrefs.secondsOptions.contains(seconds)) return;
    _update(_prefs.copyWith(secondsPerQuestion: seconds));
  }

  void setShowCorrectAnswer(bool value) {
    _update(_prefs.copyWith(showCorrectAnswer: value));
  }

  void setVibrateOnAnswer(bool value) {
    _update(_prefs.copyWith(vibrateOnAnswer: value));
  }

  void _update(GameplayPrefs prefs) {
    _prefs = prefs;
    notifyListeners();
    _repository.saveGameplayPrefs(prefs);
  }
}
