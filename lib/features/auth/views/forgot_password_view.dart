import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/placeholder_body.dart';

/// Password recovery screen (placeholder).
class ForgotPasswordView extends StatelessWidget {
  const ForgotPasswordView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reset password')),
      body: PlaceholderBody(
        description: 'Enter your email to receive a reset link.',
        actions: [
          PlaceholderAction('Send link', () => context.pop(), primary: true),
        ],
      ),
    );
  }
}
