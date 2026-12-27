import 'dart:async';
import '../../../core/widgets/js_components.dart';

import 'package:flutter/material.dart';
import '../../../core/brand/js_logo.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/heritage.dart';
import '../../../core/demo/demo_mode.dart';
import '../../../core/demo/demo_role_screen.dart';
import 'auth_gate.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.nextScreenBuilder});

  /// Builds the screen shown after the splash delay. Defaults to [AuthGate];
  /// tests override it so they don't need a live Supabase connection.
  final WidgetBuilder? nextScreenBuilder;

  /// How long the splash stays on screen before moving on.
  /// Logo intro (1.0 s) plus a short hold, so the app is usable quickly.
  static const Duration displayDuration = Duration(milliseconds: 1600);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // A cancellable Timer (not Future.delayed) so leaving the splash early
    // doesn't fire a navigation on a disposed screen.
    _timer = Timer(SplashScreen.displayDuration, _openAuthGate);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _openAuthGate() {
    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: widget.nextScreenBuilder ?? (context) =>
            // The demo app has no server, so it has no sign-in either.
            kDemoOnlyBuild ? const DemoRoleScreen(resume: true) : const AuthGate(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Brand moment: basalt in both themes (Figma A1 Splash).
    const ivory = JsColors.limestone;
    return Scaffold(
      backgroundColor: JsColors.basalt,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -0.2),
                radius: 0.9,
                colors: [Color(0x8C2E473B), Color(0x00141615)],
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: const Alignment(0, -0.25),
              // Smaller on a phone held sideways.
              child: FittedBox(fit: BoxFit.scaleDown, child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  height: 300,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      MashrabiyaStar(size: 300, color: JsColors.brass, opacity: 0.12),
                      // Brand intro from the Figma storyboard (Brand 2.0 §5).
                      JsAnimatedLogo(size: 132, colorway: JsLogoColorway.dark),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'اكتشف · خطّط · عِش',
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.center,
                  style: JsType.arabic[JsText.h3]!
                      .copyWith(color: ivory.withValues(alpha: 0.78)),
                ),
                const SizedBox(height: 10),
                Text(
                  context.tr('DISCOVER · PLAN · EXPERIENCE', 'اكتشف · خطّط · عِش التجربة'),
                  textAlign: TextAlign.center,
                  style: JsType.latin[JsText.caps]!
                      .copyWith(color: JsColors.brass),
                ),
              ],
            )),
            ),
          ),
        ],
      ),
    );
  }
}
