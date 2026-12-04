import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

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
            Expanded(child: navigationShell),
          ],
        ),
      );
    }

    return Scaffold(
      body: navigationShell,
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
