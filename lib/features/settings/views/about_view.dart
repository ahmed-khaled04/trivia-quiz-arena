import 'package:flutter/material.dart';

import '../../../core/constants/app_brand.dart';
import '../../../core/theme/theme_context.dart';
import '../../../core/utils/responsive.dart';
import '../../auth/widgets/app_logo.dart';

class AboutView extends StatefulWidget {
  const AboutView({super.key});

  @override
  State<AboutView> createState() => _AboutViewState();
}

class _AboutViewState extends State<AboutView> {
  static const _team = [
    '@ahmed-khaled04',
    'Saifeldin tamer Mohamed Elsayes',
    'Yousef Sameh',
  ];
  static final _versionPattern = RegExp(
    r"""^version:[ \t]*['"]?([0-9][\w.+-]*)""",
    multiLine: true,
  );

  late final Future<String?> _version = DefaultAssetBundle.of(context)
      .loadString('pubspec.yaml')
      .then((pubspec) => _versionPattern.firstMatch(pubspec)?.group(1));

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final colors = context.colors;
    final textTheme = context.textTheme;
    final detailStyle = textTheme.bodyMedium?.copyWith(
      color: colors.onSurfaceVariant,
    );
    final sourceStyle = textTheme.bodyMedium?.copyWith(color: colors.primary);

    Widget section(String title, List<Widget> children) => Card(
      child: Padding(
        padding: EdgeInsets.all(spacing.mdLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(title, style: textTheme.titleLarge),
            ),
            SizedBox(height: spacing.smMd),
            ...children,
          ],
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: Responsive.wideBreakpoint,
            ),
            child: ListView(
              padding: EdgeInsets.all(spacing.lg),
              children: [
                const Center(child: ExcludeSemantics(child: AppLogo())),
                SizedBox(height: spacing.lg),
                Semantics(
                  header: true,
                  child: Text(
                    AppBrand.name,
                    style: textTheme.headlineMedium,
                    textAlign: TextAlign.center,
                  ),
                ),
                SizedBox(height: spacing.xs),
                Text(
                  AppBrand.tagline,
                  style: detailStyle,
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: spacing.sm),
                FutureBuilder<String?>(
                  future: _version,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const SizedBox.shrink();
                    }
                    final version = snapshot.data;
                    return Text(
                      version == null
                          ? 'Version unavailable'
                          : 'Version $version',
                      style: textTheme.labelLarge,
                      textAlign: TextAlign.center,
                    );
                  },
                ),
                SizedBox(height: spacing.lg),
                Text(
                  'Quiz Arena is a timed trivia game. Play solo, take turns with friends on one device, or create and play question packs.',
                  style: textTheme.bodyLarge,
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: spacing.xl),
                section('Development team', [
                  for (final name in _team)
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: spacing.xs),
                      child: Text(name, style: textTheme.bodyLarge),
                    ),
                ]),
                SizedBox(height: spacing.md),
                section('Open Trivia Database', [
                  Text(
                    'Quiz Arena uses category identifiers from Open Trivia Database. Its API data is licensed under Creative Commons Attribution-ShareAlike 4.0 International (CC BY-SA 4.0).',
                    style: detailStyle,
                  ),
                  SizedBox(height: spacing.md),
                  Text('Official source', style: textTheme.labelLarge),
                  SelectableText(
                    'https://opentdb.com/api_config.php',
                    style: sourceStyle,
                  ),
                  SizedBox(height: spacing.sm),
                  Text('License', style: textTheme.labelLarge),
                  SelectableText(
                    'https://creativecommons.org/licenses/by-sa/4.0/',
                    style: sourceStyle,
                  ),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
