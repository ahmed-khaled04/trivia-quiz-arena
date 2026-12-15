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
    expect(repository.hasSeenOnboarding(), isFalse);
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

  test('persists completion and ignores an invalid onboarding value', () async {
    SharedPreferences.setMockInitialValues({'onboarding_seen': 'true'});
    final prefs = await SharedPreferences.getInstance();
    final repository = SharedPrefsSettingsRepository(prefs);
    expect(repository.hasSeenOnboarding(), isFalse);

    await repository.markOnboardingSeen();
    expect(repository.hasSeenOnboarding(), isTrue);

    await prefs.reload();
    expect(SharedPrefsSettingsRepository(prefs).hasSeenOnboarding(), isTrue);
  });

  test(
    'a rejected write leaves completion unseen and can be retried',
    () async {
      final prefs = _OnboardingPreferences();
      final repository = SharedPrefsSettingsRepository(prefs);

      await expectLater(repository.markOnboardingSeen(), throwsStateError);
      expect(repository.hasSeenOnboarding(), isFalse);

      prefs.acceptsWrites = true;
      await repository.markOnboardingSeen();
      await repository.markOnboardingSeen();
      expect(repository.hasSeenOnboarding(), isTrue);
      expect(prefs.writes, 2);
    },
  );

  test('saves, loads and clears the API session token', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repository = SharedPrefsSettingsRepository(prefs);
    expect(repository.loadApiToken(), isNull);

    await repository.saveApiToken('abc123');
    expect(repository.loadApiToken(), 'abc123');
    await prefs.reload();
    expect(SharedPrefsSettingsRepository(prefs).loadApiToken(), 'abc123');

    await repository.saveApiToken(null);
    expect(repository.loadApiToken(), isNull);
    expect(prefs.containsKey('api_session_token'), isFalse);
  });
}

class _OnboardingPreferences extends Fake implements SharedPreferences {
  bool acceptsWrites = false;
  int writes = 0;
  Object? _cached;

  @override
  Object? get(String key) => _cached;

  @override
  Future<bool> setBool(String key, bool value) async {
    // The plugin updates its cache even when the platform rejects the write.
    _cached = value;
    writes++;
    return acceptsWrites;
  }
}
