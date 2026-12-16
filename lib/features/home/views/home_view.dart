import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/theme_context.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/voice_command_button.dart';
import '../../../data/models/game_mode.dart';
import '../view_models/home_view_model.dart';
import '../widgets/daily_challenge_card.dart';
import '../widgets/game_modes_grid.dart';
import '../widgets/home_header.dart';
import '../widgets/home_status_views.dart';
import '../widgets/streak_card.dart';

/// Home tab: greeting, current streak, daily challenge and game modes.
///
/// Phones get one scrolling column; tablets / landscape get two columns
/// (player info + daily challenge on the left, game modes on the right).
class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => HomeViewModel(
        quizRepository: context.read(),
        authRepository: context.read(),
      )..load(),
      child: const Scaffold(body: SafeArea(child: _HomeBody())),
    );
  }
}

class _HomeBody extends StatelessWidget {
  const _HomeBody();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HomeViewModel>();

    // Once data is loaded, errors from a refresh show as a SnackBar (see
    // [_onRefresh]) and the dashboard stays visible.
    final Widget child;
    if (!vm.hasData && vm.errorMessage != null) {
      child = HomeErrorView(message: vm.errorMessage!, onRetry: vm.refresh);
    } else if (!vm.hasData) {
      child = const HomeLoadingView();
    } else {
      child = ResponsiveLayout(
        phone: (_) => const _HomeContent(wide: false),
        // Two columns need room: next to the navigation rail a small
        // landscape phone can leave less than the breakpoint, so it keeps
        // the single column there.
        wide: (_) => LayoutBuilder(
          builder: (_, constraints) => _HomeContent(
            wide: constraints.maxWidth >= Responsive.wideBreakpoint,
          ),
        ),
      );
    }

    return RefreshIndicator(onRefresh: () => _onRefresh(context), child: child);
  }

  /// Refreshes and, if it fails while the dashboard is shown, tells the
  /// player why with a SnackBar that can retry.
  Future<void> _onRefresh(BuildContext context) async {
    final vm = context.read<HomeViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    await vm.refresh();
    final error = vm.errorMessage;
    if (error != null && vm.hasData) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(error),
            persist: false,
            action: SnackBarAction(
              label: 'Retry',
              onPressed: () {
                if (context.mounted) _onRefresh(context);
              },
            ),
          ),
        );
    }
  }
}

/// The loaded dashboard, in the phone or wide arrangement.
class _HomeContent extends StatelessWidget {
  const _HomeContent({required this.wide});

  final bool wide;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HomeViewModel>();
    final spacing = context.spacing;
    final gap = SizedBox(height: spacing.mdLg);

    final header = HomeHeader(
      name: vm.displayName,
      initial: vm.avatarInitial,
      totalScore: vm.totalScore,
      // Switches to the Profile tab of the shell.
      onAvatarTap: () => context.go(AppRoutes.profile),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Notifications',
            icon: const Icon(Icons.notifications_none_rounded),
            onPressed: () => context.push(AppRoutes.notifications),
          ),
          const VoiceCommandButton(),
        ],
      ),
    );
    final streak = StreakCard(
      currentDays: vm.currentStreakDays,
      bestDays: vm.bestStreakDays,
      message: vm.streakMessage,
    );
    final daily = DailyChallengeCard(
      challenge: vm.dailyChallenge!,
      // MS2: pass the daily challenge's category, difficulty and question
      // count to setup. For now it starts a regular solo game.
      onPlay: () => context.push(AppRoutes.setupFor(GameMode.solo)),
    );
    final modes = GameModesGrid(
      onSelect: (mode) => context.push(AppRoutes.setupFor(mode)),
    );

    final Widget body = wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [header, gap, streak, gap, daily],
                ),
              ),
              SizedBox(width: spacing.lg),
              Expanded(child: modes),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [header, gap, streak, gap, daily, gap, modes],
          );

    return SingleChildScrollView(
      // Always scrollable so pull-to-refresh works even when content fits.
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.all(spacing.mdLg),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: spacing.maxContentWidth),
          child: body,
        ),
      ),
    );
  }
}
