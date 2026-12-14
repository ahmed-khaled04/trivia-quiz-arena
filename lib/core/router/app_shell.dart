import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/sync/connectivity_service.dart';
import '../../data/sync/sync_service.dart';
import '../theme/theme_context.dart';
import '../utils/responsive.dart';

/// Main app shell around the Home / Leaderboard / Packs / Profile tabs.
///
/// Bottom [NavigationBar] on phones, side [NavigationRail] on tablets and in
/// landscape. Each tab keeps its own navigation stack (StatefulShellRoute).
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _destinations = [
    (icon: Icons.home_outlined, selected: Icons.home, label: 'Home'),
    (
      icon: Icons.leaderboard_outlined,
      selected: Icons.leaderboard,
      label: 'Leaderboard',
    ),
    (
      icon: Icons.collections_bookmark_outlined,
      selected: Icons.collections_bookmark,
      label: 'Packs',
    ),
    (icon: Icons.person_outline, selected: Icons.person, label: 'Profile'),
  ];

  void _onSelect(int index) {
    // Tapping the current tab again pops it back to its first screen.
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = navigationShell.currentIndex;
    final isOffline = context.select<ConnectivityService?, bool>(
      (service) => service?.isOffline ?? false,
    );
    final content = Builder(
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isOffline) const _OfflineBanner(),
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeTop: isOffline,
              child: navigationShell,
            ),
          ),
        ],
      ),
    );

    if (context.isWideLayout) {
      return Scaffold(
        body: Row(
          children: [
            SafeArea(
              right: false,
              // Scrollable so 4 labelled destinations never overflow on very
              // short landscape windows; fills the height otherwise.
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: IntrinsicHeight(
                      child: NavigationRail(
                        selectedIndex: selectedIndex,
                        onDestinationSelected: _onSelect,
                        labelType: NavigationRailLabelType.all,
                        destinations: [
                          for (final d in _destinations)
                            NavigationRailDestination(
                              icon: Icon(d.icon),
                              selectedIcon: Icon(d.selected),
                              label: Text(d.label),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const VerticalDivider(),
            Expanded(child: content),
          ],
        ),
      );
    }

    return Scaffold(
      body: content,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: _onSelect,
        destinations: [
          for (final d in _destinations)
            NavigationDestination(
              icon: Icon(d.icon),
              selectedIcon: Icon(d.selected),
              label: d.label,
            ),
        ],
      ),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    final uploader = context.watch<PendingScoreUploader?>();
    final message = uploader == null
        ? 'You’re offline. Queued scores will wait until sync is available.'
        : 'You’re offline. Scores will be queued to sync when you reconnect.';
    final colors = context.colors;
    final spacing = context.spacing;

    return SafeArea(
      bottom: false,
      minimum: EdgeInsets.fromLTRB(
        spacing.md,
        spacing.xs,
        spacing.md,
        spacing.sm,
      ),
      child: Semantics(
        container: true,
        label: message,
        liveRegion: true,
        excludeSemantics: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.primaryContainer,
            borderRadius: BorderRadius.circular(spacing.radiusSm),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: spacing.smMd,
              vertical: spacing.sm,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.cloud_off_outlined,
                  size: 20,
                  color: colors.onPrimaryContainer,
                ),
                SizedBox(width: spacing.sm),
                Expanded(
                  child: Text(
                    message,
                    style: context.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurface,
                    ),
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
