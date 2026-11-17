import 'package:flutter/material.dart';

/// The app's single back button: a round, clearly visible control that
/// always performs real back navigation.
///
/// Uses a direction-aware icon, so it points right in Arabic (RTL) layouts.
class JsBackButton extends StatelessWidget {
  const JsBackButton({super.key, this.onDark = false, this.onPressed});

  /// Use on top of photos/dark backgrounds.
  final bool onDark;

  /// Defaults to popping the current route.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final background = onDark
        ? Colors.black.withValues(alpha: 0.38)
        : Colors.white;
    final foreground = onDark ? Colors.white : const Color(0xFF292724);

    return Semantics(
      button: true,
      label: MaterialLocalizations.of(context).backButtonTooltip,
      child: Material(
        color: background,
        shape: CircleBorder(
          side: onDark
              ? BorderSide.none
              : const BorderSide(color: Color(0xFFE7DED0)),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed ?? () => Navigator.of(context).maybePop(),
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 18,
              color: foreground,
            ),
          ),
        ),
      ),
    );
  }
}
