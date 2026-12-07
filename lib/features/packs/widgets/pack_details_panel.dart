import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';
import '../../../data/models/question_pack.dart';
import 'empty_packs_view.dart';
import 'pack_question_tile.dart';

/// Right-hand panel of the wide Packs layout: the selected pack's details
/// and questions, with an Edit button.
class PackDetailsPanel extends StatelessWidget {
  const PackDetailsPanel({super.key, required this.pack, required this.onEdit});

  /// The selected pack, or null when nothing is selected yet.
  final QuestionPack? pack;
  final void Function(QuestionPack pack) onEdit;

  @override
  Widget build(BuildContext context) {
    final pack = this.pack;
    if (pack == null) {
      return const EmptyPacksView(
        icon: Icons.touch_app_outlined,
        title: 'Select a pack',
        message: 'Tap one of your packs to see its questions here.',
      );
    }

    final spacing = context.spacing;
    final textTheme = context.textTheme;
    final colors = context.colors;
    final count = pack.questions.length;

    return ListView(
      // Extra bottom padding so the last question is not hidden by the
      // New pack button.
      padding: EdgeInsets.fromLTRB(
        spacing.lg,
        spacing.lg,
        spacing.lg,
        spacing.xl * 3,
      ),
      children: [
        Text(pack.title, style: textTheme.headlineSmall),
        if (pack.description.isNotEmpty) ...[
          SizedBox(height: spacing.xs),
          Text(
            pack.description,
            style: textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
        SizedBox(height: spacing.md),
        FilledButton.icon(
          onPressed: () => onEdit(pack),
          icon: const Icon(Icons.edit_rounded),
          label: const Text('Edit pack'),
        ),
        SizedBox(height: spacing.lg),
        Text(
          '$count ${count == 1 ? 'question' : 'questions'}',
          style: textTheme.titleMedium,
        ),
        SizedBox(height: spacing.sm),
        for (var i = 0; i < pack.questions.length; i++) ...[
          PackQuestionTile(number: i + 1, question: pack.questions[i]),
          SizedBox(height: spacing.sm),
        ],
      ],
    );
  }
}
