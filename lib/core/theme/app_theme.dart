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

/// Semantic roles Material's `ColorScheme` has no slot for. Read with
/// `Theme.of(context).extension<AppSemanticColors>()!` (or the
/// `context.semanticColors` shortcut below) instead of picking a literal
/// green/amber, so the right variant is used in each theme.
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.success,
    required this.onSuccess,
    required this.warning,
    required this.onWarning,
  });

  final Color success;
  final Color onSuccess;
  final Color warning;
  final Color onWarning;

  static const light = AppSemanticColors(
    success: AppPalette.forestGreen,
    onSuccess: AppPalette.warmCream,
    warning: Color(0xFF8A5A00),
    onWarning: Colors.white,
  );

  static const dark = AppSemanticColors(
    success: Color(0xFF8FBBA3),
    onSuccess: AppPalette.deepCharcoal,
    warning: AppPalette.sunshineGold,
    onWarning: AppPalette.deepCharcoal,
  );

  @override
  AppSemanticColors copyWith({
    Color? success,
    Color? onSuccess,
    Color? warning,
    Color? onWarning,
  }) =>
      AppSemanticColors(
        success: success ?? this.success,
        onSuccess: onSuccess ?? this.onSuccess,
        warning: warning ?? this.warning,
        onWarning: onWarning ?? this.onWarning,
      );

  @override
  AppSemanticColors lerp(ThemeExtension<AppSemanticColors>? other, double t) {
    if (other is! AppSemanticColors) return this;
    return AppSemanticColors(
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
    );
  }
}

extension AppThemeContext on BuildContext {
  AppSemanticColors get semanticColors => Theme.of(this).extension<AppSemanticColors>()!;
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
      // Brand terracotta (#C87552) with cream text is only ~3.2:1, below AA;
      // this deeper variant keeps the hue and reaches 4.5:1+.
      tertiary: const Color(0xFF9C4F2E),
      onTertiary: AppPalette.warmCream,
      error: const Color(0xFFB3261E),
      onError: Colors.white,
      surface: AppPalette.warmCream,
      onSurface: AppPalette.deepCharcoal,
      surfaceContainerLowest: Colors.white,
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
      surfaceContainerLowest: const Color(0xFF2B332C),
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

    final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
    const buttonMinSize = Size(48, 48);
    final isLight = colorScheme.brightness == Brightness.light;

    return ThemeData(
      colorScheme: colorScheme,
      useMaterial3: true,
      scaffoldBackgroundColor: colorScheme.surface,
      textTheme: textTheme,
      extensions: [isLight ? AppSemanticColors.light : AppSemanticColors.dark],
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
        color: colorScheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      // Primary actions: filled forest green. Secondary: outlined. Tertiary:
      // plain text. All share one shape and a 48dp minimum touch target.
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          shape: buttonShape,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: buttonMinSize,
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          shape: buttonShape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonMinSize,
          foregroundColor: colorScheme.primary,
          side: BorderSide(color: colorScheme.primary, width: 1.5),
          shape: buttonShape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: buttonMinSize,
          foregroundColor: colorScheme.primary,
          shape: buttonShape,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: const OutlineInputBorder(),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: colorScheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderSide: BorderSide(color: colorScheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderSide: BorderSide(color: colorScheme.error, width: 2),
        ),
      ),
      dividerTheme: DividerThemeData(color: colorScheme.outline.withValues(alpha: 0.5)),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colorScheme.primary,
        linearTrackColor: colorScheme.outline.withValues(alpha: 0.25),
        circularTrackColor: Colors.transparent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: colorScheme.onSurface,
        contentTextStyle: TextStyle(color: colorScheme.surface),
        actionTextColor: colorScheme.secondary,
        behavior: SnackBarBehavior.floating,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: colorScheme.primary,
          selectedForegroundColor: colorScheme.onPrimary,
        ),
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
