import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme_context.dart';
import '../../../data/models/gameplay_prefs.dart';
import '../view_models/gameplay_preferences_view_model.dart';

/// Gameplay Preferences: seconds per question, showing the correct answer
/// after a wrong one, and vibration on answer. Opened from Settings.
class GameplayPreferencesView extends StatelessWidget {
  const GameplayPreferencesView({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => GameplayPreferencesViewModel(context.read()),
      child: const _PreferencesScreen(),
    );
  }
}

class _PreferencesScreen extends StatelessWidget {
  const _PreferencesScreen();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<GameplayPreferencesViewModel>();
    final prefs = vm.prefs;
    final spacing = context.spacing;
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(title: const Text('Gameplay preferences')),
      body: Align(
        alignment: Alignment.topCenter,
        // Keeps the page readable on tablets and in landscape.
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: spacing.maxContentWidth),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              spacing.md,
              spacing.md,
              spacing.md,
              spacing.lg + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              const _SectionTitle('Timer'),
              Card(
                child: Padding(
                  padding: EdgeInsets.all(spacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Seconds per question',
                        style: context.textTheme.titleSmall,
                      ),
                      SizedBox(height: spacing.smMd),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<int>(
                          segments: [
                            for (final seconds in GameplayPrefs.secondsOptions)
                              ButtonSegment(
                                value: seconds,
                                label: Text('${seconds}s'),
                              ),
                          ],
                          selected: {prefs.secondsPerQuestion},
                          showSelectedIcon: false,
                          onSelectionChanged: (selection) =>
                              vm.setSecondsPerQuestion(selection.first),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: spacing.lg),
              const _SectionTitle('Feedback'),
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: const Icon(Icons.check_circle_outline_rounded),
                      title: const Text('Show the correct answer'),
                      subtitle: const Text(
                        'After a wrong answer or a timeout.',
                      ),
                      value: prefs.showCorrectAnswer,
                      onChanged: vm.setShowCorrectAnswer,
                      // Keeps the "off" thumb visible in the dark theme.
                      inactiveThumbColor: colors.onSurfaceVariant,
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      secondary: const Icon(Icons.vibration_rounded),
                      title: const Text('Vibrate on answer'),
                      subtitle: const Text('A short buzz when you pick one.'),
                      value: prefs.vibrateOnAnswer,
                      onChanged: vm.setVibrateOnAnswer,
                      // Keeps the "off" thumb visible in the dark theme.
                      inactiveThumbColor: colors.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
              SizedBox(height: spacing.md),
              Text(
                'Changes apply to your next game.',
                textAlign: TextAlign.center,
                style: context.textTheme.bodySmall?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: context.spacing.xs,
        bottom: context.spacing.sm,
      ),
      child: Text(
        text,
        style: context.textTheme.titleMedium?.copyWith(
          color: context.colors.primary,
        ),
      ),
    );
  }
}
