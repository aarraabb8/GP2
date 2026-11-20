import 'package:flutter/material.dart';

import '../theme/js_colors.dart';

/// Back chevron that always points toward the previous screen in the
/// current reading direction: left in English, right in Arabic.
///
/// The glyph is chosen explicitly and drawn with [TextDirection.ltr], so it
/// is never mirrored twice, whatever the icon font does in RTL.
class JsBackIcon extends StatelessWidget {
  const JsBackIcon({super.key, this.size = 22, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Icon(
      rtl ? Icons.chevron_right : Icons.chevron_left,
      size: size,
      color: color,
      textDirection: TextDirection.ltr,
    );
  }
}

/// Forward chevron for list rows ("open"): right in English, left in Arabic.
class JsForwardIcon extends StatelessWidget {
  const JsForwardIcon({super.key, this.size = 20, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Icon(
      rtl ? Icons.chevron_left : Icons.chevron_right,
      size: size,
      color: color,
      textDirection: TextDirection.ltr,
    );
  }
}

/// The app's single back button (Figma "Nav/Back Button").
///
/// 44×44, leading edge of the top bar, labelled "Back"/"رجوع" for screen
/// readers. It calls [Navigator.maybePop], so it behaves exactly like
/// Android system Back and the iOS edge swipe: an open sheet or dialog
/// closes first, and a [PopScope] guarding unsaved changes gets to ask.
class JsBackButton extends StatelessWidget {
  const JsBackButton({
    super.key,
    this.onDark = false,
    this.onPressed,
    this.enabled = true,
  });

  /// Use on top of photos/dark backgrounds.
  final bool onDark;

  /// Defaults to [Navigator.maybePop].
  final VoidCallback? onPressed;

  /// Disable while a request is running (e.g. signing in).
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final background = onDark ? Colors.black.withValues(alpha: 0.38) : c.surface;
    final foreground = onDark ? Colors.white : c.textPrimary;

    return Semantics(
      button: true,
      enabled: enabled,
      label: rtl ? 'رجوع' : 'Back',
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(JsRadius.lg),
          side: onDark ? BorderSide.none : BorderSide(color: c.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(JsRadius.lg),
          onTap: enabled
              ? (onPressed ?? () => Navigator.of(context).maybePop())
              : null,
          child: SizedBox.square(
            dimension: 44,
            child: ExcludeSemantics(
              child: JsBackIcon(
                size: 22,
                color: enabled ? foreground : foreground.withValues(alpha: 0.4),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
