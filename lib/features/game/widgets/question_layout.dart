import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme_context.dart';
import '../../../core/utils/responsive.dart';
import '../view_models/game_view_model.dart';
import 'answer_feedback.dart';
import 'answer_options.dart';
import 'game_top_bar.dart';
import 'lifelines_row.dart';
import 'pause_overlay.dart';
import 'question_card.dart';
import 'score_streak_row.dart';

/// The playing state of the game screen, arranged for the window:
///
/// * phone portrait: one scrolling column, options in one column, the
///   lifelines / feedback pinned at the bottom;
/// * short landscape (height under 600 dp, e.g. phones): question and timer
///   on the left, the 2×2 options on the right with the lifelines / feedback
///   pinned below them; each side scrolls so nothing overflows;
/// * other wide windows (tablets in either orientation): one column with the
///   options in a 2×2 grid and the lifelines / feedback pinned at the bottom.
///
/// While the game is paused, a [PauseOverlay] replaces everything below the
/// top bar.
class QuestionLayout extends StatelessWidget {
  const QuestionLayout({
    super.key,
    required this.onClose,
    required this.onNext,
    this.trailing,
  });

  /// Close (X) button: confirm, then quit.
  final VoidCallback onClose;

  /// "Next" / "See results" after a resolved question.
  final VoidCallback onNext;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final wide = context.isWideLayout;
    final size = MediaQuery.sizeOf(context);
    // Side by side only when a stacked layout would not fit the height:
    // landscape windows under the same 600 dp used for widths.
    final sideBySide =
        size.width > size.height && size.height < Responsive.wideBreakpoint;
    final gap = SizedBox(height: spacing.md);
    final isPaused = context.select((GameViewModel vm) => vm.isPaused);

    final status = const ScoreStreakRow();
    const question = _AnimatedQuestion();
    final actions = _ActionsArea(onNext: onNext);

    final Widget body;
    if (sideBySide) {
      body = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _ScrollColumn(
              padding: EdgeInsetsDirectional.fromSTEB(
                spacing.mdLg,
                spacing.sm,
                spacing.sm,
                spacing.mdLg,
              ),
              children: [status, gap, question],
            ),
          ),
          // Options scroll; lifelines / Next stay pinned below them.
          Expanded(
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                0,
                0,
                spacing.mdLg,
                spacing.md,
              ),
              child: Column(
                children: [
                  Expanded(
                    child: _ScrollColumn(
                      padding: EdgeInsetsDirectional.fromSTEB(
                        spacing.sm,
                        spacing.sm,
                        0,
                        spacing.smMd,
                      ),
                      children: const [AnswerOptions(grid: true)],
                    ),
                  ),
                  Padding(
                    padding: EdgeInsetsDirectional.only(start: spacing.sm),
                    child: actions,
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    } else {
      body = Column(
        children: [
          Expanded(
            child: _ScrollColumn(
              padding: EdgeInsets.fromLTRB(
                spacing.mdLg,
                spacing.sm,
                spacing.mdLg,
                spacing.md,
              ),
              children: [
                status,
                gap,
                question,
                SizedBox(height: spacing.lg),
                AnswerOptions(grid: wide),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              spacing.mdLg,
              0,
              spacing.mdLg,
              spacing.mdLg,
            ),
            child: actions,
          ),
        ],
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: spacing.maxContentWidth),
        child: Column(
          children: [
            GameTopBar(onClose: onClose, trailing: trailing),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: isPaused
                    ? PauseOverlay(
                        key: const ValueKey('paused'),
                        onQuit: onClose,
                      )
                    : KeyedSubtree(
                        key: const ValueKey('question'),
                        child: body,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A padded, scrollable, stretched column.
class _ScrollColumn extends StatelessWidget {
  const _ScrollColumn({required this.padding, required this.children});

  final EdgeInsetsGeometry padding;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

/// The question card, fading in whenever the question (or player) changes.
class _AnimatedQuestion extends StatelessWidget {
  const _AnimatedQuestion();

  @override
  Widget build(BuildContext context) {
    final (question, player) = context.select(
      (GameViewModel vm) => (vm.currentQuestion, vm.currentPlayerName),
    );
    if (question == null) return const SizedBox.shrink();

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: KeyedSubtree(
        key: ValueKey('$player/${question.id}'),
        child: QuestionCard(question: question),
      ),
    );
  }
}

/// Lifelines while the question is open; the feedback banner and the Next
/// button once it is resolved.
class _ActionsArea extends StatelessWidget {
  const _ActionsArea({required this.onNext});

  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final (outcome, last, moreTurns, showCorrect) = context.select(
      (GameViewModel vm) => (
        vm.lastOutcome,
        vm.isLastQuestion,
        vm.hasMoreTurns,
        vm.config?.showCorrectAnswer ?? true,
      ),
    );
    final nextLabel = !last
        ? 'Next'
        : moreTurns
        ? 'Finish turn'
        : 'See results';

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: outcome == null
          ? const LifelinesRow(key: ValueKey('lifelines'))
          : AnswerFeedback(
              outcome: outcome,
              nextLabel: nextLabel,
              onNext: onNext,
              showCorrectAnswer: showCorrect,
            ),
    );
  }
}
