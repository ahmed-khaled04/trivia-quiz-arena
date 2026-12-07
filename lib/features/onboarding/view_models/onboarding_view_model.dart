import 'package:flutter/foundation.dart';

import '../../../data/repositories/settings_repository.dart';

class OnboardingViewModel extends ChangeNotifier {
  OnboardingViewModel(this._settings);

  final SettingsRepository _settings;
  bool _canComplete = true;
  bool _hasSaveError = false;
  bool _disposed = false;

  bool get canComplete => _canComplete;
  bool get hasSaveError => _hasSaveError;

  Future<bool> complete() async {
    if (!_canComplete) return false;
    _canComplete = false;
    _hasSaveError = false;
    notifyListeners();

    try {
      await _settings.markOnboardingSeen();
      return true;
    } catch (_) {
      if (!_disposed) {
        _canComplete = true;
        _hasSaveError = true;
        notifyListeners();
      }
      return false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
