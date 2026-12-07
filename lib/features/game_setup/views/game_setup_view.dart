import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/game/game_config.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/theme_context.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/voice_command_button.dart';
import '../../../data/models/game_mode.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../game/view_models/game_view_model.dart';
import '../view_models/game_setup_view_model.dart';
import '../widgets/category_section.dart';
import '../widgets/difficulty_picker.dart';
import '../widgets/friend_nickname_field.dart';
import '../widgets/pack_section.dart';
import '../widgets/player_names_editor.dart';
import '../widgets/question_count_picker.dart';
import '../widgets/start_game_bar.dart';

/// Game setup: category (or pack), difficulty, number of questions and,
/// depending on the [mode], player names or the friend to challenge.
///
/// Phones get one scrolling column with a sticky Start button; tablets and
/// landscape get two columns (categories / packs left, options and Start
/// right).
class GameSetupView extends StatelessWidget {
  const GameSetupView({super.key, required this.mode, this.initialConfig});

  /// Parsed from the `?mode=` query param (defaults to solo).
  final GameMode mode;

  /// Previous game's settings to pre-fill ("Play again"); passed as the
  /// route's `extra`. Ignored when null or for a different [mode].
  final GameConfig? initialConfig;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => GameSetupViewModel(
        mode: mode,
        quizRepository: context.read(),
        packRepository: context.read(),
        initialConfig: initialConfig,
        gameplayPrefs: context.read<SettingsRepository>().loadGameplayPrefs(),
      )..load(),
      child: _GameSetupScreen(mode: mode),
    );
  }

  /// App bar title for each mode.
  static String titleFor(GameMode mode) => switch (mode) {
    GameMode.solo => 'Solo game',
    GameMode.passAndPlay => 'Pass & Play',
    GameMode.challenge => 'Challenge a friend',
    GameMode.customPack => 'Custom pack',
  };
}

/// Owns the text controllers ABOVE the responsive layout switch, so typed
/// names survive rotation, and runs the Start action.
class _GameSetupScreen extends StatefulWidget {
  const _GameSetupScreen({required this.mode});

  final GameMode mode;

  @override
  State<_GameSetupScreen> createState() => _GameSetupScreenState();
}

class _GameSetupScreenState extends State<_GameSetupScreen> {
  late final List<TextEditingController> _playerControllers;
  late final TextEditingController _friendController;

  /// Removed controllers are disposed after the frame that drops their field.
  final List<TextEditingController> _retired = [];

  /// Cached so [dispose] can cancel a start still fetching questions.
  late GameViewModel _game;

  @override
  void initState() {
    super.initState();
    final vm = context.read<GameSetupViewModel>();
    _playerControllers = [
      for (final name in vm.playerNames) TextEditingController(text: name),
    ];
    _friendController = TextEditingController(text: vm.friendNickname);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _game = context.read<GameViewModel>();
  }

  @override
  void dispose() {
    // Leaving Setup while questions are still loading must not start a
    // hidden game (with its ticker) once the fetch completes. quit()
    // notifies listeners, which is not allowed while the tree is being
    // unmounted, so it runs in a microtask right after this frame. If the
    // fetch wins that race, _start's `!mounted` branch quits instead.
    if (_game.isLoading) {
      final game = _game;
      scheduleMicrotask(() {
        if (game.isLoading) game.quit();
      });
    }
    for (final c in [..._playerControllers, ..._retired, _friendController]) {
      c.dispose();
    }
    super.dispose();
  }

  void _addPlayer() {
    final name = context.read<GameSetupViewModel>().addPlayer();
    if (name == null) return;
    setState(() => _playerControllers.add(TextEditingController(text: name)));
  }

  void _removePlayer(int index) {
    if (!context.read<GameSetupViewModel>().removePlayer(index)) return;
    final removed = _playerControllers.removeAt(index);
    _retired.add(removed);
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_retired.remove(removed)) removed.dispose();
    });
  }

  Future<void> _start() async {
    FocusScope.of(context).unfocus();
    final setup = context.read<GameSetupViewModel>();
    final game = _game;
    final messenger = ScaffoldMessenger.of(context);

    final error = setup.validationError;
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
      return;
    }

    final config = setup.buildConfig([
      for (final c in _playerControllers) c.text,
    ]);
    final ok = setup.usesPacks
        ? await game.startWithQuestions(config, setup.buildPackQuestions())
        : await game.startGame(config);
    if (!mounted) {
      // The player left Setup meanwhile: don't keep a game nobody sees.
      if (ok) game.quit();
      return;
    }

    if (ok) {
      context.go(AppRoutes.game);
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            game.errorMessage ?? "Couldn't start the game. Please try again.",
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final mode = widget.mode;
    final spacing = context.spacing;
    final gap = SizedBox(height: spacing.lg);

    final picker = mode == GameMode.customPack
        ? const PackSection()
        : const CategorySection();
    final friend = mode == GameMode.challenge
        ? FriendNicknameField(controller: _friendController)
        : null;
    final options = <Widget>[
      // Packs have no difficulty of their own, so there is nothing to pick.
      if (mode != GameMode.customPack) const DifficultyPicker(),
      if (mode != GameMode.customPack) const QuestionCountPicker(),
      if (mode == GameMode.passAndPlay)
        PlayerNamesEditor(
          controllers: _playerControllers,
          onAdd: _addPlayer,
          onRemove: _removePlayer,
        ),
    ];
    final startBar = StartGameBar(onStart: _start);

    Widget scroll(List<Widget> children) => SingleChildScrollView(
      padding: EdgeInsets.all(spacing.mdLg),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) gap,
            children[i],
          ],
        ],
      ),
    );

    Widget phone() => Column(
      children: [
        Expanded(child: scroll([?friend, picker, ...options])),
        startBar,
      ],
    );

    Widget wide() => Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: scroll([picker])),
        const VerticalDivider(),
        Expanded(
          child: Column(
            children: [
              Expanded(child: scroll([?friend, ...options])),
              startBar,
            ],
          ),
        ),
      ],
    );

    // Opened from Home, setup sits on top of it and the AppBar shows the
    // usual back arrow. Opened with `go` (Play again on the results screen,
    // or a deep link) there is nothing to pop, so back goes home instead.
    final canPop = context.canPop();
    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(AppRoutes.home);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(GameSetupView.titleFor(mode)),
          actions: [
            IconButton(
              tooltip: 'How to play',
              icon: const Icon(Icons.help_outline_rounded),
              onPressed: () => context.pushNamed(
                AppRoutes.howToPlayName,
                queryParameters: {AppRoutes.modeParam: mode.name},
              ),
            ),
            const VoiceCommandButton(),
          ],
          leading: canPop
              ? null
              : BackButton(onPressed: () => context.go(AppRoutes.home)),
        ),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: spacing.maxContentWidth),
              child: ResponsiveLayout(
                phone: (_) => phone(),
                // A short landscape phone can be narrower than the breakpoint;
                // it keeps the single column there.
                wide: (_) => LayoutBuilder(
                  builder: (_, constraints) =>
                      constraints.maxWidth >= Responsive.wideBreakpoint
                      ? wide()
                      : phone(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
