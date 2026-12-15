import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme_context.dart';
import '../../../core/utils/validators.dart';
import '../view_models/auth_view_model.dart';
import '../widgets/auth_layout.dart';
import '../widgets/auth_navigation.dart';
import '../widgets/auth_snack_bar.dart';
import '../widgets/loading_button.dart';

/// Password recovery: asks for an email, then confirms the link was sent.
class ForgotPasswordView extends StatefulWidget {
  const ForgotPasswordView({super.key});

  @override
  State<ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<ForgotPasswordView> {
  // Kept above AuthLayout's phone / wide switch so rotation keeps the input
  // and the "sent" confirmation.
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  /// Email the reset link went to; non-null switches to the confirmation.
  String? _sentTo;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthViewModel>();
    final email = _emailController.text.trim();
    final ok = await auth.sendPasswordReset(email);
    if (!mounted) return;
    if (ok) {
      setState(() => _sentTo = email);
    } else {
      showAuthError(context, auth.errorMessage);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sentTo = _sentTo;
    if (sentTo != null) {
      return AuthLayout(
        title: 'Check your inbox',
        subtitle: 'Follow the link in the email to choose a new password.',
        showBackButton: true,
        child: _SentConfirmation(
          email: sentTo,
          onBackToLogin: context.backToLogin,
        ),
      );
    }

    final isLoading = context.watch<AuthViewModel>().isLoading;

    return AuthLayout(
      title: 'Forgot password?',
      subtitle: "Enter your email and we'll send you a reset link.",
      showBackButton: true,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.send,
              autocorrect: false,
              autofillHints: const [AutofillHints.email],
              validator: Validators.email,
              onFieldSubmitted: (_) => _send(),
              decoration: const InputDecoration(
                hintText: 'Email',
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
            SizedBox(height: context.spacing.lg),
            LoadingButton(
              label: 'Send reset link',
              isLoading: isLoading,
              onPressed: _send,
            ),
          ],
        ),
      ),
    );
  }
}

/// Success state: mail icon, where the link went and a way back to login.
class _SentConfirmation extends StatelessWidget {
  const _SentConfirmation({required this.email, required this.onBackToLogin});

  final String email;
  final VoidCallback onBackToLogin;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final colors = context.colors;
    final quizColors = context.quizColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            padding: EdgeInsets.all(spacing.lg),
            decoration: BoxDecoration(
              color: quizColors.correct.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.mark_email_read_rounded,
              size: spacing.xl * 2,
              color: quizColors.correct,
            ),
          ),
        ),
        SizedBox(height: spacing.lg),
        Text(
          'If an account exists for this email, we sent a reset link to',
          textAlign: TextAlign.center,
          style: context.textTheme.bodyLarge?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        SizedBox(height: spacing.xs),
        Text(
          email,
          textAlign: TextAlign.center,
          style: context.textTheme.titleMedium,
        ),
        SizedBox(height: spacing.xl),
        FilledButton(
          onPressed: onBackToLogin,
          child: const Text('Back to login'),
        ),
      ],
    );
  }
}
