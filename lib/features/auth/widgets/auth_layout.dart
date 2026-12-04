import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';
import '../../../core/utils/responsive.dart';
import 'brand_header.dart';
import 'brand_panel.dart';

/// Shared scaffold of the login / register / forgot-password screens.
///
/// * Phone: one scrollable column with a small [BrandHeader] on top.
/// * Wide (tablet / landscape): [BrandPanel] on the left, form on the right.
///
/// [child] is built into a different subtree in each layout, so callers must
/// keep their form state (controllers, form key) ABOVE this widget. Giving
/// the `Form` a GlobalKey also lets Flutter move the whole form, including
/// field errors, between the two layouts on rotation.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.showBackButton = false,
  });

  /// Upper bound for the form column so it never stretches on tablets.
  static const double formMaxWidth = 440;

  final String title;
  final String subtitle;
  final Widget child;

  /// Shows a back button (for screens pushed on top of login).
  final bool showBackButton;

  @override
  Widget build(BuildContext context) {
    final isWide = context.isWideLayout;

    return Scaffold(
      appBar: showBackButton && !isWide ? AppBar() : null,
      body: ResponsiveLayout(phone: _buildPhone, wide: _buildWide),
    );
  }

  Widget _buildPhone(BuildContext context) {
    final spacing = context.spacing;

    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(spacing.lg),
          child: _FormColumn(
            children: [
              const BrandHeader(),
              SizedBox(height: spacing.xl),
              _Heading(title: title, subtitle: subtitle),
              SizedBox(height: spacing.lg),
              child,
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWide(BuildContext context) {
    final spacing = context.spacing;

    return Row(
      children: [
        const Expanded(child: BrandPanel()),
        Expanded(
          child: SafeArea(
            left: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showBackButton)
                  Padding(
                    padding: EdgeInsets.all(spacing.sm),
                    child: const BackButton(),
                  ),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.all(spacing.xl),
                      child: _FormColumn(
                        children: [
                          _Heading(title: title, subtitle: subtitle),
                          SizedBox(height: spacing.lg),
                          child,
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Width-limited, stretched column holding the heading and the form.
class _FormColumn extends StatelessWidget {
  const _FormColumn({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: AuthLayout.formMaxWidth),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

/// Screen title and a one-line explanation under it.
class _Heading extends StatelessWidget {
  const _Heading({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: context.textTheme.headlineMedium),
        SizedBox(height: context.spacing.xs),
        Text(
          subtitle,
          style: context.textTheme.bodyLarge?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
