import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';
import '../widgets/theme_mode_selector.dart';

class SettingsView extends StatefulWidget {
  const SettingsView({super.key});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  String _language = 'English';
  bool _challengeNotifications = false;
  bool _challengeResults = false;
  bool _dailyChallengeReminders = false;
  bool _streakReminders = false;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final sectionStyle = context.textTheme.titleMedium;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.all(spacing.mdLg),
          children: [
            Text('Appearance', style: sectionStyle),
            SizedBox(height: spacing.sm),
            const SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ThemeModeSelector(),
            ),
            SizedBox(height: spacing.lg),
            Text('Language', style: sectionStyle),
            SizedBox(height: spacing.sm),
            Semantics(
              label: 'Language',
              child: DropdownMenu<String>(
                expandedInsets: EdgeInsets.zero,
                selectOnly: true,
                initialSelection: _language,
                dropdownMenuEntries: const [
                  DropdownMenuEntry(value: 'English', label: 'English'),
                  DropdownMenuEntry(value: 'Arabic', label: 'Arabic'),
                ],
                onSelected: (language) {
                  if (language == null) return;
                  setState(() => _language = language);
                },
              ),
            ),
            SizedBox(height: spacing.lg),
            Text('Notifications', style: sectionStyle),
            SizedBox(height: spacing.sm),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Challenge notifications'),
                    value: _challengeNotifications,
                    onChanged: (value) =>
                        setState(() => _challengeNotifications = value),
                  ),
                  SwitchListTile(
                    title: const Text('Challenge results'),
                    value: _challengeResults,
                    onChanged: (value) =>
                        setState(() => _challengeResults = value),
                  ),
                  SwitchListTile(
                    title: const Text('Daily challenge reminders'),
                    value: _dailyChallengeReminders,
                    onChanged: (value) =>
                        setState(() => _dailyChallengeReminders = value),
                  ),
                  SwitchListTile(
                    title: const Text('Streak reminders'),
                    value: _streakReminders,
                    onChanged: (value) =>
                        setState(() => _streakReminders = value),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
