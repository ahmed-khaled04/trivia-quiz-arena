import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme_context.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/utils/validators.dart';
import '../view_models/auth_view_model.dart';

/// Edit Profile screen: lets the signed-in player change their nickname.
/// Opened from the Account section in Settings.
class EditProfileView extends StatefulWidget {
  const EditProfileView({super.key});

  @override
  State<EditProfileView> createState() => _EditProfileViewState();
}

class _EditProfileViewState extends State<EditProfileView> {
  // Kept in State so rotation and theme changes keep what was typed.
  final _formKey = GlobalKey<FormState>();
  late final _nicknameController = TextEditingController(
    text: context.read<AuthViewModel>().currentPlayer?.nickname ?? '',
  );

  @override
  void dispose() {
    _nicknameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final textTheme = context.textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: context.isWideLayout ? 600 : double.infinity,
            ),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: EdgeInsets.all(spacing.mdLg),
                children: [
                  Text('Nickname', style: textTheme.titleMedium),
                  SizedBox(height: spacing.sm),
                  TextFormField(
                    controller: _nicknameController,
                    textInputAction: TextInputAction.done,
                    autocorrect: false,
                    autofillHints: const [AutofillHints.nickname],
                    maxLength: Validators.maxNicknameLength,
                    decoration: const InputDecoration(
                      hintText: 'Nickname',
                      helperText: 'Letters, digits and _ only',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
