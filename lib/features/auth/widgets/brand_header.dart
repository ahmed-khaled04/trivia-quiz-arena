import 'package:flutter/material.dart';

import '../../../core/constants/app_brand.dart';
import '../../../core/theme/theme_context.dart';
import 'app_logo.dart';

/// Compact brand header (small logo and app name) shown above the auth
/// forms on phones.
class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const AppLogo(size: AppLogoSize.small),
        SizedBox(height: context.spacing.sm),
        Text(
          AppBrand.name,
          textAlign: TextAlign.center,
          style: context.textTheme.titleLarge?.copyWith(
            color: context.colors.primary,
          ),
        ),
      ],
    );
  }
}
