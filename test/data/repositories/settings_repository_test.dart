import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/models/settings_preferences.dart';
import 'package:quiz_arena/data/repositories/settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('uses defaults when only a saved theme exists', () async {
    SharedPreferences.setMockInitialValues({'theme_mode': 'dark'});
    final repository = SharedPrefsSettingsRepository(
      await SharedPreferences.getInstance(),
    );

    expect(repository.loadLanguage(), SettingsLanguage.english);
    expect(repository.loadNotificationPrefs(), isEmpty);
    expect(repository.loadThemeMode(), ThemeMode.dark);
  });

  test(
    'falls back for unsupported language codes and malformed flags',
    () async {
      SharedPreferences.setMockInitialValues({
        'settings_language': 'fr',
        'settings_notifications': true,
      });
      final repository = SharedPrefsSettingsRepository(
        await SharedPreferences.getInstance(),
      );

      expect(repository.loadLanguage(), SettingsLanguage.english);
      expect(repository.loadNotificationPrefs(), isEmpty);
    },
  );

  test(
    'ignores an invalid language type and unknown notification names',
    () async {
      SharedPreferences.setMockInitialValues({
        'settings_language': 42,
        'settings_notifications': ['challengeResults', 'unknown'],
      });
      final repository = SharedPrefsSettingsRepository(
        await SharedPreferences.getInstance(),
      );

      expect(repository.loadLanguage(), SettingsLanguage.english);
      expect(repository.loadNotificationPrefs(), {
        NotificationPreference.challengeResults,
      });
    },
  );

  test(
    'reloads language and independently enabled flags from storage',
    () async {
      SharedPreferences.setMockInitialValues({'theme_mode': 'light'});
      final prefs = await SharedPreferences.getInstance();
      final repository = SharedPrefsSettingsRepository(prefs);

      await repository.saveLanguage(SettingsLanguage.arabic);
      final enabled = {...NotificationPreference.values}
        ..remove(NotificationPreference.challengeResults);
      await repository.saveNotificationPrefs(enabled);
      await prefs.reload();
      final reopened = SharedPrefsSettingsRepository(prefs);

      expect(reopened.loadLanguage(), SettingsLanguage.arabic);
      expect(reopened.loadNotificationPrefs(), enabled);
      expect(reopened.loadThemeMode(), ThemeMode.light);

      await reopened.saveNotificationPrefs({});
      await prefs.reload();
      expect(reopened.loadNotificationPrefs(), isEmpty);
      expect(reopened.loadLanguage(), SettingsLanguage.arabic);
    },
  );
}
