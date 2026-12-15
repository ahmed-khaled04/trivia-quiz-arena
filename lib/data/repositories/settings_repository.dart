import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/gameplay_prefs.dart';
import '../models/settings_preferences.dart';

/// Stores the user's app settings on the device.
abstract interface class SettingsRepository {
  /// The saved theme mode, or [ThemeMode.system] if none was saved yet.
  ThemeMode loadThemeMode();

  Future<void> saveThemeMode(ThemeMode mode);

  SettingsLanguage loadLanguage();

  Future<void> saveLanguage(SettingsLanguage language);

  Set<NotificationPreference> loadNotificationPrefs();

  Future<void> saveNotificationPrefs(Set<NotificationPreference> enabled);

  bool hasSeenOnboarding();

  Future<void> markOnboardingSeen();

  /// The saved gameplay preferences, or the defaults if none were saved.
  GameplayPrefs loadGameplayPrefs();

  Future<void> saveGameplayPrefs(GameplayPrefs prefs);

  /// The saved Open Trivia DB session token, or null if none was saved.
  String? loadApiToken();

  /// Saves the Open Trivia DB session token; null clears it.
  Future<void> saveApiToken(String? token);
}

class SharedPrefsSettingsRepository implements SettingsRepository {
  SharedPrefsSettingsRepository(this._prefs)
    : _onboardingSeen = _prefs.get(_onboardingSeenKey) == true;

  static const _themeModeKey = 'theme_mode';
  static const _languageKey = 'settings_language';
  static const _notificationPrefsKey = 'settings_notifications';
  static const _onboardingSeenKey = 'onboarding_seen';
  static const _secondsKey = 'gameplay_seconds_per_question';
  static const _showCorrectKey = 'gameplay_show_correct_answer';
  static const _vibrateKey = 'gameplay_vibrate_on_answer';
  static const _apiTokenKey = 'api_session_token';

  final SharedPreferences _prefs;
  bool _onboardingSeen;

  @override
  ThemeMode loadThemeMode() {
    final saved = _prefs.getString(_themeModeKey);
    return ThemeMode.values.firstWhere(
      (mode) => mode.name == saved,
      orElse: () => ThemeMode.system,
    );
  }

  @override
  Future<void> saveThemeMode(ThemeMode mode) async {
    await _prefs.setString(_themeModeKey, mode.name);
  }

  @override
  SettingsLanguage loadLanguage() {
    final saved = _prefs.get(_languageKey);
    return SettingsLanguage.values.firstWhere(
      (language) => language.code == saved,
      orElse: () => SettingsLanguage.english,
    );
  }

  @override
  Future<void> saveLanguage(SettingsLanguage language) async {
    if (!await _prefs.setString(_languageKey, language.code)) {
      throw StateError('Could not save language.');
    }
  }

  @override
  Set<NotificationPreference> loadNotificationPrefs() {
    final saved = _prefs.get(_notificationPrefsKey);
    if (saved is! List<Object?>) return {};

    return {
      for (final preference in NotificationPreference.values)
        if (saved.contains(preference.name)) preference,
    };
  }

  @override
  Future<void> saveNotificationPrefs(
    Set<NotificationPreference> enabled,
  ) async {
    final values = enabled.map((preference) => preference.name).toList();
    if (!await _prefs.setStringList(_notificationPrefsKey, values)) {
      throw StateError('Could not save notification preferences.');
    }
  }

  @override
  bool hasSeenOnboarding() => _onboardingSeen;

  @override
  Future<void> markOnboardingSeen() async {
    if (_onboardingSeen) return;
    if (!await _prefs.setBool(_onboardingSeenKey, true)) {
      throw StateError('Could not save onboarding completion.');
    }
    // SharedPreferences updates its cache before the platform confirms the save.
    _onboardingSeen = true;
  }

  @override
  GameplayPrefs loadGameplayPrefs() {
    const defaults = GameplayPrefs();
    final seconds = _prefs.getInt(_secondsKey);
    return GameplayPrefs(
      // A value that is no longer offered falls back to the default.
      secondsPerQuestion: GameplayPrefs.secondsOptions.contains(seconds)
          ? seconds!
          : defaults.secondsPerQuestion,
      showCorrectAnswer:
          _prefs.getBool(_showCorrectKey) ?? defaults.showCorrectAnswer,
      vibrateOnAnswer: _prefs.getBool(_vibrateKey) ?? defaults.vibrateOnAnswer,
    );
  }

  @override
  Future<void> saveGameplayPrefs(GameplayPrefs prefs) async {
    await _prefs.setInt(_secondsKey, prefs.secondsPerQuestion);
    await _prefs.setBool(_showCorrectKey, prefs.showCorrectAnswer);
    await _prefs.setBool(_vibrateKey, prefs.vibrateOnAnswer);
  }

  @override
  String? loadApiToken() => _prefs.getString(_apiTokenKey);

  @override
  Future<void> saveApiToken(String? token) async {
    if (token == null) {
      await _prefs.remove(_apiTokenKey);
    } else {
      await _prefs.setString(_apiTokenKey, token);
    }
  }
}
