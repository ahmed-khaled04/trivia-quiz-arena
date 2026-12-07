import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/models/settings_preferences.dart';
import 'package:quiz_arena/data/repositories/settings_repository.dart';
import 'package:quiz_arena/features/settings/view_models/settings_view_model.dart';

void main() {
  test(
    'loads preferences and notifies when a language change is saved',
    () async {
      final repository = _FakeSettingsRepository()
        ..language = SettingsLanguage.arabic
        ..enabled = {NotificationPreference.challengeResults};
      final viewModel = SettingsViewModel(repository);
      addTearDown(viewModel.dispose);
      var changes = 0;
      viewModel.addListener(() => changes++);

      expect(viewModel.language, SettingsLanguage.arabic);
      expect(
        viewModel.isNotificationEnabled(
          NotificationPreference.challengeResults,
        ),
        isTrue,
      );

      expect(await viewModel.setLanguage(SettingsLanguage.english), isTrue);
      expect(await viewModel.setLanguage(SettingsLanguage.english), isTrue);

      expect(repository.language, SettingsLanguage.english);
      expect(viewModel.language, SettingsLanguage.english);
      expect(repository.enabled, {NotificationPreference.challengeResults});
      expect(changes, 1);
    },
  );

  test('serializes rapid toggles without losing other preferences', () async {
    final firstWrite = Completer<void>();
    final repository = _FakeSettingsRepository()
      ..pendingWrite = firstWrite.future;
    final viewModel = SettingsViewModel(repository);
    addTearDown(viewModel.dispose);

    const challenge = NotificationPreference.challengeNotifications;
    const streak = NotificationPreference.streakReminders;
    final first = viewModel.setNotificationPreference(challenge, true);
    final second = viewModel.setNotificationPreference(streak, true);
    final third = viewModel.setNotificationPreference(challenge, false);
    await Future<void>.value();

    expect(repository.notificationWrites, [
      {challenge},
    ]);
    firstWrite.complete();
    expect(await Future.wait([first, second, third]), [true, true, true]);
    expect(repository.notificationWrites, [
      {challenge},
      {challenge, streak},
      {streak},
    ]);
    expect(repository.enabled, {streak});
    expect(viewModel.isNotificationEnabled(challenge), isFalse);
    expect(viewModel.isNotificationEnabled(streak), isTrue);
  });

  test(
    'retains the saved values when a write fails and allows a retry',
    () async {
      final repository = _FakeSettingsRepository();
      final rejected = Completer<void>();
      repository.pendingWrite = rejected.future;
      final viewModel = SettingsViewModel(repository);
      addTearDown(viewModel.dispose);

      const daily = NotificationPreference.dailyChallengeReminders;
      final first = viewModel.setNotificationPreference(daily, true);
      await Future<void>.value();
      rejected.completeError(StateError('Storage unavailable'));
      expect(await first, isFalse);
      expect(viewModel.isNotificationEnabled(daily), isFalse);

      expect(await viewModel.setNotificationPreference(daily, true), isTrue);
      expect(viewModel.isNotificationEnabled(daily), isTrue);
      expect(repository.enabled, {daily});
    },
  );
}

class _FakeSettingsRepository extends Fake implements SettingsRepository {
  SettingsLanguage language = SettingsLanguage.english;
  Set<NotificationPreference> enabled = {};
  final notificationWrites = <Set<NotificationPreference>>[];
  Future<void>? pendingWrite;

  @override
  SettingsLanguage loadLanguage() => language;

  @override
  Future<void> saveLanguage(SettingsLanguage language) async {
    this.language = language;
  }

  @override
  Set<NotificationPreference> loadNotificationPrefs() => enabled;

  @override
  Future<void> saveNotificationPrefs(
    Set<NotificationPreference> enabled,
  ) async {
    notificationWrites.add(enabled);
    final wait = pendingWrite;
    pendingWrite = null;
    if (wait != null) await wait;
    this.enabled = enabled;
  }
}
