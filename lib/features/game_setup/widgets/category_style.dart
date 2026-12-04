import 'package:flutter/material.dart';

/// Picks an icon and a short label for an Open Trivia DB category name.
abstract final class CategoryStyle {
  /// Keyword -> icon, checked in order (specific keywords first, so
  /// "Science: Computers" gets the computer, not the flask).
  static const _icons = <(String, IconData)>[
    ('general', Icons.lightbulb_rounded),
    ('computer', Icons.computer_rounded),
    ('gadget', Icons.devices_other_rounded),
    ('math', Icons.calculate_rounded),
    ('video game', Icons.sports_esports_rounded),
    ('board game', Icons.casino_rounded),
    ('film', Icons.movie_rounded),
    ('music', Icons.music_note_rounded),
    ('theatre', Icons.theater_comedy_rounded),
    ('television', Icons.tv_rounded),
    ('book', Icons.menu_book_rounded),
    ('comic', Icons.auto_stories_rounded),
    ('anime', Icons.animation_rounded),
    ('cartoon', Icons.animation_rounded),
    ('science', Icons.science_rounded),
    ('nature', Icons.eco_rounded),
    ('mythology', Icons.auto_awesome_rounded),
    ('sport', Icons.sports_soccer_rounded),
    ('geography', Icons.public_rounded),
    ('history', Icons.history_edu_rounded),
    ('politic', Icons.account_balance_rounded),
    ('art', Icons.palette_rounded),
    ('celebrit', Icons.star_rounded),
    ('animal', Icons.pets_rounded),
    ('vehicle', Icons.directions_car_rounded),
  ];

  /// Generic icon for unknown categories.
  static const fallbackIcon = Icons.quiz_rounded;

  /// Icon for "Any category".
  static const anyIcon = Icons.shuffle_rounded;

  static IconData iconFor(String name) {
    final lower = name.toLowerCase();
    for (final (keyword, icon) in _icons) {
      if (lower.contains(keyword)) return icon;
    }
    return fallbackIcon;
  }

  /// Drops API prefixes: "Entertainment: Film" -> "Film".
  static String shortName(String name) {
    final i = name.indexOf(': ');
    return i < 0 ? name : name.substring(i + 2);
  }
}
