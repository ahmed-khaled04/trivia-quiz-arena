import 'package:flutter/material.dart';

import '../../../core/widgets/placeholder_body.dart';

/// Leaderboard tab: global and weekly rankings (placeholder).
class LeaderboardView extends StatelessWidget {
  const LeaderboardView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Leaderboard')),
      body: const PlaceholderBody(description: 'Global and weekly rankings.'),
    );
  }
}
