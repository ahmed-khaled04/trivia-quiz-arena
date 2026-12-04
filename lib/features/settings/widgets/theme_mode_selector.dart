import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../view_models/theme_view_model.dart';

/// Light / System / Dark switch. Used on the Settings screen.
class ThemeModeSelector extends StatelessWidget {
  const ThemeModeSelector({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ThemeViewModel>();

    return SegmentedButton<ThemeMode>(
      segments: const [
        ButtonSegment(
          value: ThemeMode.light,
          icon: Icon(Icons.light_mode_outlined),
          label: Text('Light'),
        ),
        ButtonSegment(
          value: ThemeMode.system,
          icon: Icon(Icons.brightness_auto_outlined),
          label: Text('System'),
        ),
        ButtonSegment(
          value: ThemeMode.dark,
          icon: Icon(Icons.dark_mode_outlined),
          label: Text('Dark'),
        ),
      ],
      selected: {viewModel.themeMode},
      onSelectionChanged: (selection) =>
          viewModel.setThemeMode(selection.first),
    );
  }
}
