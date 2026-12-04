import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';

/// Navigation shared by the auth screens.
extension AuthNavigation on BuildContext {
  /// Returns to login: pops when the screen was pushed on top of it, or
  /// replaces the stack when it was opened directly (deep link, restore).
  void backToLogin() => canPop() ? pop() : go(AppRoutes.login);
}
