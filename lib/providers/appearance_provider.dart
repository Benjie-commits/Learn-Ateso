import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The 4 font choices required by spec section 14: a default plus 3
/// alternatives. All are Google Fonts with full basic-Latin coverage, which
/// is what Ateso spellings in `seed_data.dart` use (plain Latin letters, no
/// unusual diacritics observed on inspection) — verify this visually
/// on-device before treating it as settled for a future script change.
enum AppFont {
  nunitoSans('Nunito Sans', 'The default — warm and rounded.'),
  inter('Inter', 'Clean and highly legible at small sizes.'),
  lexend('Lexend', 'Designed to improve reading proficiency.'),
  atkinsonHyperlegible('Atkinson Hyperlegible', 'Designed for low-vision readability.');

  const AppFont(this.label, this.description);

  final String label;
  final String description;

  TextTheme apply(TextTheme base) {
    switch (this) {
      case AppFont.nunitoSans:
        return GoogleFonts.nunitoSansTextTheme(base);
      case AppFont.inter:
        return GoogleFonts.interTextTheme(base);
      case AppFont.lexend:
        return GoogleFonts.lexendTextTheme(base);
      case AppFont.atkinsonHyperlegible:
        return GoogleFonts.atkinsonHyperlegibleTextTheme(base);
    }
  }
}

enum AppFontScale {
  small('Small', 0.9),
  standard('Standard', 1.0),
  large('Large', 1.15),
  extraLarge('Extra large', 1.3);

  const AppFontScale(this.label, this.multiplier);

  final String label;
  final double multiplier;
}

/// Learner-controlled appearance preferences (spec section 14): theme mode,
/// font choice, and font scale. Persisted per-device via shared_preferences,
/// same storage mechanism already used for downloads
/// (`data/local/local_download_repository.dart`) — deliberately not synced
/// to Firestore, since there's no requirement yet that appearance follow a
/// learner across devices.
class AppearanceProvider extends ChangeNotifier {
  static const _themeModeKey = 'appearance_theme_mode';
  static const _fontKey = 'appearance_font';
  static const _fontScaleKey = 'appearance_font_scale';

  ThemeMode _themeMode = ThemeMode.system;
  AppFont _font = AppFont.nunitoSans;
  AppFontScale _fontScale = AppFontScale.standard;
  bool _loaded = false;

  ThemeMode get themeMode => _themeMode;
  AppFont get font => _font;
  AppFontScale get fontScale => _fontScale;
  bool get isLoaded => _loaded;

  AppearanceProvider() {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final storedMode = prefs.getString(_themeModeKey);
    if (storedMode != null) {
      _themeMode = ThemeMode.values.firstWhere(
        (m) => m.name == storedMode,
        orElse: () => ThemeMode.system,
      );
    }
    final storedFont = prefs.getString(_fontKey);
    if (storedFont != null) {
      _font = AppFont.values.firstWhere(
        (f) => f.name == storedFont,
        orElse: () => AppFont.nunitoSans,
      );
    }
    final storedScale = prefs.getString(_fontScaleKey);
    if (storedScale != null) {
      _fontScale = AppFontScale.values.firstWhere(
        (s) => s.name == storedScale,
        orElse: () => AppFontScale.standard,
      );
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeModeKey, mode.name);
  }

  Future<void> setFont(AppFont font) async {
    _font = font;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_fontKey, font.name);
  }

  Future<void> setFontScale(AppFontScale scale) async {
    _fontScale = scale;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_fontScaleKey, scale.name);
  }
}
