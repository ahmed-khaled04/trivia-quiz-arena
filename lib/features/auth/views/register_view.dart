import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/widgets/placeholder_body.dart';

/// Registration screen (placeholder).
class RegisterView extends StatelessWidget {
  const RegisterView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create account')),
      body: PlaceholderBody(
        description: 'Register with a nickname, email and password.',
        actions: [
          PlaceholderAction(
            'Sign up',
            () => context.go(AppRoutes.home),
            primary: true,
          ),
        ],
      ),
    );
  }
}
