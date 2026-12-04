import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/widgets/placeholder_body.dart';

/// Profile tab: challenges, accuracy charts and match history (placeholder).
class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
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
      body: PlaceholderBody(
        description:
            'Sent and received challenges, accuracy charts and match history.',
        actions: [
          PlaceholderAction('Settings', () => context.push(AppRoutes.settings)),
        ],
      ),
    );
  }
}
