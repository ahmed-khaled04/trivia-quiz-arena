import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/theme_context.dart';
import '../../../core/widgets/tinted_icon_badge.dart';
import '../../../data/models/answer_record.dart';
import '../widgets/answer_review_tile.dart';

/// Only the questions the player got wrong or ran out of time on, each with
/// the correct answer, so they can study them. Opened from Results.
class MistakesReviewView extends StatelessWidget {
  const MistakesReviewView({super.key, required this.answers});

  /// All of the player's answers in question order (from Results), or null
  /// when the page was opened without them (e.g. a web refresh).
  final List<AnswerRecord>? answers;

  /// Wrong and timed-out answers count as mistakes; skips do not.
  static bool isMistake(AnswerRecord record) =>
      !record.isCorrect && !record.skipped;

  @override
  Widget build(BuildContext context) {
    final answers = this.answers ?? const <AnswerRecord>[];
    // Keep each question's original number next to its record.
    final mistakes = [
      for (var i = 0; i < answers.length; i++)
        if (isMistake(answers[i])) (number: i + 1, record: answers[i]),
    ];
    final spacing = context.spacing;

    return Scaffold(
      appBar: AppBar(title: const Text('Mistakes review')),
      body: mistakes.isEmpty
          ? _NoMistakes(onBack: () => context.pop())
          : Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: spacing.maxContentWidth),
                child: ListView.separated(
                  padding: EdgeInsets.fromLTRB(
                    spacing.mdLg,
                    spacing.mdLg,
                    spacing.mdLg,
                    spacing.mdLg + MediaQuery.paddingOf(context).bottom,
                  ),
                  // One extra item: the summary line at the top.
                  itemCount: mistakes.length + 1,
                  separatorBuilder: (_, _) => SizedBox(height: spacing.smMd),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Text(
                        'You missed ${mistakes.length} of ${answers.length} '
                        'questions. Here are the right answers.',
                        style: context.textTheme.bodyLarge?.copyWith(
                          color: context.colors.onSurfaceVariant,
                        ),
                      );
                    }
                    final mistake = mistakes[index - 1];
                    return AnswerReviewTile(
                      number: mistake.number,
                      record: mistake.record,
                    );
                  },
                ),
              ),
            ),
    );
  }
}

/// Shown when every answer was right (or skipped).
class _NoMistakes extends StatelessWidget {
  const _NoMistakes({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(spacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TintedIconBadge(
              icon: Icons.emoji_events_rounded,
              color: context.quizColors.correct,
              iconSize: spacing.xl * 1.5,
            ),
            SizedBox(height: spacing.mdLg),
            Text('No mistakes!', style: context.textTheme.headlineSmall),
            SizedBox(height: spacing.sm),
            Text(
              'You did not miss a single question.',
              textAlign: TextAlign.center,
              style: context.textTheme.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
            SizedBox(height: spacing.lg),
            FilledButton(
              onPressed: onBack,
              child: const Text('Back to results'),
            ),
          ],
        ),
      ),
    );
  }
}
