import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/theme_context.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/voice_command_button.dart';
import '../../game/view_models/game_view_model.dart';
import '../view_models/results_view_model.dart';
import '../widgets/answer_review_sliver.dart';
import '../widgets/no_results_view.dart';
import '../widgets/player_review_chips.dart';
import '../widgets/results_actions.dart';
import '../widgets/results_summary_card.dart';
import '../widgets/standings_card.dart';

/// Results and answer review of the finished game: final score and stats,
/// pass-and-play standings, every answer, and "Play again" / "Home".
///
/// The [ResultsViewModel] is built ONCE, in the State, from the app-wide
/// [GameViewModel]'s finished game. So rotation keeps the selected player,
/// and the screen still shows the results while it animates out after
/// "Home" / "Play again" have cleared the game. Without a finished game a
/// friendly empty state is shown instead.
class ResultsView extends StatefulWidget {
  const ResultsView({super.key});

  @override
  State<ResultsView> createState() => _ResultsViewState();
}

class _ResultsViewState extends State<ResultsView> {
  late final GameViewModel _game = context.read<GameViewModel>();
  late final ResultsViewModel? _results = _createResults();

  ResultsViewModel? _createResults() {
    final config = _game.config;
    if (!_game.hasGame || !_game.isFinished || config == null) return null;
    return ResultsViewModel(results: _game.results, config: config);
  }

  @override
  void initState() {
    super.initState();
    _game.addListener(_showError);
    // A save that failed before this screen opened.
    WidgetsBinding.instance.addPostFrameCallback((_) => _showError());
  }

  @override
  void dispose() {
    _game.removeListener(_showError);
    _results?.dispose();
    super.dispose();
  }

  /// Shows a new error (e.g. "Couldn't save this match") once, then marks
  /// it as shown.
  void _showError() {
    final message = _game.errorMessage;
    if (message == null || !mounted) return;
    _game.clearErrorMessage();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  /// Clears the finished game and goes home (also system back).
  void _goHome() {
    if (_results != null) _game.quit();
    context.go(AppRoutes.home);
  }

  /// Opens Game Setup pre-filled with this game's settings (the config is
  /// passed as the route's `extra`), then clears the finished game.
  void _playAgain() {
    final config = _results?.config;
    if (config == null) {
      _goHome();
      return;
    }
    context.go(AppRoutes.setupFor(config.mode), extra: config);
    _game.quit();
  }

  /// Copies the result as text so the player can paste it into a chat.
  Future<void> _copyResult() async {
    final results = _results;
    if (results == null) return;
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: results.shareText));
    messenger.showSnackBar(
      const SnackBar(content: Text('Result copied. Paste it into a chat!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;
    // Two panes on tablets and in landscape; a short landscape phone that
    // is narrower than the breakpoint keeps the single column.
    final wide = MediaQuery.sizeOf(context).width >= Responsive.wideBreakpoint;
    final spacing = context.spacing;
    final actions = ResultsActions(
      onPlayAgain: _playAgain,
      onHome: _goHome,
      onCopy: _copyResult,
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goHome();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Results'),
          actions: const [VoiceCommandButton()],
          automaticallyImplyLeading: false,
        ),
        body: SafeArea(
          top: false,
          bottom: wide,
          child: results == null
              // No finished game here: don't quit (a game may still be running).
              ? NoResultsView(onHome: () => context.go(AppRoutes.home))
              : ChangeNotifierProvider.value(
                  value: results,
                  child: _ResultsBody(wide: wide, actions: actions),
                ),
        ),
        // Phone: sticky actions. As the Scaffold's bottom bar (not part of
        // the body) SnackBars float above them instead of covering them.
        bottomNavigationBar: results == null || wide
            ? null
            : SafeArea(
                top: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    spacing.mdLg,
                    spacing.sm,
                    spacing.mdLg,
                    spacing.md,
                  ),
                  child: actions,
                ),
              ),
      ),
    );
  }
}

/// Phone: one scrolling column (summary, standings, player chips, answers);
/// the actions sit in the Scaffold's bottom bar. Wide: summary, standings
/// and [actions] on the left; the answers scroll independently on the right.
class _ResultsBody extends StatelessWidget {
  const _ResultsBody({required this.wide, required this.actions});

  /// Two-pane layout (decided by ResultsView, which also places the
  /// phone's action bar).
  final bool wide;

  /// The Home / Play again buttons, shown in the left pane when [wide].
  final Widget actions;

  @override
  Widget build(BuildContext context) {
    final hasStandings = context.read<ResultsViewModel>().hasStandings;
    final spacing = context.spacing;
    final gap = SizedBox(height: spacing.mdLg);

    /// Answer review heading (with the player chips) and the answers.
    final reviewSlivers = [
      SliverPadding(
        padding: EdgeInsets.fromLTRB(
          spacing.mdLg,
          spacing.mdLg,
          spacing.mdLg,
          spacing.smMd,
        ),
        sliver: SliverList.list(
          children: [
            if (hasStandings) ...[
              const PlayerReviewChips(),
              SizedBox(height: spacing.md),
            ],
            const AnswerReviewHeader(),
          ],
        ),
      ),
      SliverPadding(
        padding: EdgeInsets.fromLTRB(
          spacing.mdLg,
          0,
          spacing.mdLg,
          spacing.mdLg,
        ),
        sliver: const AnswerReviewSliver(),
      ),
    ];

    final Widget body;
    if (!wide) {
      body = CustomScrollView(
        key: const PageStorageKey('results-phone'),
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              spacing.mdLg,
              spacing.mdLg,
              spacing.mdLg,
              0,
            ),
            sliver: SliverList.list(
              children: [
                const ResultsSummaryCard(),
                if (hasStandings) ...[gap, const StandingsCard()],
              ],
            ),
          ),
          ...reviewSlivers,
        ],
      );
    } else {
      body = Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              key: const PageStorageKey('results-summary'),
              padding: EdgeInsets.all(spacing.mdLg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const ResultsSummaryCard(),
                  if (hasStandings) ...[gap, const StandingsCard()],
                  gap,
                  actions,
                ],
              ),
            ),
          ),
          const VerticalDivider(),
          Expanded(
            child: CustomScrollView(
              key: const PageStorageKey('results-review'),
              slivers: reviewSlivers,
            ),
          ),
        ],
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: spacing.maxContentWidth),
        child: body,
      ),
    );
  }
}
