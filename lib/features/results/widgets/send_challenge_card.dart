import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/theme_context.dart';
import '../../../core/utils/validators.dart';
import '../view_models/send_challenge_view_model.dart';

/// Results of a new challenge: sends the played questions and score to the
/// friend, whose nickname can still be corrected. After sending it only
/// says who was challenged.
class SendChallengeCard extends StatefulWidget {
  const SendChallengeCard({super.key});

  @override
  State<SendChallengeCard> createState() => _SendChallengeCardState();
}

class _SendChallengeCardState extends State<SendChallengeCard> {
  late final TextEditingController _nickname;

  @override
  void initState() {
    super.initState();
    _nickname = TextEditingController(
      text: context.read<SendChallengeViewModel>().friendNickname,
    );
  }

  @override
  void dispose() {
    _nickname.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    FocusScope.of(context).unfocus();
    await context.read<SendChallengeViewModel>().send();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SendChallengeViewModel>();
    final colors = context.colors;
    final spacing = context.spacing;
    final textTheme = context.textTheme;
    final count = vm.questions.length;
    final sent = vm.sent;
    final error = vm.errorMessage;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(spacing.mdLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  sent == null
                      ? Icons.sports_kabaddi_rounded
                      : Icons.check_circle_rounded,
                  color: sent == null
                      ? colors.primary
                      : context.quizColors.correct,
                ),
                SizedBox(width: spacing.sm),
                Expanded(
                  child: Text(
                    sent == null ? 'Challenge a friend' : 'Challenge sent',
                    style: textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            SizedBox(height: spacing.sm),
            if (sent != null)
              Text(
                '${sent.toNickname} will play the same $count questions '
                'to beat your ${vm.score} points.',
                style: textTheme.bodyMedium,
              )
            else ...[
              Text(
                'Send these $count questions and your ${vm.score} points '
                'for your friend to beat.',
                style: textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              SizedBox(height: spacing.md),
              TextField(
                controller: _nickname,
                enabled: !vm.isSending,
                onChanged: vm.setFriendNickname,
                onSubmitted: (_) => _send(),
                maxLength: Validators.maxNicknameLength,
                autocorrect: false,
                textInputAction: TextInputAction.send,
                decoration: InputDecoration(
                  labelText: "Friend's nickname",
                  prefixIcon: const Icon(Icons.alternate_email_rounded),
                  errorText: vm.nicknameError,
                  counterText: '',
                ),
              ),
              if (error != null) ...[
                SizedBox(height: spacing.sm),
                Text(
                  error,
                  style: textTheme.bodyMedium?.copyWith(color: colors.error),
                ),
              ],
              SizedBox(height: spacing.md),
              FilledButton.icon(
                onPressed: vm.canSend ? _send : null,
                icon: vm.isSending
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_rounded),
                label: Text(vm.isSending ? 'Sending…' : 'Send challenge'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
