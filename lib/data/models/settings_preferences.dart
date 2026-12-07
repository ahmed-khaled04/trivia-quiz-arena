enum SettingsLanguage {
  english('en', 'English'),
  arabic('ar', 'Arabic');

  const SettingsLanguage(this.code, this.label);

  final String code;
  final String label;
}

enum NotificationPreference {
  challengeNotifications('Challenge notifications'),
  challengeResults('Challenge results'),
  dailyChallengeReminders('Daily challenge reminders'),
  streakReminders('Streak reminders');

  const NotificationPreference(this.label);

  final String label;
}
