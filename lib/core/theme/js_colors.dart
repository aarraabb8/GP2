import 'package:flutter/material.dart';

/// JordanSide Redesign V1 colour tokens.
///
/// Values mirror the Figma variable collection "Color" (modes Light / Dark)
/// in the file "JordanSide – Redesign V1". Widgets read them through
/// `context.js` so every screen follows the active theme.
@immutable
class JsColors extends ThemeExtension<JsColors> {
  const JsColors({
    required this.canvas,
    required this.surface,
    required this.surfaceAlt,
    required this.ablaqLight,
    required this.ablaqDark,
    required this.oliveTint,
    required this.inverse,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.textOnBrand,
    required this.textBrand,
    required this.textAccent,
    required this.textDisabled,
    required this.primary,
    required this.primaryPressed,
    required this.accent,
    required this.border,
    required this.borderStrong,
    required this.borderBrass,
    required this.focusRing,
    required this.disabled,
    required this.success,
    required this.successBg,
    required this.warning,
    required this.warningBg,
    required this.danger,
    required this.dangerBg,
    required this.scrim,
    required this.navBg,
    required this.navFg,
    required this.navFgMuted,
  });

  final Color canvas, surface, surfaceAlt, ablaqLight, ablaqDark, oliveTint;
  final Color inverse;
  final Color textPrimary, textSecondary, textTertiary, textOnBrand;
  final Color textBrand, textAccent, textDisabled;
  final Color primary, primaryPressed, accent;
  final Color border, borderStrong, borderBrass, focusRing, disabled;
  final Color success, successBg, warning, warningBg, danger, dangerBg;
  final Color scrim, navBg, navFg, navFgMuted;

  /// Core brand palette (fixed in both modes).
  static const basalt = Color(0xFF141615);
  static const limestone = Color(0xFFF6F4EF);
  static const olive = Color(0xFF2E473B);
  static const brass = Color(0xFFC59B5F);

  /// Level medals (Gold uses [brass]). Text on them is always [basalt].
  static const bronze = Color(0xFFC98D66);
  static const silver = Color(0xFFBFC3C1);

  static const light = JsColors(
    canvas: Color(0xFFF6F4EF),
    surface: Color(0xFFFBFAF7),
    surfaceAlt: Color(0xFFECE8DF),
    ablaqLight: Color(0xFFF1EEE7),
    ablaqDark: Color(0xFF2E473B),
    oliveTint: Color(0xFFE3E9E4),
    inverse: Color(0xFF141615),
    textPrimary: Color(0xFF141615),
    textSecondary: Color(0xFF4E524F),
    textTertiary: Color(0xFF686C67),
    textOnBrand: Color(0xFFF6F4EF),
    textBrand: Color(0xFF2E473B),
    textAccent: Color(0xFF7E5F33),
    textDisabled: Color(0xFF9C9C95),
    primary: Color(0xFF2E473B),
    primaryPressed: Color(0xFF22362D),
    accent: Color(0xFFC59B5F),
    border: Color(0xFFE2DDD2),
    borderStrong: Color(0xFFCBC4B5),
    borderBrass: Color(0xFFC59B5F),
    focusRing: Color(0xFFC59B5F),
    disabled: Color(0xFFE6E3DC),
    success: Color(0xFF3F6B4C),
    successBg: Color(0xFFE2EDE4),
    warning: Color(0xFF93600F),
    warningBg: Color(0xFFF4E9D6),
    danger: Color(0xFFA3392D),
    dangerBg: Color(0xFFF5E1DD),
    scrim: Color(0xFF141615),
    navBg: Color(0xFF2E473B),
    navFg: Color(0xFFF6F4EF),
    navFgMuted: Color(0xFFC3CEC6),
  );

  static const dark = JsColors(
    canvas: Color(0xFF141615),
    surface: Color(0xFF1C1F1D),
    surfaceAlt: Color(0xFF242826),
    ablaqLight: Color(0xFF1F2321),
    ablaqDark: Color(0xFF1A2620),
    oliveTint: Color(0xFF213028),
    inverse: Color(0xFFF6F4EF),
    textPrimary: Color(0xFFF6F4EF),
    textSecondary: Color(0xFFC9C6BD),
    textTertiary: Color(0xFFA09E96),
    textOnBrand: Color(0xFF141615),
    textBrand: Color(0xFFA9C7B3),
    textAccent: Color(0xFFD8B784),
    textDisabled: Color(0xFF5E625E),
    primary: Color(0xFF9DBBA7),
    primaryPressed: Color(0xFFB8D0C0),
    accent: Color(0xFFC59B5F),
    border: Color(0xFF2E3330),
    borderStrong: Color(0xFF454B47),
    borderBrass: Color(0xFF8C7048),
    focusRing: Color(0xFFD8B784),
    disabled: Color(0xFF2A2E2B),
    success: Color(0xFF8CC09B),
    successBg: Color(0xFF1E2D23),
    warning: Color(0xFFE0B160),
    warningBg: Color(0xFF33281A),
    danger: Color(0xFFEF8E82),
    dangerBg: Color(0xFF3A1F1C),
    scrim: Color(0xFF000000),
    navBg: Color(0xFF18221D),
    navFg: Color(0xFFE9E6DE),
    navFgMuted: Color(0xFF9AA59D),
  );

  @override
  JsColors copyWith() => this;

  @override
  JsColors lerp(ThemeExtension<JsColors>? other, double t) {
    if (other is! JsColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return JsColors(
      canvas: l(canvas, other.canvas),
      surface: l(surface, other.surface),
      surfaceAlt: l(surfaceAlt, other.surfaceAlt),
      ablaqLight: l(ablaqLight, other.ablaqLight),
      ablaqDark: l(ablaqDark, other.ablaqDark),
      oliveTint: l(oliveTint, other.oliveTint),
      inverse: l(inverse, other.inverse),
      textPrimary: l(textPrimary, other.textPrimary),
      textSecondary: l(textSecondary, other.textSecondary),
      textTertiary: l(textTertiary, other.textTertiary),
      textOnBrand: l(textOnBrand, other.textOnBrand),
      textBrand: l(textBrand, other.textBrand),
      textAccent: l(textAccent, other.textAccent),
      textDisabled: l(textDisabled, other.textDisabled),
      primary: l(primary, other.primary),
      primaryPressed: l(primaryPressed, other.primaryPressed),
      accent: l(accent, other.accent),
      border: l(border, other.border),
      borderStrong: l(borderStrong, other.borderStrong),
      borderBrass: l(borderBrass, other.borderBrass),
      focusRing: l(focusRing, other.focusRing),
      disabled: l(disabled, other.disabled),
      success: l(success, other.success),
      successBg: l(successBg, other.successBg),
      warning: l(warning, other.warning),
      warningBg: l(warningBg, other.warningBg),
      danger: l(danger, other.danger),
      dangerBg: l(dangerBg, other.dangerBg),
      scrim: l(scrim, other.scrim),
      navBg: l(navBg, other.navBg),
      navFg: l(navFg, other.navFg),
      navFgMuted: l(navFgMuted, other.navFgMuted),
    );
  }
}

/// Radius scale (Figma variables › Radius).
abstract final class JsRadius {
  static const double sm = 4, md = 8, lg = 12, xl = 16, xxl = 24, pill = 999;
}

/// Spacing scale (Figma variables › Spacing, 4-pt).
abstract final class JsSpace {
  static const double xxs = 4, xs = 8, sm = 12, md = 16, lg = 20, xl = 24;
  static const double xxl = 32, xxxl = 40;
}

extension JsThemeContext on BuildContext {
  /// Colour tokens for the active theme.
  JsColors get js => Theme.of(this).extension<JsColors>() ?? JsColors.light;

  /// Whether the current layout direction is right-to-left (Arabic).
  bool get isRtl => Directionality.of(this) == TextDirection.rtl;
}
