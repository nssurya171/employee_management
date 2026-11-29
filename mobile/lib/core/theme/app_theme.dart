import 'package:flutter/material.dart';

/// Colors for highlighted employees (active AND more than 5 years of service).
/// The rule itself is decided by the backend; these are only for display.
class AppColors {
  const AppColors._();

  static const Color highlightBackground = Color(0xFFE8F5EC);
  static const Color highlightBorder = Color(0xFF2E7D32);
  static const Color highlightTag = Color(0xFF1B5E20);

  static const Color activeBadge = Color(0xFF2E7D32);
  static const Color inactiveBadge = Color(0xFF757575);
}

class AppTheme {
  const AppTheme._();

  static const _seed = Color(0xFF3557C5);

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(seedColor: _seed);
    // Take the font from the theme's typography. Sizes are set explicitly:
    // this raw text theme only gets its sizes later, when the app builds.
    final text = ThemeData(useMaterial3: true, colorScheme: scheme).textTheme;

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      // Soft grey page, white cards: gives the list some depth.
      scaffoldBackgroundColor: scheme.surfaceContainerLow,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        titleTextStyle: text.headlineSmall?.copyWith(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLowest,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide(color: scheme.outlineVariant),
        backgroundColor: scheme.surfaceContainerLowest,
        selectedColor: scheme.primaryContainer,
        showCheckmark: false,
        labelStyle: text.labelLarge?.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLowest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
      ),
    );
  }
}
