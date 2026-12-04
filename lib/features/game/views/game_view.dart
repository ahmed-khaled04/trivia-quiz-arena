import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/widgets/placeholder_body.dart';

/// Question screen: question, 4 options, timer, score and lifelines
/// (placeholder).
class GameView extends StatelessWidget {
  const GameView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Question')),
      body: PlaceholderBody(
        description:
            'Question, 4 options, countdown timer, score and the '
            '50/50 and skip lifelines.',
        actions: [
          PlaceholderAction(
            'Finish game',
            () => context.go(AppRoutes.results),
            primary: true,
          ),
        ],
      ),
    );
  }
}
