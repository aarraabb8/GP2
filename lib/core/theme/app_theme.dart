import 'package:flutter/material.dart';

import 'js_colors.dart';
import 'js_typography.dart';

/// Light and dark [ThemeData] built from the Redesign V1 tokens.
abstract final class AppTheme {
  static ThemeData get light => _build(JsColors.light, Brightness.light);
  static ThemeData get dark => _build(JsColors.dark, Brightness.dark);

  static ThemeData _build(JsColors c, Brightness brightness) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.primary,
      onPrimary: c.textOnBrand,
      secondary: c.accent,
      onSecondary: JsColors.basalt,
      error: c.danger,
      onError: c.textOnBrand,
      surface: c.surface,
      onSurface: c.textPrimary,
      surfaceContainerHighest: c.surfaceAlt,
      outline: c.borderStrong,
      outlineVariant: c.border,
    );
    final latin = JsType.latin;
    final shape12 = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(JsRadius.lg),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: JsFonts.ui,
      scaffoldBackgroundColor: c.canvas,
      canvasColor: c.canvas,
      dividerColor: c.border,
      extensions: [c],
      textTheme: TextTheme(
        displaySmall: latin[JsText.display],
        headlineMedium: latin[JsText.h1],
        headlineSmall: latin[JsText.h2],
        titleLarge: latin[JsText.h3],
        titleMedium: latin[JsText.title],
        bodyLarge: latin[JsText.bodyL],
        bodyMedium: latin[JsText.bodyM],
        bodySmall: latin[JsText.bodyS],
        labelLarge: latin[JsText.labelL],
        labelMedium: latin[JsText.labelM],
      ).apply(bodyColor: c.textPrimary, displayColor: c.textPrimary),
      appBarTheme: AppBarTheme(
        backgroundColor: c.canvas,
        foregroundColor: c.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: latin[JsText.title]!.copyWith(color: c.textPrimary),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: c.primary,
          foregroundColor: c.textOnBrand,
          disabledBackgroundColor: c.disabled,
          disabledForegroundColor: c.textDisabled,
          minimumSize: const Size(64, 52),
          elevation: 0,
          shape: shape12,
          textStyle: latin[JsText.button],
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.primary,
          foregroundColor: c.textOnBrand,
          minimumSize: const Size(64, 52),
          shape: shape12,
          textStyle: latin[JsText.button],
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.textBrand,
          backgroundColor: c.surface,
          side: BorderSide(color: c.borderStrong),
          minimumSize: const Size(64, 52),
          shape: shape12,
          textStyle: latin[JsText.button],
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.textBrand,
          textStyle: latin[JsText.labelL],
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 16,
        ),
        hintStyle: latin[JsText.bodyL]!.copyWith(color: c.textTertiary),
        labelStyle: latin[JsText.labelM]!.copyWith(color: c.textSecondary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(JsRadius.lg),
          borderSide: BorderSide(color: c.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(JsRadius.lg),
          borderSide: BorderSide(color: c.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(JsRadius.lg),
          borderSide: BorderSide(color: c.focusRing, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(JsRadius.lg),
          borderSide: BorderSide(color: c.danger),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.surface,
        selectedColor: c.primary,
        side: BorderSide(color: c.border),
        // Selected chips sit on the brand fill, so their label switches to
        // the on-brand colour (FilterChip used to show dark-on-dark).
        labelStyle: latin[JsText.labelM]!.copyWith(
          color: WidgetStateColor.resolveWith(
            (states) => states.contains(WidgetState.selected) ? c.textOnBrand : c.textPrimary,
          ),
        ),
        checkmarkColor: c.textOnBrand,
        secondaryLabelStyle:
            latin[JsText.labelM]!.copyWith(color: c.textOnBrand),
        shape: const StadiumBorder(),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.inverse,
        contentTextStyle:
            latin[JsText.bodyM]!.copyWith(color: c.canvas),
        actionTextColor: c.accent,
        behavior: SnackBarBehavior.floating,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(JsRadius.xl),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: c.primary),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.textOnBrand : c.surface,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.primary : c.borderStrong,
        ),
      ),
    );
  }
}
