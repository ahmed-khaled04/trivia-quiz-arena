import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/theme_context.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/tinted_icon_badge.dart';
import '../../auth/view_models/auth_view_model.dart';
import '../view_models/onboarding_view_model.dart';

class OnboardingView extends StatelessWidget {
  const OnboardingView({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => OnboardingViewModel(context.read()),
      child: const _OnboardingScreen(),
    );
  }
}

class _OnboardingScreen extends StatefulWidget {
  const _OnboardingScreen();

  @override
  State<_OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<_OnboardingScreen> {
  static const _slides = [
    _OnboardingSlide(
      icon: Icons.person_rounded,
      title: 'Play Solo',
      description: 'Choose a category and difficulty, then answer timed trivia questions to build your score.',
    ),
    _OnboardingSlide(
      icon: Icons.groups_rounded,
      title: 'Pass & Play',
      description: 'Take turns with up to four players on one device and compare scores at the end.',
    ),
    _OnboardingSlide(
      icon: Icons.bolt_rounded,
      title: 'Challenge Friends',
      description: 'Enter a friend’s nickname, choose your settings, and play a timed practice round on this device.',
    ),
  ];

  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final saved = await context.read<OnboardingViewModel>().complete();
    if (!mounted || !saved) return;

    final signedIn = context.read<AuthViewModel>().isSignedIn;
    context.go(signedIn ? AppRoutes.home : AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final colors = context.colors;
    final isLast = _page == _slides.length - 1;
    final viewModel = context.watch<OnboardingViewModel>();
    final canComplete = viewModel.canComplete;
    final VoidCallback onPrimaryPressed = isLast
        ? _finish
        : () => _controller.nextPage(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          );

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: Responsive.wideBreakpoint,
            ),
            child: Column(
              children: [
                Expanded(
                  child: PageView(
                    controller: _controller,
                    onPageChanged: (page) => setState(() => _page = page),
                    children: _slides,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    spacing.lg,
                    spacing.sm,
                    spacing.lg,
                    spacing.md,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Semantics(
                        container: true,
                        liveRegion: true,
                        label: 'Page ${_page + 1} of ${_slides.length}',
                        child: ExcludeSemantics(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              for (var i = 0; i < _slides.length; i++)
                                Container(
                                  width: i == _page ? spacing.lg : spacing.sm,
                                  height: spacing.sm,
                                  margin: EdgeInsets.symmetric(
                                    horizontal: spacing.xs,
                                  ),
                                  decoration: BoxDecoration(
                                    color: i == _page
                                        ? colors.primary
                                        : colors.outlineVariant,
                                    borderRadius: BorderRadius.circular(
                                      spacing.radiusSm,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: spacing.md),
                      if (viewModel.hasSaveError) ...[
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            "Couldn't save onboarding. Try again.",
                            textAlign: TextAlign.center,
                            style: context.textTheme.bodySmall?.copyWith(
                              color: colors.error,
                            ),
                          ),
                        ),
                        SizedBox(height: spacing.sm),
                      ],
                      Row(
                        children: [
                          TextButton(
                            onPressed: canComplete ? _finish : null,
                            child: const Text('Skip'),
                          ),
                          SizedBox(width: spacing.md),
                          Expanded(
                            child: FilledButton(
                              onPressed: canComplete ? onPrimaryPressed : null,
                              child: Text(
                                isLast ? 'Get Started' : 'Next',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OnboardingSlide extends StatelessWidget {
  const _OnboardingSlide({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final colors = context.colors;
    final textTheme = context.textTheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= Responsive.wideBreakpoint;
        final textAlign = wide ? TextAlign.start : TextAlign.center;
        final badge = TintedIconBadge(
          icon: icon,
          color: colors.primary,
          iconSize: spacing.xl * 2,
        );
        final copy = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: wide
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: [
            Semantics(
              header: true,
              child: Text(
                title,
                style: textTheme.headlineMedium,
                textAlign: textAlign,
              ),
            ),
            SizedBox(height: spacing.sm),
            Text(
              description,
              style: textTheme.bodyLarge?.copyWith(
                color: colors.onSurfaceVariant,
              ),
              textAlign: textAlign,
            ),
          ],
        );

        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Padding(
              padding: EdgeInsets.all(spacing.lg),
              child: Center(
                child: wide
                    ? Row(
                        children: [
                          badge,
                          SizedBox(width: spacing.xl),
                          Expanded(child: copy),
                        ],
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          badge,
                          SizedBox(height: spacing.lg),
                          copy,
                        ],
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}
