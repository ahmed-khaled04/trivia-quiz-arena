import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/widgets/placeholder_body.dart';

/// Splash screen: logo with loading animation (placeholder).
class SplashView extends StatelessWidget {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Quiz Arena')),
      body: PlaceholderBody(
        description: 'Splash: logo with a loading animation.',
        actions: [
          PlaceholderAction(
            'Continue',
            () => context.go(AppRoutes.login),
            primary: true,
          ),
        ],
        children: const [CircularProgressIndicator()],
      ),
    );
  }
}
