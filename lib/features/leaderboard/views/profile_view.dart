import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/theme_context.dart';
import '../view_models/profile_view_model.dart';
import '../widgets/profile_header.dart';
import '../widgets/profile_stats_row.dart';

/// Profile tab: the player's nickname and lifetime stats, with a link to
/// Settings.
class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => ProfileViewModel(context.read())..load(),
      child: const _ProfileScreen(),
    );
  }
}

class _ProfileScreen extends StatelessWidget {
  const _ProfileScreen();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProfileViewModel>();
    final spacing = context.spacing;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(AppRoutes.settings),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.all(spacing.md),
        children: [
          ProfileHeader(nickname: vm.nickname, isGuest: vm.isGuest),
          SizedBox(height: spacing.lg),
          ProfileStatsRow(
            gamesPlayed: vm.gamesPlayed,
            totalScore: vm.totalScore,
            accuracyPercent: vm.accuracyPercent,
            bestStreakDays: vm.bestStreakDays,
          ),
        ],
      ),
    );
  }
}
