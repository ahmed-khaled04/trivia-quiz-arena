import 'package:flutter/material.dart';

import '../../../data/repositories/settings_repository.dart';

class ThemeViewModel extends ChangeNotifier {
  ThemeViewModel(this._repository) : _themeMode = _repository.loadThemeMode();

  final SettingsRepository _repository;
  ThemeMode _themeMode;

  ThemeMode get themeMode => _themeMode;

  /// Applies [mode] immediately and saves it for the next launch.
  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    await _repository.saveThemeMode(mode);
  }
}
