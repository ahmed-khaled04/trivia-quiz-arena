import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/theme_context.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/utils/validators.dart';
import '../view_models/auth_view_model.dart';
import '../widgets/auth_snack_bar.dart';
import '../widgets/loading_button.dart';
import '../widgets/password_field.dart';

/// Change Password screen: current password, new password and confirmation.
/// Opened from the Account section in Settings; guests have no password, so
/// they see a short explanation instead of the form.
class ChangePasswordView extends StatefulWidget {
  const ChangePasswordView({super.key});

  @override
  State<ChangePasswordView> createState() => _ChangePasswordViewState();
}

class _ChangePasswordViewState extends State<ChangePasswordView> {
  // Kept in State so rotation and theme changes keep what was typed.
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  String? _validateNewPassword(String? value) {
    final error = Validators.password(value);
    if (error != null) return error;
    if (value == _currentController.text) {
      return 'New password must be different from the current one';
    }
    return null;
  }

  Future<void> _changePassword() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthViewModel>();
    final changed = await auth.changePassword(
      _currentController.text,
      _newController.text,
    );
    if (!mounted) return;
    if (!changed) {
      showAuthError(context, auth.errorMessage);
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Password changed')));
    context.canPop() ? context.pop() : context.go(AppRoutes.settings);
  }

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final auth = context.watch<AuthViewModel>();
    final hasAccount = auth.isSignedIn && !auth.isGuest;

    return Scaffold(
      appBar: AppBar(title: const Text('Change password')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: context.isWideLayout ? 600 : double.infinity,
            ),
            child: hasAccount
                ? Form(
                    key: _formKey,
                    child: ListView(
                      padding: EdgeInsets.all(spacing.mdLg),
                      children: [
                        PasswordField(
                          controller: _currentController,
                          hintText: 'Current password',
                          validator: Validators.password,
                        ),
                        SizedBox(height: spacing.md),
                        PasswordField(
                          controller: _newController,
                          hintText: 'New password',
                          autofillHints: const [AutofillHints.newPassword],
                          validator: _validateNewPassword,
                        ),
                        SizedBox(height: spacing.md),
                        PasswordField(
                          controller: _confirmController,
                          hintText: 'Confirm new password',
                          autofillHints: const [AutofillHints.newPassword],
                          textInputAction: TextInputAction.done,
                          validator: (value) => Validators.confirmPassword(
                            value,
                            _newController.text,
                          ),
                          onFieldSubmitted: (_) => _changePassword(),
                        ),
                        SizedBox(height: spacing.lg),
                        LoadingButton(
                          label: 'Change password',
                          isLoading:
                              auth.pendingAction == AuthAction.changePassword,
                          onPressed: _changePassword,
                        ),
                      ],
                    ),
                  )
                : Padding(
                    padding: EdgeInsets.all(spacing.lg),
                    child: Text(
                      "Guests don't have a password. Create an account to "
                      'set one.',
                      textAlign: TextAlign.center,
                      style: context.textTheme.bodyLarge,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
