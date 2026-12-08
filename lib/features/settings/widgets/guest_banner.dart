import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/theme_context.dart';
import '../../../core/widgets/tinted_icon_badge.dart';
import '../../auth/view_models/auth_view_model.dart';

/// "Create an account to save your progress" card at the top of Settings.
/// Shown only to guests; its button opens the Upgrade Guest Account page.
class GuestBanner extends StatelessWidget {
  const GuestBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final isGuest = context.watch<AuthViewModel>().isGuest;
    if (!isGuest) return const SizedBox.shrink();

    final colors = context.colors;
    final spacing = context.spacing;
    final textTheme = context.textTheme;

    return Padding(
      padding: EdgeInsets.only(bottom: spacing.lg),
      child: Card(
        color: colors.primaryContainer,
        child: Padding(
          padding: EdgeInsets.all(spacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TintedIconBadge(
                    icon: Icons.cloud_upload_rounded,
                    color: colors.primary,
                  ),
                  SizedBox(width: spacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Create an account to save your progress',
                          style: textTheme.titleMedium?.copyWith(
                            color: colors.onPrimaryContainer,
                          ),
                        ),
                        SizedBox(height: spacing.xs),
                        Text(
                          'Guest progress is lost when you sign out.',
                          style: textTheme.bodyMedium?.copyWith(
                            color: colors.onPrimaryContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: spacing.md),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: FilledButton.icon(
                  onPressed: () =>
                      context.pushNamed(AppRoutes.upgradeAccountName),
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                  label: const Text('Create account'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
