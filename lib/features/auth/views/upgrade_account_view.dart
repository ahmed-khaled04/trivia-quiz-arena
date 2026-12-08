import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/theme_context.dart';
import '../../../core/utils/validators.dart';
import '../view_models/auth_view_model.dart';
import '../widgets/auth_layout.dart';
import '../widgets/auth_snack_bar.dart';
import '../widgets/loading_button.dart';
import '../widgets/password_field.dart';

/// Upgrade Guest Account screen: a guest picks a nickname, email and
/// password to turn their session into a real account, keeping their
/// progress. Uses the auth screens' [AuthLayout].
class UpgradeAccountView extends StatefulWidget {
  const UpgradeAccountView({super.key});

  @override
  State<UpgradeAccountView> createState() => _UpgradeAccountViewState();
}

class _UpgradeAccountViewState extends State<UpgradeAccountView> {
  // Kept above AuthLayout's phone / wide switch so rotation keeps the input.
  final _formKey = GlobalKey<FormState>();
  final _nicknameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void dispose() {
    _nicknameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _createAccount() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthViewModel>();
    final upgraded = await auth.upgradeGuest(
      _nicknameController.text,
      _emailController.text,
      _passwordController.text,
    );
    if (!mounted) return;
    if (!upgraded) {
      showAuthError(context, auth.errorMessage);
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Account created. Your progress is saved.'),
        ),
      );
    context.canPop() ? context.pop() : context.go(AppRoutes.settings);
  }

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final auth = context.watch<AuthViewModel>();

    if (!auth.isGuest) {
      return AuthLayout(
        title: 'Create your account',
        subtitle: 'This page is for guests.',
        showBackButton: true,
        child: Text(
          auth.isSignedIn
              ? 'You already have an account.'
              : 'Continue as a guest first, then create your account here.',
          style: context.textTheme.bodyLarge,
        ),
      );
    }

    return AuthLayout(
      title: 'Create your account',
      subtitle: 'Keep your score, streaks and progress from this guest game.',
      showBackButton: true,
      child: Form(
        key: _formKey,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nicknameController,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                autofillHints: const [AutofillHints.newUsername],
                maxLength: Validators.maxNicknameLength,
                validator: Validators.nickname,
                decoration: const InputDecoration(
                  hintText: 'Nickname',
                  helperText: 'Letters, digits and _ only',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
              ),
              SizedBox(height: spacing.sm),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                autofillHints: const [AutofillHints.email],
                validator: Validators.email,
                decoration: const InputDecoration(
                  hintText: 'Email',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
              ),
              SizedBox(height: spacing.md),
              PasswordField(
                controller: _passwordController,
                hintText: 'Password',
                autofillHints: const [AutofillHints.newPassword],
                validator: Validators.password,
              ),
              SizedBox(height: spacing.md),
              PasswordField(
                controller: _confirmController,
                hintText: 'Confirm password',
                autofillHints: const [AutofillHints.newPassword],
                textInputAction: TextInputAction.done,
                validator: (value) =>
                    Validators.confirmPassword(value, _passwordController.text),
                onFieldSubmitted: (_) => _createAccount(),
              ),
              SizedBox(height: spacing.lg),
              LoadingButton(
                label: 'Create account',
                isLoading: auth.pendingAction == AuthAction.upgradeGuest,
                onPressed: _createAccount,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
