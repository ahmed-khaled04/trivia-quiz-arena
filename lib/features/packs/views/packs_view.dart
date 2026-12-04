import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/widgets/placeholder_body.dart';

/// Packs tab: the user's question packs (placeholder).
class PacksView extends StatelessWidget {
  const PacksView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Question packs')),
      body: PlaceholderBody(
        description: 'Your question packs: create, edit and share.',
        actions: [
          PlaceholderAction(
            'New pack',
            () => context.push(AppRoutes.packEditFor()),
            primary: true,
          ),
          PlaceholderAction(
            'Edit sample pack',
            () => context.push(AppRoutes.packEditFor('sample')),
          ),
        ],
      ),
    );
  }
}
