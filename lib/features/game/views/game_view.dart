import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/game/game_engine.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/theme_context.dart';
import '../../../core/widgets/voice_command_button.dart';
import '../view_models/game_view_model.dart';
import '../widgets/game_status_views.dart';
import '../widgets/question_layout.dart';
import '../widgets/quit_game_dialog.dart';

/// Question screen: question, four options, countdown, score, streak and
/// the 50/50 and skip lifelines; plus the pass-the-phone hand-over in
/// pass-and-play.
///
/// All game state, including the countdown deadline, lives in the app-wide
/// [GameViewModel], so rotating or resizing never resets or pauses it. The
/// State only shows the view-model's error messages as SnackBars.
class GameView extends StatefulWidget {
  const GameView({super.key});

  @override
  State<GameView> createState() => _GameViewState();
}

class _GameViewState extends State<GameView> {
  late final GameViewModel _vm = context.read<GameViewModel>();

  @override
  void initState() {
    super.initState();
    _vm.addListener(_showError);
  }

  @override
  void dispose() {
    _vm.removeListener(_showError);
    super.dispose();
  }

  /// Shows a new error once (e.g. "Couldn't save this match"), then marks
  /// it as shown.
  void _showError() {
    final message = _vm.errorMessage;
    if (message == null || !mounted) return;
    _vm.clearErrorMessage();
    _showSnackBar(ScaffoldMessenger.of(context), message);
  }

  @override
  Widget build(BuildContext context) {
    final (hasGame, isLoading, phase, handOver) = context.select(
      (GameViewModel vm) => (
        vm.hasGame,
        vm.isLoading,
        vm.phase,
        // Captured here and passed down, so the hand-over view never reads
        // the next turn's state.
        vm.phase == GamePhase.betweenTurns
            ? (
                next: vm.nextPlayerName ?? '',
                previous: vm.currentPlayerName,
                score: vm.currentScore,
              )
            : null,
      ),
    );

    const voiceButton = VoiceCommandButton();
    final Widget body = switch (phase) {
      _ when !hasGame && isLoading => const Center(
        key: ValueKey('game-loading'),
        child: CircularProgressIndicator(),
      ),
      null => NoGameView(
        key: const ValueKey('no-game'),
        onHome: () => context.go(AppRoutes.home),
      ),
      GamePhase.betweenTurns => _WithCloseButton(
        key: const ValueKey('between-turns'),
        onClose: () => _onClose(context),
        trailing: voiceButton,
        child: PassThePhoneView(
          nextPlayerName: handOver!.next,
          previousPlayerName: handOver.previous,
          previousScore: handOver.score,
          onReady: _vm.startNextTurn,
        ),
      ),
      GamePhase.finished => GameFinishedView(
        key: const ValueKey('finished'),
        onSeeResults: () => context.go(AppRoutes.results),
      ),
      GamePhase.playing || GamePhase.setup => QuestionLayout(
        key: const ValueKey('playing'),
        onClose: () => _onClose(context),
        onNext: () => _next(context),
        trailing: voiceButton,
      ),
    };

    final hasHeader = switch (phase) {
      GamePhase.setup || GamePhase.playing || GamePhase.betweenTurns => true,
      _ => false,
    };

    return PopScope(
      // With a game running, back (button or gesture) asks first; on a
      // finished game it opens the results instead.
      canPop: !hasGame,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onClose(context);
      },
      child: Scaffold(
        appBar: hasHeader
            ? null
            : AppBar(
                automaticallyImplyLeading: false,
                actions: const [voiceButton],
              ),
        body: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            // Only the incoming child is shown (it fades in). Outgoing
            // children would read the view-model's NEW state while fading
            // out (an emptied question layout, an empty hand-over).
            layoutBuilder: (current, _) => current ?? const SizedBox.shrink(),
            child: body,
          ),
        ),
      ),
    );
  }

  /// X button and back: a finished game (already saved) goes to the
  /// results; otherwise confirm, quit and go home.
  static Future<void> _onClose(BuildContext context) async {
    final vm = context.read<GameViewModel>();
    if (vm.isFinished) {
      context.go(AppRoutes.results);
      return;
    }
    final quit = await showQuitGameDialog(context);
    if (!quit || !context.mounted) return;
    vm.quit();
    context.go(AppRoutes.home);
  }

  /// Moves on; opens the results exactly once, when this call finished the
  /// game (a second tap is a no-op in the view-model).
  static void _next(BuildContext context) {
    final vm = context.read<GameViewModel>();
    final before = vm.phase;
    vm.nextQuestion();
    if (before == GamePhase.finished || vm.phase != GamePhase.finished) return;

    // The save usually ends after this screen is gone, so its error is
    // reported through the root messenger, which outlives the route.
    final messenger = ScaffoldMessenger.of(context);
    vm.pendingSave?.then((_) {
      final message = vm.errorMessage;
      if (message == null) return; // none, or already shown by the listener
      vm.clearErrorMessage();
      _showSnackBar(messenger, message);
    });
    context.go(AppRoutes.results);
  }

  static void _showSnackBar(ScaffoldMessengerState messenger, String text) {
    messenger.showSnackBar(SnackBar(content: Text(text)));
  }
}

/// Puts a close (X) button above [child].
class _WithCloseButton extends StatelessWidget {
  const _WithCloseButton({
    super.key,
    required this.onClose,
    required this.trailing,
    required this.child,
  });

  final VoidCallback onClose;
  final Widget trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.all(context.spacing.sm),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: onClose,
                tooltip: 'Quit game',
                icon: const Icon(Icons.close_rounded),
              ),
              trailing,
            ],
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}
