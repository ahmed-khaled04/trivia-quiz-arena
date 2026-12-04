import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/widgets/placeholder_body.dart';

/// Login screen with links to registration, password recovery and guest mode
/// (placeholder).
class LoginView extends StatelessWidget {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Log in')),
      body: PlaceholderBody(
        description: 'Log in with email and password.',
        actions: [
          PlaceholderAction(
            'Log in',
            () => context.go(AppRoutes.home),
            primary: true,
          ),
          PlaceholderAction(
            'Continue as guest',
            () => context.go(AppRoutes.home),
          ),
          PlaceholderAction(
            'Create account',
            () => context.push(AppRoutes.register),
          ),
          PlaceholderAction(
            'Forgot password?',
            () => context.push(AppRoutes.forgotPassword),
          ),
        ],
      ),
    );
  }
}
