import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';

import '../../../core/widgets/placeholder_body.dart';
import '../widgets/theme_mode_selector.dart';

/// Settings screen: the theme choice and a link to the gameplay
/// preferences.
class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: PlaceholderBody(
        description: 'App appearance',
        children: [
          const ThemeModeSelector(),
          FilledButton.tonalIcon(
            onPressed: () => context.push(AppRoutes.gameplayPreferences),
            icon: const Icon(Icons.tune_rounded),
            label: const Text('Gameplay preferences'),
          ),
        ],
      ),
    );
  }
}
