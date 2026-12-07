import 'package:flutter/foundation.dart';

import '../../../data/models/settings_preferences.dart';
import '../../../data/repositories/settings_repository.dart';

class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel(this._repository)
    : _language = _repository.loadLanguage(),
      _notificationPrefs = _repository.loadNotificationPrefs();

  final SettingsRepository _repository;
  SettingsLanguage _language;
  Set<NotificationPreference> _notificationPrefs;
  Future<void> _pendingSave = Future<void>.value();
  bool _disposed = false;

  SettingsLanguage get language => _language;

  bool isNotificationEnabled(NotificationPreference preference) =>
      _notificationPrefs.contains(preference);

  Future<bool> setLanguage(SettingsLanguage language) => _save(() async {
    if (language == _language) return false;

    await _repository.saveLanguage(language);
    _language = language;
    return true;
  });

  Future<bool> setNotificationPreference(
    NotificationPreference preference,
    bool enabled,
  ) => _save(() async {
    final updated = {..._notificationPrefs};
    final changed = enabled
        ? updated.add(preference)
        : updated.remove(preference);
    if (!changed) return false;

    await _repository.saveNotificationPrefs(updated);
    _notificationPrefs = updated;
    return true;
  });

  Future<bool> _save(Future<bool> Function() update) {
    // Each update uses the last saved values, even during rapid toggles.
    final result = _pendingSave.then((_) async {
      try {
        final changed = await update();
        if (changed && !_disposed) notifyListeners();
        return true;
      } catch (_) {
        return false;
      }
    });
    _pendingSave = result.then<void>((_) {});
    return result;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
