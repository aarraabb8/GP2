import 'package:flutter/material.dart';

import '../../features/authentication/screens/interests_screen.dart';
import '../../features/authentication/screens/onboarding_storage.dart';
import '../../features/authentication/screens/welcome_screen.dart';
import 'demo_mode.dart';
import '../widgets/js_components.dart';
import '../navigation/root_shell.dart';

/// Starts a local demo session and opens onboarding, or Home if the demo user
/// already finished onboarding on this device.
///
/// Returns false (and navigates nowhere) when demo mode is disabled or a real
/// Supabase user is signed in.
Future<bool> startDemo(NavigatorState navigator) async {
  if (!DemoMode.start()) return false;

  var onboardingDone = false;
  try {
    onboardingDone = await OnboardingStorage.isCompleted(DemoMode.demoUserId);
  } on Exception {
    // Unreadable local data: start onboarding from the beginning instead.
    onboardingDone = false;
  }

  if (!navigator.mounted) return true;

  // Replaces the whole stack, so AuthGate cannot send the demo user back to
  // Welcome.
  navigator.pushAndRemoveUntil(
    MaterialPageRoute<void>(
      builder: (_) =>
          onboardingDone ? const RootShell() : const InterestsScreen(),
    ),
    (_) => false,
  );
  return true;
}

/// Ends the demo session and returns to Welcome. Never signs out of, or
/// changes, a real Supabase account.
void exitDemo(NavigatorState navigator) {
  DemoMode.end();
  navigator.pushAndRemoveUntil(
    MaterialPageRoute<void>(builder: (_) => const WelcomeScreen()),
    (_) => false,
  );
}

/// Thin labelled strip shown above every screen in demo-enabled builds only.
///
/// In normal builds it returns [child] unchanged.
class DemoBar extends StatefulWidget {
  const DemoBar({super.key, required this.navigatorKey, required this.child});

  /// The app's navigator, used by the Start / Exit buttons.
  final GlobalKey<NavigatorState> navigatorKey;

  /// The app content below the bar.
  final Widget child;

  @override
  State<DemoBar> createState() => _DemoBarState();
}

class _DemoBarState extends State<DemoBar> {
  static const _ink = Color(0xFF141615);
  static const _clay = Color(0xFF2E473B);

  String? _notice;

  Future<void> _start() async {
    final navigator = widget.navigatorKey.currentState;
    if (navigator == null) return;
    final started = await startDemo(navigator);
    if (!started && mounted) {
      setState(
        () => _notice = context.tr('Signed in with a real account — demo unavailable',
            'أنت مسجّل بحساب حقيقي — الوضع التجريبي غير متاح'),
      );
    }
  }

  void _exit() {
    final navigator = widget.navigatorKey.currentState;
    if (navigator == null) return;
    exitDemo(navigator);
  }

  @override
  Widget build(BuildContext context) {
    if (!DemoMode.isEnabled) return widget.child;

    return ValueListenableBuilder<bool>(
      valueListenable: DemoMode.session,
      builder: (context, active, _) {
        final label = active
            ? context.tr('DEMO — local only, not signed in to Supabase', 'تجريبي — على هذا الجهاز فقط، دون تسجيل دخول إلى Supabase')
            : (_notice ?? context.tr('Demo build — explore without an account', 'نسخة تجريبية — استكشف دون حساب'));

        return Column(
          children: [
            Material(
              color: active ? _clay : _ink,
              child: SafeArea(
                bottom: false,
                child: SizedBox(
                  height: 40,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.science_outlined,
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: active ? _exit : _start,
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white,
                          ),
                          child: Text(active ? context.tr('Exit demo', 'إنهاء التجربة') : context.tr('Start demo', 'ابدأ التجربة')),
                        ),
                      ],
                    ),
                  ),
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
