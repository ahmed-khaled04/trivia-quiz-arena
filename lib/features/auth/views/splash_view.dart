import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_brand.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/theme_context.dart';
import '../../../core/utils/responsive.dart';
import '../../../data/repositories/settings_repository.dart';
import '../view_models/auth_view_model.dart';
import '../widgets/app_logo.dart';

/// Animated splash that opens onboarding on first launch, or Home or Login
/// for returning players after [SplashView.duration].
class SplashView extends StatefulWidget {
  const SplashView({super.key});

  /// How long the splash stays up before navigating.
  static const duration = Duration(seconds: 2);

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView>
    with SingleTickerProviderStateMixin {
  // One controller drives both the entrance animation and the hand-off. It
  // lives in this State, which survives rotation, so rotating neither
  // restarts the animation nor schedules a second navigation.
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<double> _scale;
  late final Future<void> _restoring;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    // Runs during the animation, so it rarely adds any waiting.
    _restoring = context.read<AuthViewModel>().restoreSession();
    _controller = AnimationController(
      vsync: this,
      duration: SplashView.duration,
    )..addStatusListener(_onStatus);
    _fade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, 0.35, curve: Curves.easeOut),
    );
    _scale = Tween<double>(begin: 0.6, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0, 0.5, curve: Curves.easeOutBack),
      ),
    );
    _controller.forward();
  }

  Future<void> _onStatus(AnimationStatus status) async {
    if (status != AnimationStatus.completed || _navigated || !mounted) return;
    _navigated = true;
    if (!context.read<SettingsRepository>().hasSeenOnboarding()) {
      context.go(AppRoutes.onboarding);
      return;
    }
    await _restoring;
    if (!mounted) return;
    final signedIn = context.read<AuthViewModel>().isSignedIn;
    context.go(signedIn ? AppRoutes.home : AppRoutes.login);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final colors = context.colors;
    final textTheme = context.textTheme;

    final logo = FadeTransition(
      opacity: _fade,
      child: ScaleTransition(
        scale: _scale,
        child: const AppLogo(onBrand: true),
      ),
    );
    final title = FadeTransition(
      opacity: _fade,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            AppBrand.name,
            textAlign: TextAlign.center,
            style: textTheme.displaySmall?.copyWith(color: colors.onPrimary),
          ),
          SizedBox(height: spacing.sm),
          Text(
            AppBrand.tagline,
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(
              color: colors.onPrimary.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
    final loader = CircularProgressIndicator(
      color: colors.onPrimary,
      semanticsLabel: 'Loading',
    );

    return Scaffold(
      backgroundColor: colors.primary,
      body: SafeArea(
        child: Center(
          // Scrolls on very short landscape windows instead of overflowing.
          child: SingleChildScrollView(
            padding: EdgeInsets.all(spacing.lg),
            child: ResponsiveLayout(
              phone: (_) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  logo,
                  SizedBox(height: spacing.lg),
                  title,
                  SizedBox(height: spacing.xl),
                  loader,
                ],
              ),
              wide: (_) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  logo,
                  SizedBox(width: spacing.xl),
                  Flexible(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        title,
                        SizedBox(height: spacing.lg),
                        loader,
                      ],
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
