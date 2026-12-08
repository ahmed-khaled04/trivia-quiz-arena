import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_scroll_behavior.dart';
import 'core/theme/app_theme.dart';
import 'features/settings/view_models/theme_view_model.dart';

/// Root widget: applies the light/dark themes, the user's saved choice and
/// the app router.
class QuizArenaApp extends StatefulWidget {
  const QuizArenaApp({super.key, this.router});

  /// Optional router (for tests); by default one is created once.
  final GoRouter? router;

  @override
  State<QuizArenaApp> createState() => _QuizArenaAppState();
}

class _QuizArenaAppState extends State<QuizArenaApp> {
  // Created once and kept for the app's lifetime, so rebuilds (theme change,
  // rotation) never reset the navigation stack.
  late final GoRouter _router = widget.router ?? createAppRouter();

  @override
  void dispose() {
    if (widget.router == null) _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = context.watch<ThemeViewModel>().themeMode;

    return MaterialApp.router(
      title: 'Quiz Arena',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      scrollBehavior: const AppScrollBehavior(),
      routerConfig: _router,
    );
  }
}
