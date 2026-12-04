import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/theme_context.dart';
import '../../../core/utils/validators.dart';
import '../view_models/auth_view_model.dart';
import '../widgets/auth_layout.dart';
import '../widgets/auth_link_row.dart';
import '../widgets/auth_snack_bar.dart';
import '../widgets/loading_button.dart';
import '../widgets/password_field.dart';

/// Login screen: email / password, plus links to registration, password
/// recovery and guest mode.
class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  // Kept here, above AuthLayout's phone / wide switch, so rotating never
  // loses what the player typed.
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _logIn() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthViewModel>();
    final ok = await auth.signIn(
      _emailController.text,
      _passwordController.text,
    );
    _handleResult(ok, auth);
  }

  Future<void> _continueAsGuest() async {
    final auth = context.read<AuthViewModel>();
    final ok = await auth.continueAsGuest();
    _handleResult(ok, auth);
  }

  void _handleResult(bool ok, AuthViewModel auth) {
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
    final pending = context.watch<AuthViewModel>().pendingAction;
    final busy = pending != null;

    return AuthLayout(
      title: 'Welcome back',
      subtitle: 'Log in to keep your streak going.',
      child: Form(
        key: _formKey,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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
                validator: Validators.password,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _logIn(),
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: busy
                      ? null
                      : () => context.push(AppRoutes.forgotPassword),
                  child: const Text('Forgot password?'),
                ),
              ),
              SizedBox(height: spacing.sm),
              LoadingButton(
                label: 'Log in',
                isLoading: pending == AuthAction.signIn,
                onPressed: busy ? null : _logIn,
              ),
              SizedBox(height: spacing.sm),
              AuthLinkRow(
                prompt: "Don't have an account?",
                linkLabel: 'Register',
                onPressed: busy ? null : () => context.push(AppRoutes.register),
              ),
              SizedBox(height: spacing.md),
              const OrDivider(),
              SizedBox(height: spacing.lg),
              OutlinedButton.icon(
                onPressed: busy ? null : _continueAsGuest,
                icon: pending == AuthAction.guest
                    ? SizedBox.square(
                        dimension: spacing.md,
                        child: const CircularProgressIndicator(),
                      )
                    : const Icon(Icons.person_outline_rounded),
                label: const Text('Continue as guest'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
