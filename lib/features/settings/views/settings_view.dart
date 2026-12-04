import 'package:flutter/material.dart';

import '../../../core/widgets/placeholder_body.dart';
import '../widgets/theme_mode_selector.dart';

/// Settings screen; currently only the theme choice.
class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: const PlaceholderBody(
        description: 'App appearance',
        children: [ThemeModeSelector()],
      ),
    );
  }
}
