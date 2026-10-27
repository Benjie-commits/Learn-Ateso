import 'package:flutter/material.dart';

import '../../providers/appearance_provider.dart';

/// Approved Learn Ateso brand palette (product spec section 4). These are
/// literal brand colors, not a seed for Material's `ColorScheme.fromSeed` —
/// the palette is fixed by design approval, not derived.
class AppPalette {
  AppPalette._();

  static const forestGreen = Color(0xFF315C46);
  static const warmCream = Color(0xFFF6F0E4);
  static const sunshineGold = Color(0xFFE7B64A);
  static const terracotta = Color(0xFFC87552);
  static const deepCharcoal = Color(0xFF29332D);
}

class AppTheme {
  AppTheme._();

  static ThemeData light({
    AppFont font = AppFont.nunitoSans,
    AppFontScale fontScale = AppFontScale.standard,
  }) {
    final colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppPalette.forestGreen,
      onPrimary: AppPalette.warmCream,
      secondary: AppPalette.sunshineGold,
      onSecondary: AppPalette.deepCharcoal,
      tertiary: AppPalette.terracotta,
      onTertiary: AppPalette.warmCream,
      error: const Color(0xFFB3261E),
      onError: Colors.white,
      surface: AppPalette.warmCream,
      onSurface: AppPalette.deepCharcoal,
      surfaceContainerHighest: const Color(0xFFEAE2D1),
      outline: AppPalette.deepCharcoal.withValues(alpha: 0.4),
    );
    return _build(colorScheme, font, fontScale);
  }

  static ThemeData dark({
    AppFont font = AppFont.nunitoSans,
    AppFontScale fontScale = AppFontScale.standard,
  }) {
    final colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: const Color(0xFF8FBBA3),
      onPrimary: AppPalette.deepCharcoal,
      secondary: AppPalette.sunshineGold,
      onSecondary: AppPalette.deepCharcoal,
      tertiary: const Color(0xFFE39B7C),
      onTertiary: AppPalette.deepCharcoal,
      error: const Color(0xFFF2B8B5),
      onError: const Color(0xFF601410),
      surface: const Color(0xFF1E241F),
      onSurface: AppPalette.warmCream,
      surfaceContainerHighest: const Color(0xFF2B332C),
      outline: AppPalette.warmCream.withValues(alpha: 0.4),
    );
    return _build(colorScheme, font, fontScale);
  }

  static ThemeData _build(
    ColorScheme colorScheme,
    AppFont font,
    AppFontScale fontScale,
  ) {
    final baseTextTheme = ThemeData(brightness: colorScheme.brightness).textTheme;
    final scaledTextTheme = _scaleTextTheme(baseTextTheme, fontScale.multiplier);
    final textTheme = font.apply(scaledTextTheme);

    return ThemeData(
      colorScheme: colorScheme,
      useMaterial3: true,
      scaffoldBackgroundColor: colorScheme.surface,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colorScheme.surface,
        indicatorColor: colorScheme.secondary.withValues(alpha: 0.35),
      ),
      cardTheme: CardThemeData(
        color: colorScheme.brightness == Brightness.light
            ? Colors.white
            : colorScheme.surfaceContainerHighest,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
    );
  }

  static TextTheme _scaleTextTheme(TextTheme base, double multiplier) {
    if (multiplier == 1.0) return base;
    TextStyle? scale(TextStyle? style) =>
        style?.copyWith(fontSize: (style.fontSize ?? 14) * multiplier);
    return base.copyWith(
      displayLarge: scale(base.displayLarge),
      displayMedium: scale(base.displayMedium),
      displaySmall: scale(base.displaySmall),
      headlineLarge: scale(base.headlineLarge),
      headlineMedium: scale(base.headlineMedium),
      headlineSmall: scale(base.headlineSmall),
      titleLarge: scale(base.titleLarge),
      titleMedium: scale(base.titleMedium),
      titleSmall: scale(base.titleSmall),
      bodyLarge: scale(base.bodyLarge),
      bodyMedium: scale(base.bodyMedium),
      bodySmall: scale(base.bodySmall),
      labelLarge: scale(base.labelLarge),
      labelMedium: scale(base.labelMedium),
      labelSmall: scale(base.labelSmall),
    );
  }
}
