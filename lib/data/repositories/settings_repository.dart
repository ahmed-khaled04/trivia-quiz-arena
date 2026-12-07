import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
}

class SharedPrefsSettingsRepository implements SettingsRepository {
  SharedPrefsSettingsRepository(this._prefs)
    : _onboardingSeen = _prefs.get(_onboardingSeenKey) == true;

  static const _themeModeKey = 'theme_mode';
  static const _languageKey = 'settings_language';
  static const _notificationPrefsKey = 'settings_notifications';
  static const _onboardingSeenKey = 'onboarding_seen';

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
}
