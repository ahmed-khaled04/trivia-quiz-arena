import 'package:flutter/material.dart';

/// Raw brand colours. Only the theme files (app_theme.dart, quiz_colors.dart)
/// may use these. Widgets read colours from the theme instead.
class AppPalette {
  AppPalette._();

  // Brand
  static const primary = Color(0xFF6949FF);
  static const primaryLight = Color(0xFF876DFF);
  static const primarySoft = Color(0xFFF0EDFF);
  static const primarySoftDark = Color(0xFF2A2546);
  static const accent = Color(0xFFFF981F);

  // Status
  static const success = Color(0xFF12D18E);
  static const error = Color(0xFFF75555);
  static const warning = Color(0xFFFACC15);

  // Leaderboard medals (1st, 2nd, 3rd)
  static const gold = Color(0xFFFFC107);
  static const silver = Color(0xFFB0BEC5);
  static const bronze = Color(0xFFCD7F32);

  static const white = Color(0xFFFFFFFF);

  // Light greys (surfaces, borders, text)
  static const grey50 = Color(0xFFFAFAFA);
  static const grey100 = Color(0xFFF5F5F5);
  static const grey200 = Color(0xFFEEEEEE);
  static const grey300 = Color(0xFFE0E0E0);
  static const grey500 = Color(0xFF9E9E9E);
  static const grey700 = Color(0xFF616161);
  static const grey900 = Color(0xFF212121);

  // Dark mode surfaces
  static const dark1 = Color(0xFF181A20); // background
  static const dark2 = Color(0xFF1F222A); // cards
  static const dark3 = Color(0xFF262A35); // raised containers
  static const dark4 = Color(0xFF35383F); // borders, inputs

  /// Colourful tiles for quiz categories.
  static const categoryAccents = [
    Color(0xFF6949FF),
    Color(0xFFFF981F),
    Color(0xFF12D18E),
    Color(0xFF1A96F0),
    Color(0xFFF54336),
    Color(0xFF9C27B0),
    Color(0xFF00BCD4),
    Color(0xFFE91E63),
  ];
}
