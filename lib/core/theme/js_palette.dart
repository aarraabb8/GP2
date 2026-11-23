import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';

import 'app_settings.dart';
import 'js_colors.dart';

/// Theme-aware colours for the screens that were built with hard-coded
/// light colours (discover, guides & providers, trips, onboarding).
///
/// Every value comes from [JsColors], so those screens follow light / dark
/// mode exactly like the newer ones that read `context.js`. New code should
/// keep using `context.js`; this exists so the older screens no longer mix a
/// light palette with dark-theme text, icons and inputs.
///
/// The values depend on [AppSettings.themeMode] and the platform brightness.
/// [JordanSideApp] rebuilds the whole tree when either changes.
abstract final class JsPalette {
  static bool get isDark => switch (AppSettings.instance.themeMode) {
        ThemeMode.dark => true,
        ThemeMode.light => false,
        ThemeMode.system => PlatformDispatcher.instance.platformBrightness == Brightness.dark,
      };

  static JsColors get _c => isDark ? JsColors.dark : JsColors.light;

  /// Page background (light: limestone).
  static Color get canvas => _c.canvas;

  /// Cards, inputs, sheets.
  static Color get surface => _c.surface;

  /// Quiet fills: chips, disabled buttons, placeholders.
  static Color get surfaceAlt => _c.surfaceAlt;

  /// Primary text and icons (light: basalt).
  static Color get text => _c.textPrimary;

  /// Secondary text.
  static Color get muted => _c.textTertiary;

  /// Brand fill: primary buttons, selected chips (light: olive).
  static Color get primary => _c.primary;

  /// Text and icons placed on [primary] or on [text]-coloured fills.
  static Color get onPrimary => _c.textOnBrand;

  /// Hairlines and card borders.
  static Color get border => _c.border;
  static Color get borderStrong => _c.borderStrong;

  /// Soft olive tint for highlighted rows.
  static Color get oliveTint => _c.oliveTint;

  /// Warm brown accent text (light: 7E5F33).
  static Color get accentText => _c.textAccent;
  static Color get success => _c.success;
  static Color get warningBg => _c.warningBg;
  static Color get disabledText => _c.textDisabled;

  static Color get danger => _c.danger;
  static Color get dangerBg => _c.dangerBg;
}
