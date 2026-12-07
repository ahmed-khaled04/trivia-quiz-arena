import 'package:flutter/material.dart';

import '../theme/theme_context.dart';
import 'tinted_icon_badge.dart';

class VoiceCommandButton extends StatelessWidget {
  const VoiceCommandButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Voice command',
      icon: const Icon(Icons.mic_none_rounded),
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => const _VoiceCommandSheet(),
      ),
    );
  }
}

class _VoiceCommandSheet extends StatelessWidget {
  const _VoiceCommandSheet();

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          spacing.lg,
          spacing.sm,
          spacing.lg,
          spacing.lg,
        ),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TintedIconBadge(
                icon: Icons.mic_rounded,
                color: context.colors.primary,
              ),
              SizedBox(height: spacing.md),
              Semantics(
                header: true,
                child: Text(
                  'Listening…',
                  style: context.textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
              ),
              SizedBox(height: spacing.md),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
