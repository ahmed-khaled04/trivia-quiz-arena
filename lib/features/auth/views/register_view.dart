import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/theme_context.dart';
import '../../../core/utils/validators.dart';
import '../view_models/auth_view_model.dart';
import '../widgets/auth_layout.dart';
import '../widgets/auth_navigation.dart';
import '../widgets/auth_link_row.dart';
import '../widgets/auth_snack_bar.dart';
import '../widgets/loading_button.dart';
import '../widgets/password_field.dart';

/// Registration screen: nickname, email, password and confirmation.
class RegisterView extends StatefulWidget {
  const RegisterView({super.key});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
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

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthViewModel>();
    final ok = await auth.register(
      _nicknameController.text,
      _emailController.text,
      _passwordController.text,
    );
    if (!mounted) return;
    if (ok) {
      context.go(AppRoutes.home);
    } else {
      showAuthError(context, auth.errorMessage);
    }
  }

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final isLoading = context.watch<AuthViewModel>().isLoading;

    return AuthLayout(
      title: 'Create account',
      subtitle: 'Pick a nickname your friends will see on the leaderboard.',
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
                onFieldSubmitted: (_) => _register(),
              ),
              SizedBox(height: spacing.lg),
              LoadingButton(
                label: 'Create account',
                isLoading: isLoading,
                onPressed: _register,
              ),
              SizedBox(height: spacing.sm),
              AuthLinkRow(
                prompt: 'Already have an account?',
                linkLabel: 'Log in',
                onPressed: isLoading ? null : context.backToLogin,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
