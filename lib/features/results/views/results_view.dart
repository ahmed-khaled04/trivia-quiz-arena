import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/widgets/placeholder_body.dart';

/// Results and answer review (placeholder).
class ResultsView extends StatelessWidget {
  const ResultsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Results')),
      body: PlaceholderBody(
        description: 'Final score and a review of every answer.',
        actions: [
          PlaceholderAction(
            'Back to home',
            () => context.go(AppRoutes.home),
            primary: true,
          ),
        ],
      ),
    );
  }
}
