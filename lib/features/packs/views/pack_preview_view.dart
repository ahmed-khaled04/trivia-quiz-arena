import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/game/game_config.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/theme_context.dart';
import '../../../core/widgets/info_pill.dart';
import '../../../data/models/difficulty.dart';
import '../../../data/models/game_mode.dart';
import '../../../data/models/question_pack.dart';
import '../widgets/empty_packs_view.dart';

/// Look at a shared pack before playing or downloading it: title, author,
/// question count and the first few questions.
///
/// Pops with `true` when the player taps Download; the Packs page then
/// copies the pack into "My Packs".
class PackPreviewView extends StatelessWidget {
  const PackPreviewView({super.key, required this.pack});

  /// How many questions are shown as a sample.
  static const sampleSize = 3;

  /// The shared pack, or null when it was not passed to the route.
  final QuestionPack? pack;

  /// Opens Game Setup in custom-pack mode with this pack already selected.
  void _play(BuildContext context, QuestionPack pack) {
    context.push(
      AppRoutes.setupFor(GameMode.customPack),
      // Setup re-selects a pack by its title (see GameSetupViewModel).
      extra: GameConfig(
        mode: GameMode.customPack,
        categoryName: pack.title,
        difficulty: Difficulty.medium,
        questionCount: pack.questions.length,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pack = this.pack;

    return Scaffold(
      appBar: AppBar(title: const Text('Pack preview')),
      body: pack == null
          ? EmptyPacksView(
              icon: Icons.error_outline_rounded,
              title: 'Pack not available',
              message: 'Go back and open the pack again.',
              actionLabel: 'Go back',
              onAction: () => context.pop(),
            )
          : _PreviewBody(
              pack: pack,
              onPlay: () => _play(context, pack),
              onDownload: () => context.pop(true),
            ),
    );
  }
}

class _PreviewBody extends StatelessWidget {
  const _PreviewBody({
    required this.pack,
    required this.onPlay,
    required this.onDownload,
  });

  final QuestionPack pack;
  final VoidCallback onPlay;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final textTheme = context.textTheme;
    final colors = context.colors;
    final count = pack.questions.length;
    final sample = pack.questions.take(PackPreviewView.sampleSize).toList();
    final canPlay = count >= GameConfig.minQuestions;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        spacing.mdLg,
        spacing.mdLg,
        spacing.mdLg,
        spacing.mdLg + MediaQuery.paddingOf(context).bottom,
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
        Wrap(
          spacing: spacing.sm,
          runSpacing: spacing.xs,
          children: [
            InfoPill(
              icon: Icons.person_rounded,
              label: pack.authorName,
              color: colors.onSurfaceVariant,
            ),
            InfoPill(
              icon: Icons.help_outline_rounded,
              label: '$count ${count == 1 ? 'question' : 'questions'}',
              color: colors.primary,
            ),
          ],
        ),
        SizedBox(height: spacing.lg),
        Text('Sample questions', style: textTheme.titleMedium),
        SizedBox(height: spacing.sm),
        // Only the question text: the answers stay hidden until you play.
        for (var i = 0; i < sample.length; i++)
          Card(
            margin: EdgeInsets.only(bottom: spacing.sm),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: colors.primaryContainer,
                child: Text(
                  '${i + 1}',
                  style: textTheme.labelLarge?.copyWith(
                    color: colors.onPrimaryContainer,
                  ),
                ),
              ),
              title: Text(sample[i].text),
            ),
          ),
        if (count > sample.length)
          Text(
            '+ ${count - sample.length} more',
            style: textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        SizedBox(height: spacing.lg),
        if (!canPlay) ...[
          Text(
            'This pack needs at least ${GameConfig.minQuestions} questions '
            'to be played.',
            style: textTheme.bodySmall?.copyWith(color: colors.error),
          ),
          SizedBox(height: spacing.sm),
        ],
        FilledButton.icon(
          onPressed: canPlay ? onPlay : null,
          icon: const Icon(Icons.play_arrow_rounded),
          label: const Text('Play this pack'),
        ),
        SizedBox(height: spacing.sm),
        OutlinedButton.icon(
          onPressed: onDownload,
          icon: const Icon(Icons.download_rounded),
          label: const Text('Download to My Packs'),
        ),
      ],
    );
  }
}
