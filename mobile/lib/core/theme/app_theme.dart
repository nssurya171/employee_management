import 'package:flutter/material.dart';

/// Colors for highlighted employees (active AND more than 5 years of service).
/// The rule itself is decided by the backend; these are only for display.
class AppColors {
  const AppColors._();

  static const Color highlightBackground = Color(0xFFE6F4EA);
  static const Color highlightBorder = Color(0xFF2E7D32);
  static const Color highlightTag = Color(0xFF1B5E20);

  static const Color activeBadge = Color(0xFF2E7D32);
  static const Color inactiveBadge = Color(0xFF757575);
}

class AppTheme {
  const AppTheme._();

  static ThemeData get light => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1565C0)),
    cardTheme: const CardThemeData(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    ),
  );
}
