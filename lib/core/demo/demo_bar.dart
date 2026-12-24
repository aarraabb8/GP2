import 'package:flutter/material.dart';

import '../theme/js_colors.dart';
import '../theme/js_typography.dart';
import '../widgets/js_components.dart';
import '../widgets/v5_kit.dart';
import 'demo_controls.dart';
import 'demo_mode.dart';
import 'demo_role_screen.dart';

/// Opens the role choice of the demo.
///
/// Returns false (and navigates nowhere) when demo mode is disabled or a real
/// Supabase user is signed in.
Future<bool> startDemo(NavigatorState navigator) async {
  if (!DemoMode.isEnabled || DemoMode.hasRealUser) return false;
  // Replaces the whole stack, so AuthGate cannot send the visitor back to
  // Welcome.
  navigator.pushAndRemoveUntil(
    MaterialPageRoute<void>(builder: (_) => const DemoRoleScreen()),
    (_) => false,
  );
  return true;
}

/// Ends the demo session and returns to the role choice. Never signs out of,
/// or changes, a real Supabase account.
void exitDemo(NavigatorState navigator) => leaveToRoleChoice(navigator);

/// Thin labelled strip shown above every screen in demo-enabled builds only
/// (Figma V2 · page 50, D2).
///
/// In normal builds it returns [child] unchanged.
class DemoBar extends StatefulWidget {
  const DemoBar({super.key, required this.navigatorKey, required this.child});

  /// The app's navigator, used by the Start and Controls buttons.
  final GlobalKey<NavigatorState> navigatorKey;

  /// The app content below the bar.
  final Widget child;

  @override
  State<DemoBar> createState() => _DemoBarState();
}

class _DemoBarState extends State<DemoBar> {
  String? _notice;

  Future<void> _start() async {
    final navigator = widget.navigatorKey.currentState;
    if (navigator == null) return;
    final started = await startDemo(navigator);
    if (!started && mounted) {
      setState(
        () => _notice = context.tr('Signed in with a real account, demo unavailable', 'أنت مسجّل بحساب حقيقي، والتجربة غير متاحة'),
      );
    }
  }

  void _controls() {
    final navigator = widget.navigatorKey.currentState;
    if (navigator != null) showDemoControls(navigator);
  }

  @override
  Widget build(BuildContext context) {
    if (!DemoMode.isEnabled) return widget.child;

    return ListenableBuilder(
      listenable: Listenable.merge([DemoMode.session, DemoMode.role]),
      builder: (context, _) {
        final active = DemoMode.session.value;
        // The demo app opens on the role choice, which says all of this.
        if (!active && kDemoOnlyBuild) return widget.child;
        final tone = jsToneColors(context, JsTone.info);
        final label = active
            ? context.tr('Demo · ${demoRoleName(context, DemoMode.role.value)}', 'تجربة · ${demoRoleName(context, DemoMode.role.value)}')
            : (_notice ?? context.tr('Demo build, explore without an account', 'نسخة تجريبية، استكشف دون حساب'));

        return Column(
          children: [
            Material(
              color: tone.bg,
              child: SafeArea(
                bottom: false,
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(border: Border(bottom: BorderSide(color: context.js.border))),
                  child: Row(children: [
                    Icon(Icons.science_outlined, color: tone.fg, size: 16),
                    const SizedBox(width: 8),
                    Expanded(child: JsLabel(label, role: JsText.labelM, color: tone.fg, maxLines: 1)),
                    TextButton.icon(
                      onPressed: active ? _controls : _start,
                      style: TextButton.styleFrom(foregroundColor: tone.fg, visualDensity: VisualDensity.compact),
                      icon: Icon(active ? Icons.tune : Icons.play_arrow_outlined, size: 16),
                      label: Text(
                        active ? context.tr('Controls', 'التحكم') : context.tr('Start demo', 'ابدأ التجربة'),
                        style: JsType.of(context, JsText.labelM, color: tone.fg),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
            Expanded(
              // The bar already covers the status-bar inset.
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: widget.child,
              ),
            ),
          ],
        );
      },
    );
  }
}
