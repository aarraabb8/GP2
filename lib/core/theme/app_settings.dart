import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Interface languages with an approved design in Figma.
enum AppLanguage { english, arabic }

/// Appearance and language chosen by the user, stored on this device.
class AppSettings extends ChangeNotifier {
  AppSettings._();

  static final AppSettings instance = AppSettings._();

  static const _themeKey = 'jordanside_theme_mode';
  static const _languageKey = 'jordanside_language';

  ThemeMode _themeMode = ThemeMode.system;
  AppLanguage _language = AppLanguage.english;

  ThemeMode get themeMode => _themeMode;
  AppLanguage get language => _language;
  bool get isArabic => _language == AppLanguage.arabic;
  TextDirection get direction =>
      isArabic ? TextDirection.rtl : TextDirection.ltr;

  /// Restores saved choices. Safe to call before runApp.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final theme = prefs.getString(_themeKey);
    final lang = prefs.getString(_languageKey);
    _themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == theme,
      orElse: () => ThemeMode.system,
    );
    _language = AppLanguage.values.firstWhere(
      (l) => l.name == lang,
      orElse: () => AppLanguage.english,
    );
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, mode.name);
  }

  Future<void> setLanguage(AppLanguage language) async {
    if (language == _language) return;
    _language = language;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_languageKey, language.name);
  }

  /// Resets to defaults (tests).
  @visibleForTesting
  void debugReset() {
    _themeMode = ThemeMode.system;
    _language = AppLanguage.english;
  }
}
