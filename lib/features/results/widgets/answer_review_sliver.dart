import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme_context.dart';
import '../view_models/results_view_model.dart';
import 'answer_review_tile.dart';

/// "Answer review" heading for the review list, with the selected player's
/// name in pass-and-play.
class AnswerReviewHeader extends StatelessWidget {
  const AnswerReviewHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final name = context.select<ResultsViewModel, String?>(
      (vm) => vm.hasStandings ? vm.selected?.name : null,
    );

    return Text(
      name == null ? 'Answer review' : "$name's answers",
      style: context.textTheme.titleLarge,
    );
  }
}

/// The selected player's answers as a lazily built sliver list (one
/// [AnswerReviewTile] per question), so long games never build every tile.
class AnswerReviewSliver extends StatelessWidget {
  const AnswerReviewSliver({super.key});

  @override
  Widget build(BuildContext context) {
    context.select<ResultsViewModel, int>((vm) => vm.selectedIndex);
    final answers = context.read<ResultsViewModel>().selected?.answers;
    final spacing = context.spacing;

    if (answers == null || answers.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.all(spacing.lg),
          child: Text(
            'No answers to review.',
            textAlign: TextAlign.center,
            style: context.textTheme.bodyLarge?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
        ),
      );
    }
    return SliverList.separated(
      itemCount: answers.length,
      separatorBuilder: (_, _) => SizedBox(height: spacing.smMd),
      itemBuilder: (_, i) =>
          AnswerReviewTile(number: i + 1, record: answers[i]),
    );
  }
}
