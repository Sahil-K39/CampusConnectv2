import 'package:flutter/material.dart';

import 'brand_tokens.dart';

class AppTheme {
  static ThemeData dark() {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: BrandTokens.primary,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFF22183F),
      onPrimaryContainer: Color(0xFFE9D5FF),
      secondary: BrandTokens.secondary,
      onSecondary: Colors.white,
      secondaryContainer: Color(0xFF172554),
      onSecondaryContainer: Color(0xFFDBEAFE),
      error: BrandTokens.destructive,
      onError: Colors.white,
      errorContainer: Color(0xFF3F1518),
      onErrorContainer: Color(0xFFFECACA),
      surface: BrandTokens.surface,
      onSurface: BrandTokens.foreground,
      surfaceContainerHighest: BrandTokens.surfaceHighest,
      onSurfaceVariant: BrandTokens.mutedForeground,
      outline: BrandTokens.border,
      outlineVariant: Color(0xFF313145),
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: Colors.white,
      onInverseSurface: BrandTokens.background,
      inversePrimary: BrandTokens.primaryStrong,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: BrandTokens.background,
      canvasColor: BrandTokens.background,
      dividerColor: BrandTokens.border,
      splashColor: BrandTokens.primary.withValues(alpha: 0.10),
      highlightColor: Colors.transparent,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: Colors.transparent,
        foregroundColor: BrandTokens.foreground,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: const TextStyle(
          color: BrandTokens.foreground,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),
      cardTheme: CardThemeData(
        color: BrandTokens.surface.withValues(alpha: 0.92),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        margin: EdgeInsets.zero,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: BrandTokens.surfaceHighest,
        contentTextStyle: const TextStyle(color: BrandTokens.foreground),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        behavior: SnackBarBehavior.floating,
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        backgroundColor: BrandTokens.surface,
        indicatorColor: BrandTokens.primary.withValues(alpha: 0.18),
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: BrandTokens.primary,
          foregroundColor: Colors.white,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: BrandTokens.foreground,
          side: const BorderSide(color: BrandTokens.border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: BrandTokens.surfaceHigh,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: BrandTokens.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: BrandTokens.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: BrandTokens.primary, width: 1.4),
        ),
        hintStyle: const TextStyle(color: BrandTokens.mutedForeground),
        labelStyle: const TextStyle(color: BrandTokens.mutedForeground),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: BrandTokens.surfaceHighest,
        selectedColor: BrandTokens.primary.withValues(alpha: 0.20),
        secondarySelectedColor: BrandTokens.primary.withValues(alpha: 0.20),
        labelStyle: const TextStyle(color: BrandTokens.foreground),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      tabBarTheme: TabBarThemeData(
        dividerColor: Colors.transparent,
        labelColor: BrandTokens.foreground,
        unselectedLabelColor: BrandTokens.mutedForeground,
        indicator: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: BrandTokens.heroGradient,
        ),
      ),
    );
  }
}
