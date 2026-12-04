import 'package:flutter/widgets.dart';

/// The two layout classes the app designs for.
///
/// Breakpoint choice: a layout is [wide] when the available width is at
/// least [Responsive.wideBreakpoint] (600 dp, the Material "medium" window
/// class start) OR the device is in landscape. Every tablet is >= 600 dp
/// wide; the orientation check also catches small phones whose landscape
/// width is just under 600 dp. Everything else is [compact] (phone portrait).
enum ScreenSize { compact, wide }

/// Breakpoint logic shared by every screen.
abstract final class Responsive {
  /// Width (in logical pixels) from which the wide layout is used.
  static const double wideBreakpoint = 600;

  /// Classifies a window by its [size].
  static ScreenSize sizeOf(Size size) {
    final isLandscape = size.width > size.height;
    return size.width >= wideBreakpoint || isLandscape
        ? ScreenSize.wide
        : ScreenSize.compact;
  }
}

/// `context.screenSize` / `context.isWideLayout` short-hands.
///
/// Uses `MediaQuery.sizeOf`, so only widgets that read it rebuild when the
/// window size changes (e.g. on rotation).
extension ResponsiveContext on BuildContext {
  ScreenSize get screenSize => Responsive.sizeOf(MediaQuery.sizeOf(this));

  /// True on tablets and in landscape: use side rails, 2x2 answer grids...
  bool get isWideLayout => screenSize == ScreenSize.wide;
}

/// Builds [phone] on compact layouts and [wide] on tablets / landscape.
class ResponsiveLayout extends StatelessWidget {
  const ResponsiveLayout({super.key, required this.phone, required this.wide});

  /// Builder for phone portrait.
  final WidgetBuilder phone;

  /// Builder for tablets and landscape.
  final WidgetBuilder wide;

  @override
  Widget build(BuildContext context) {
    return context.isWideLayout ? wide(context) : phone(context);
  }
}
