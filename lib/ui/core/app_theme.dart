import 'package:flutter/material.dart';

class AppConstants {
  const AppConstants._();

  static const String appName = 'PDF Studio';
  static const String playStoreUrl =
      'https://play.google.com/store/apps/details?id=com.sptpra.pdf_creator';
  static const String feedbackMailUrl =
      'mailto:sivaprasadnk123@gmail.com?subject=PDF%20Studio%20Feedback';

  static const List<int> pdfAccentSwatches = [
    0xFF4F46E5, // Indigo
    0xFF0284C7, // Ocean Cyan
    0xFF059669, // Emerald
    0xFFDC2626, // Crimson PDF Red
    0xFF7C3AED, // Royal Violet
    0xFFD97706, // Warm Amber
    0xFF1E293B, // Executive Slate
  ];
}

class AppTheme {
  const AppTheme._();

  static const Color seedColor = Color(0xFF4F46E5);

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: Brightness.light,
      surface: const Color(0xFFF8FAFC),
    );
    return _buildTheme(scheme);
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: Brightness.dark,
      surface: const Color(0xFF0F172A),
    );
    return _buildTheme(scheme);
  }

  static ThemeData xmas(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: isDark ? const Color(0xFFE53935) : const Color(0xFFC62828),
      secondary: isDark ? const Color(0xFF4ADE80) : const Color(0xFF1B5E20),
      tertiary: isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706),
      brightness: brightness,
      surface: isDark ? const Color(0xFF0B192C) : const Color(0xFFF3F8FC),
    );
    return _buildTheme(
      scheme,
      cardColorOverride: isDark ? const Color(0xFF13263E) : Colors.white,
    );
  }

  static ThemeData _buildTheme(
    ColorScheme scheme, {
    Color? cardColorOverride,
  }) {
    final isDark = scheme.brightness == Brightness.dark;
    final cardColor =
        cardColorOverride ?? (isDark ? const Color(0xFF1E293B) : Colors.white);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      fontFamily: 'OpenSans',
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 1,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        titleTextStyle: TextStyle(
          fontFamily: 'Arvo',
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: isDark ? 0.45 : 0.7),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor:
            isDark
                ? scheme.surfaceContainerHighest.withValues(alpha: 0.45)
                : scheme.surfaceContainerLowest,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.8),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        elevation: 2,
        height: 68,
        backgroundColor: cardColor,
        indicatorColor: scheme.primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14.5,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
