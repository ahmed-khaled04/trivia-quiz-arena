import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/widgets/placeholder_body.dart';
import '../../../data/models/game_mode.dart';

/// Home tab: daily challenge, streak and game modes (placeholder).
class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    void setup(GameMode mode) => context.push(AppRoutes.setupFor(mode));

    return Scaffold(
      appBar: AppBar(title: const Text('Home')),
      body: PlaceholderBody(
        description: 'Daily challenge, current streak and game modes.',
        actions: [
          PlaceholderAction('Solo', () => setup(GameMode.solo), primary: true),
          PlaceholderAction('Pass & play', () => setup(GameMode.passAndPlay)),
          PlaceholderAction(
            'Challenge a friend',
            () => setup(GameMode.challenge),
          ),
          PlaceholderAction('Custom pack', () => setup(GameMode.customPack)),
        ],
      ),
    );
  }
}
