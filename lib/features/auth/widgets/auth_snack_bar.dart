import 'package:flutter/material.dart';

/// Shows an auth error [message] in a floating SnackBar, replacing any
/// visible one. Does nothing when [message] is null.
void showAuthError(BuildContext context, String? message) {
  if (message == null) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
