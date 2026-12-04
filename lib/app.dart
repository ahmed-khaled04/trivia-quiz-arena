import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'core/theme/theme_context.dart';
import 'features/settings/view_models/theme_view_model.dart';
import 'features/settings/widgets/theme_mode_selector.dart';

/// Root widget: applies the light/dark themes and the user's saved choice.
class QuizArenaApp extends StatelessWidget {
  const QuizArenaApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeMode = context.watch<ThemeViewModel>().themeMode;

    return MaterialApp(
      title: 'Quiz Arena',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      // TODO(router step): replace with MaterialApp.router + go_router.
      home: const _ThemePreview(),
    );
  }
}

/// TEMPORARY screen to check the theme until the router and real screens
/// exist. Delete it in the router step.
class _ThemePreview extends StatelessWidget {
  const _ThemePreview();

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final quizColors = context.quizColors;

    return Scaffold(
      appBar: AppBar(title: const Text('Quiz Arena — Theme preview')),
      body: ListView(
        padding: EdgeInsets.all(spacing.md),
        children: [
          const ThemeModeSelector(),
          SizedBox(height: spacing.lg),
          Text('Display', style: context.textTheme.displaySmall),
          Text('Headline', style: context.textTheme.headlineMedium),
          Text('Body text', style: context.textTheme.bodyLarge),
          SizedBox(height: spacing.lg),
          Card(
            child: Padding(
              padding: EdgeInsets.all(spacing.md),
              child: Text('A card', style: context.textTheme.titleMedium),
            ),
          ),
          SizedBox(height: spacing.md),
          const TextField(decoration: InputDecoration(labelText: 'Nickname')),
          SizedBox(height: spacing.md),
          FilledButton(onPressed: () {}, child: const Text('Play')),
          SizedBox(height: spacing.sm),
          OutlinedButton(onPressed: () {}, child: const Text('Challenge')),
          SizedBox(height: spacing.md),
          Wrap(
            spacing: spacing.sm,
            children: [
              FilterChip(label: const Text('Easy'), onSelected: (_) {}),
              FilterChip(
                label: const Text('Medium'),
                selected: true,
                onSelected: (_) {},
              ),
              FilterChip(label: const Text('Hard'), onSelected: (_) {}),
            ],
          ),
          SizedBox(height: spacing.md),
          const LinearProgressIndicator(value: 0.6),
          SizedBox(height: spacing.md),
          _AnswerPreview(
            text: 'A. Paris',
            background: quizColors.correct,
            foreground: quizColors.onCorrect,
          ),
          SizedBox(height: spacing.sm),
          _AnswerPreview(
            text: 'B. Rome',
            background: quizColors.wrong,
            foreground: quizColors.onWrong,
          ),
          SizedBox(height: spacing.md),
          Wrap(
            spacing: spacing.sm,
            runSpacing: spacing.sm,
            children: [
              for (final color in quizColors.categoryAccents)
                CircleAvatar(backgroundColor: color),
            ],
          ),
        ],
      ),
    );
  }
}

/// TEMPORARY: rough answer-option look, replaced by the real widget later.
class _AnswerPreview extends StatelessWidget {
  const _AnswerPreview({
    required this.text,
    required this.background,
    required this.foreground,
  });

  final String text;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    return Container(
      padding: EdgeInsets.all(spacing.md + spacing.xs),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(spacing.radiusMd),
      ),
      child: Text(
        text,
        style: context.textTheme.titleMedium?.copyWith(color: foreground),
      ),
    );
  }
}
