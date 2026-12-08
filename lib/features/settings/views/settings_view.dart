import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/theme_context.dart';
import '../../../core/utils/responsive.dart';
import '../../../data/models/settings_preferences.dart';
import '../view_models/settings_view_model.dart';
import '../widgets/account_section.dart';
import '../widgets/guest_banner.dart';
import '../widgets/theme_mode_selector.dart';

class SettingsView extends StatefulWidget {
  const SettingsView({super.key});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  final _languageController = TextEditingController();

  @override
  void dispose() {
    _languageController.dispose();
    super.dispose();
  }

  void _showSaveError() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Couldn't save the preference. Try again.")),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<SettingsViewModel>();
    final spacing = context.spacing;
    final sectionStyle = context.textTheme.titleMedium;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: context.isWideLayout ? 600 : double.infinity,
            ),
            child: ListView(
              padding: EdgeInsets.all(spacing.mdLg),
              children: [
                const GuestBanner(),
                const AccountSection(),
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
                  child: DropdownMenu<SettingsLanguage>(
                    expandedInsets: EdgeInsets.zero,
                    selectOnly: true,
                    controller: _languageController,
                    initialSelection: viewModel.language,
                    dropdownMenuEntries: [
                      for (final language in SettingsLanguage.values)
                        DropdownMenuEntry(
                          value: language,
                          label: language.label,
                        ),
                    ],
                    onSelected: (language) async {
                      if (language == null) return;
                      final saved = await viewModel.setLanguage(language);
                      if (!saved && mounted) {
                        _languageController.text = viewModel.language.label;
                        _showSaveError();
                      }
                    },
                  ),
                ),
                SizedBox(height: spacing.lg),
                Text('Notifications', style: sectionStyle),
                SizedBox(height: spacing.sm),
                Card(
                  child: Column(
                    children: [
                      for (final preference in NotificationPreference.values)
                        SwitchListTile(
                          title: Text(preference.label),
                          value: viewModel.isNotificationEnabled(preference),
                          onChanged: (enabled) async {
                            final saved = await viewModel
                                .setNotificationPreference(preference, enabled);
                            if (!saved && mounted) _showSaveError();
                          },
                        ),
                    ],
                  ),
                ),
                SizedBox(height: spacing.lg),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.tune_rounded),
                    title: const Text('Gameplay preferences'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () =>
                        context.pushNamed(AppRoutes.gameplayPreferencesName),
                  ),
                ),
                SizedBox(height: spacing.sm),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.info_outline_rounded),
                    title: const Text('About'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.pushNamed(AppRoutes.aboutName),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
