import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/theme_context.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/utils/validators.dart';
import '../view_models/auth_view_model.dart';
import '../widgets/auth_snack_bar.dart';
import '../widgets/avatar_picker.dart';
import '../widgets/loading_button.dart';

/// Edit Profile screen: lets the signed-in player change their avatar and
/// nickname.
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
  late String? _avatarId = context
      .read<AuthViewModel>()
      .currentPlayer
      ?.avatarId;

  @override
  void dispose() {
    _nicknameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthViewModel>();
    final saved = await auth.updateProfile(
      nickname: _nicknameController.text,
      avatarId: _avatarId,
    );
    if (!mounted) return;
    if (!saved) {
      showAuthError(context, auth.errorMessage);
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Profile saved')));
    context.canPop() ? context.pop() : context.go(AppRoutes.settings);
  }

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final textTheme = context.textTheme;
    final saving =
        context.watch<AuthViewModel>().pendingAction ==
        AuthAction.updateProfile;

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
                  Center(
                    // Rebuilds as the nickname changes so the initial stays
                    // in step while no avatar is picked.
                    child: ListenableBuilder(
                      listenable: _nicknameController,
                      builder: (context, _) => PlayerAvatar(
                        nickname: _nicknameController.text,
                        avatarId: _avatarId,
                        radius: 44,
                      ),
                    ),
                  ),
                  SizedBox(height: spacing.lg),
                  Text('Avatar', style: textTheme.titleMedium),
                  SizedBox(height: spacing.sm),
                  AvatarPicker(
                    selectedId: _avatarId,
                    onSelected: (id) => setState(() => _avatarId = id),
                  ),
                  SizedBox(height: spacing.lg),
                  Text('Nickname', style: textTheme.titleMedium),
                  SizedBox(height: spacing.sm),
                  TextFormField(
                    controller: _nicknameController,
                    textInputAction: TextInputAction.done,
                    autocorrect: false,
                    autofillHints: const [AutofillHints.nickname],
                    maxLength: Validators.maxNicknameLength,
                    validator: Validators.nickname,
                    onFieldSubmitted: (_) => _save(),
                    decoration: const InputDecoration(
                      hintText: 'Nickname',
                      helperText: 'Letters, digits and _ only',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                  ),
                  SizedBox(height: spacing.lg),
                  LoadingButton(
                    label: 'Save',
                    isLoading: saving,
                    onPressed: _save,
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
