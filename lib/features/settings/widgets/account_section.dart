import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/theme_context.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/info_pill.dart';
import '../../auth/view_models/auth_view_model.dart';
import '../../auth/widgets/avatar_picker.dart';
import '../../auth/widgets/auth_snack_bar.dart';

/// Settings "Account" section: who is signed in (nickname, email or a guest
/// badge) and a sign-out button that asks for confirmation first. Guests get
/// a sign-in button that opens Login instead. Shows nothing when no one is
/// signed in.
class AccountSection extends StatelessWidget {
  const AccountSection({super.key});

  Future<void> _signOut(BuildContext context) async {
    final auth = context.read<AuthViewModel>();
    final confirmed = await showConfirmDialog(
      context,
      title: 'Sign out?',
      message: 'You can sign back in at any time.',
      confirmLabel: 'Sign out',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;

    final signedOut = await auth.signOut();
    if (!context.mounted) return;
    if (signedOut) {
      context.go(AppRoutes.login);
    } else {
      showAuthError(context, auth.errorMessage);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final player = auth.currentPlayer;
    if (player == null) return const SizedBox.shrink();

    final colors = context.colors;
    final spacing = context.spacing;
    final textTheme = context.textTheme;
    final nickname = player.nickname;
    final email = player.email;
    final signingOut = auth.pendingAction == AuthAction.signOut;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Account', style: textTheme.titleMedium),
        SizedBox(height: spacing.sm),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: PlayerAvatar(
                  nickname: nickname,
                  avatarId: player.avatarId,
                ),
                title: Text(
                  nickname,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: player.isGuest
                    ? const Text('Playing as a guest')
                    : email == null
                    ? null
                    : Text(email, maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: player.isGuest
                    ? InfoPill(
                        icon: Icons.person_outline_rounded,
                        label: 'Guest',
                        color: colors.tertiary,
                      )
                    : null,
              ),
              const Divider(height: 1),
              if (!player.isGuest) ...[
                ListTile(
                  enabled: !auth.isLoading,
                  leading: const Icon(Icons.edit_outlined),
                  title: const Text('Edit profile'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.pushNamed(AppRoutes.editProfileName),
                ),
                const Divider(height: 1),
                ListTile(
                  enabled: !auth.isLoading,
                  leading: const Icon(Icons.lock_reset_rounded),
                  title: const Text('Change password'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.pushNamed(AppRoutes.changePasswordName),
                ),
                const Divider(height: 1),
              ],
              if (player.isGuest) ...[
                ListTile(
                  enabled: !auth.isLoading,
                  leading: const Icon(Icons.person_add_alt_1_rounded),
                  title: const Text('Create account'),
                  subtitle: const Text('Keep your progress'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.pushNamed(AppRoutes.upgradeAccountName),
                ),
                const Divider(height: 1),
              ],
              // Guests have no account to leave: they get a way to sign in.
              if (player.isGuest)
                ListTile(
                  enabled: !auth.isLoading,
                  leading: Icon(Icons.login_rounded, color: colors.primary),
                  title: Text(
                    'Sign in',
                    style: TextStyle(color: colors.primary),
                  ),
                  onTap: () => context.go(AppRoutes.login),
                )
              else
                ListTile(
                  enabled: !auth.isLoading,
                  leading: signingOut
                      ? SizedBox.square(
                          dimension: spacing.lg,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : Icon(Icons.logout_rounded, color: colors.error),
                  title: Text(
                    'Sign out',
                    style: TextStyle(color: colors.error),
                  ),
                  onTap: () => _signOut(context),
                ),
            ],
          ),
        ),
        SizedBox(height: spacing.lg),
      ],
    );
  }
}
