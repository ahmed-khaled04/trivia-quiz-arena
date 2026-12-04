import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/validators.dart';
import '../view_models/game_setup_view_model.dart';
import 'setup_section.dart';

/// Challenge mode: the nickname of the friend to challenge, validated with
/// [Validators.nickname]. The [controller] is owned by the screen's State.
class FriendNicknameField extends StatelessWidget {
  const FriendNicknameField({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<GameSetupViewModel>();

    return SetupSection(
      title: 'Challenge a friend',
      child: TextField(
        controller: controller,
        onChanged: vm.setFriendNickname,
        maxLength: Validators.maxNicknameLength,
        autocorrect: false,
        decoration: InputDecoration(
          hintText: "Friend's nickname",
          prefixIcon: const Icon(Icons.alternate_email_rounded),
          errorText: vm.friendNicknameError,
          counterText: '',
        ),
      ),
    );
  }
}
