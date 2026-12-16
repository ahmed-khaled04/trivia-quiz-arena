import 'package:flutter/material.dart';

import '../../../core/game/game_config.dart';
import '../../../core/game/scoring_rules.dart';
import '../../../core/theme/theme_context.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/tinted_icon_badge.dart';
import '../../../data/models/difficulty.dart';
import '../../../data/models/game_mode.dart';

class HowToPlayView extends StatelessWidget {
  const HowToPlayView({super.key});

  @override
  Widget build(BuildContext context) {
    const rules = ScoringRules();
    final spacing = context.spacing;
    final modes = GameMode.values.map((mode) => mode.label).join(' · ');
    final difficulties = Difficulty.values
        .map((level) => level.label)
        .join(', ');

    return Scaffold(
      appBar: AppBar(title: const Text('How to play')),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: Responsive.wideBreakpoint,
            ),
            child: ListView(
              padding: EdgeInsets.all(spacing.mdLg),
              children: [
                _RuleSection(
                  icon: Icons.sports_esports_rounded,
                  title: 'Game modes',
                  details: [
                    modes,
                    'In Solo, play a timed round and aim for your best score.',
                  ],
                ),
                _RuleSection(
                  icon: Icons.tune_rounded,
                  title: 'Game setup',
                  details: [
                    'Choose a category or Any category, a difficulty '
                        '($difficulties), and ${GameConfig.minQuestions}–'
                        '${GameConfig.maxQuestions} questions.',
                    'The question pool prioritizes your chosen difficulty. '
                        'A round may include other difficulties or fewer '
                        'questions if the pool is small.',
                  ],
                ),
                _RuleSection(
                  icon: Icons.stars_rounded,
                  title: 'Scoring',
                  details: [
                    'Each correct answer earns ${rules.basePoints} base points. '
                        'Add the time bonus, then apply the streak multiplier. '
                        'The final score for the answer is rounded to the nearest point.',
                    'Wrong answers and timeouts earn 0 points.',
                  ],
                ),
                _RuleSection(
                  icon: Icons.bolt_rounded,
                  title: 'Time bonus',
                  details: [
                    'Earn up to ${rules.maxTimeBonus} extra points for a correct '
                        'answer. The bonus is proportional to the time left '
                        'and is rounded to the nearest point.',
                  ],
                ),
                _RuleSection(
                  icon: Icons.local_fire_department_rounded,
                  title: 'Answer streaks',
                  details: [
                    'Each earlier consecutive correct answer adds '
                        '${rules.streakStepPercent} percentage points to your '
                        'multiplier, up to a maximum of '
                        '${rules.maxMultiplierPercent}%.',
                    'A wrong answer or timeout resets your streak.',
                  ],
                ),
                _RuleSection(
                  icon: Icons.timer_outlined,
                  title: 'Countdown timer',
                  details: [
                    'Each question starts with '
                        '${rules.questionDuration.inSeconds} seconds. '
                        'Answer before the timer reaches zero. Pause and resume '
                        'to continue with the same time remaining.',
                  ],
                ),
                const _RuleSection(
                  icon: Icons.contrast_rounded,
                  title: 'Lifelines',
                  details: [
                    '50/50 removes two wrong answers from the current question.',
                    'Skip ends the question for 0 points and keeps your streak.',
                    'You can use each lifeline once per player, before answering.',
                  ],
                ),
                _RuleSection(
                  icon: Icons.people_alt_outlined,
                  title: GameMode.passAndPlay.label,
                  details: [
                    '${GameConfig.minPlayers}–${GameConfig.maxPlayers} players '
                        'with different names take turns on one device. Each '
                        'player answers the same set of questions, with a fresh '
                        'score, streak, and set of lifelines.',
                    'After everyone plays, the highest score wins. Players '
                        'with the same highest score share the win.',
                  ],
                ),
                const _RuleSection(
                  icon: Icons.person_add_alt_1_outlined,
                  title: 'Friend challenges',
                  details: [
                    "Enter your friend's nickname and play a round using the "
                        'solo rules, with the default timer.',
                    'On the results, send the same questions and your score '
                        'to your friend. Only their first attempt counts.',
                  ],
                ),
                _RuleSection(
                  icon: Icons.library_books_outlined,
                  title: 'Custom question packs',
                  details: [
                    'Create a pack in the Packs tab, or choose an existing pack '
                        'under My packs or Shared packs in Custom Pack setup.',
                    'A pack needs at least ${GameConfig.minQuestions} questions. '
                        'The game uses up to ${GameConfig.maxQuestions} questions '
                        'from the pack in order.',
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RuleSection extends StatelessWidget {
  const _RuleSection({
    required this.icon,
    required this.title,
    required this.details,
  });

  final IconData icon;
  final String title;
  final List<String> details;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final textTheme = context.textTheme;

    return Padding(
      padding: EdgeInsets.only(bottom: spacing.smMd),
      child: Card(
        child: Padding(
          padding: EdgeInsets.all(spacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ExcludeSemantics(
                    child: TintedIconBadge(
                      icon: icon,
                      color: context.colors.primary,
                    ),
                  ),
                  SizedBox(width: spacing.smMd),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(title, style: textTheme.titleLarge),
                    ),
                  ),
                ],
              ),
              for (final detail in details) ...[
                SizedBox(height: spacing.sm),
                Text(detail, style: textTheme.bodyMedium),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
