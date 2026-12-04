import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/widgets/placeholder_body.dart';
import '../../../data/models/game_mode.dart';

/// Game setup: category, difficulty, question count and player names
/// (placeholder).
class GameSetupView extends StatelessWidget {
  const GameSetupView({super.key, required this.mode});

  /// Parsed from the `?mode=` query param (defaults to solo).
  final GameMode mode;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Game setup')),
      body: PlaceholderBody(
        description:
            'Mode: ${mode.label}\nPick category, difficulty, number of questions '
            'and 2-4 player names for pass-and-play.',
        actions: [
          PlaceholderAction(
            'Start game',
            () => context.go(AppRoutes.game),
            primary: true,
          ),
        ],
      ),
    );
  }
}
