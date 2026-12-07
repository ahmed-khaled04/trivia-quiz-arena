import 'package:flutter/foundation.dart';

import '../../../data/models/gameplay_prefs.dart';

/// State of the Gameplay Preferences page.
///
/// Screen-scoped: GameplayPreferencesView creates it.
class GameplayPreferencesViewModel extends ChangeNotifier {
  GameplayPreferencesViewModel({this._prefs = const GameplayPrefs()});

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
  }
}
