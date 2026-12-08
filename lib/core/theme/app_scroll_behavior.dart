import 'package:flutter/material.dart';

/// App-wide scroll behavior: removes Android's stretch overscroll effect,
/// which scales the page contents when a list is pulled past its end and
/// makes cards look distorted. Lists simply stop at their edges instead.
/// Scroll physics are unchanged (iOS still bounces).
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}
