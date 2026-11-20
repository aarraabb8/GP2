import 'package:flutter/material.dart';

import 'js_colors.dart';

/// Font families bundled in assets/fonts (SIL Open Font Licence).
abstract final class JsFonts {
  static const ui = 'ReadexPro';
  static const displayLatin = 'CormorantGaramond';
  static const displayArabic = 'ReemKufi';
}

/// Text roles from the Figma text styles (Display/XL … Numeric/L and the
/// AR/* set). [JsType.of] returns the Arabic style automatically when the
/// surrounding [Directionality] is RTL, so screens use one role name for
/// both languages.
enum JsText {
  display,
  h1,
  h2,
  h3,
  title,
  bodyL,
  bodyM,
  bodyS,
  labelL,
  labelM,
  caps,
  button,
  numeric,
}

abstract final class JsType {
  static TextStyle _s(
    String family,
    double size,
    FontWeight weight,
    double height, [
    double letter = 0,
  ]) =>
      TextStyle(
        fontFamily: family,
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: letter,
      );

  static const _w4 = FontWeight.w400;
  static const _w5 = FontWeight.w500;
  static const _w6 = FontWeight.w600;

  /// Latin / English styles.
  static final Map<JsText, TextStyle> latin = {
    JsText.display: _s(JsFonts.displayLatin, 42, _w6, 1.10, -1),
    JsText.h1: _s(JsFonts.displayLatin, 32, _w6, 1.15, -0.5),
    JsText.h2: _s(JsFonts.displayLatin, 26, _w6, 1.20, -0.25),
    JsText.h3: _s(JsFonts.ui, 18, _w6, 1.35),
    JsText.title: _s(JsFonts.ui, 16, _w5, 1.40),
    JsText.bodyL: _s(JsFonts.ui, 16, _w4, 1.55),
    JsText.bodyM: _s(JsFonts.ui, 14, _w4, 1.50),
    JsText.bodyS: _s(JsFonts.ui, 12, _w4, 1.45, 0.1),
    JsText.labelL: _s(JsFonts.ui, 14, _w5, 1.30),
    JsText.labelM: _s(JsFonts.ui, 12, _w5, 1.30, 0.1),
    JsText.caps: _s(JsFonts.ui, 11, _w6, 1.30, 1.2),
    JsText.button: _s(JsFonts.ui, 16, _w6, 1.20),
    JsText.numeric: _s(JsFonts.ui, 20, _w6, 1.20),
  };

  /// Arabic styles (Figma AR/*): taller line heights, no letter spacing.
  static final Map<JsText, TextStyle> arabic = {
    JsText.display: _s(JsFonts.displayArabic, 34, _w6, 1.50),
    JsText.h1: _s(JsFonts.displayArabic, 26, _w6, 1.55),
    JsText.h2: _s(JsFonts.displayArabic, 26, _w6, 1.55),
    JsText.h3: _s(JsFonts.displayArabic, 21, _w5, 1.60),
    JsText.title: _s(JsFonts.ui, 16, _w5, 1.65),
    JsText.bodyL: _s(JsFonts.ui, 16, _w4, 1.75),
    JsText.bodyM: _s(JsFonts.ui, 14, _w4, 1.70),
    JsText.bodyS: _s(JsFonts.ui, 13, _w4, 1.70),
    JsText.labelL: _s(JsFonts.ui, 13, _w5, 1.50),
    JsText.labelM: _s(JsFonts.ui, 13, _w5, 1.50),
    JsText.caps: _s(JsFonts.ui, 13, _w5, 1.50),
    JsText.button: _s(JsFonts.ui, 16, _w6, 1.40),
    JsText.numeric: _s(JsFonts.ui, 20, _w6, 1.40),
  };

  /// Style for [role] in the current direction, coloured [color] (defaults
  /// to the primary text token).
  static TextStyle of(BuildContext context, JsText role, {Color? color}) {
    final base = context.isRtl ? arabic[role]! : latin[role]!;
    return base.copyWith(color: color ?? context.js.textPrimary);
  }
}

/// Text that picks its Figma style from [role].
class JsLabel extends StatelessWidget {
  const JsLabel(
    this.text, {
    super.key,
    this.role = JsText.bodyM,
    this.color,
    this.align,
    this.maxLines,
  });

  final String text;
  final JsText role;
  final Color? color;
  final TextAlign? align;
  final int? maxLines;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: JsType.of(context, role, color: color),
        textAlign: align,
        maxLines: maxLines,
        overflow: maxLines == null ? null : TextOverflow.ellipsis,
      );
}
