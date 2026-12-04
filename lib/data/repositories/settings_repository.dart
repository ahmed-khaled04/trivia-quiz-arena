import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stores the user's app settings on the device.
abstract interface class SettingsRepository {
  /// The saved theme mode, or [ThemeMode.system] if none was saved yet.
  ThemeMode loadThemeMode();

  Future<void> saveThemeMode(ThemeMode mode);
}

class SharedPrefsSettingsRepository implements SettingsRepository {
  SharedPrefsSettingsRepository(this._prefs);

  static const _themeModeKey = 'theme_mode';

  final SharedPreferences _prefs;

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
}
