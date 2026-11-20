import 'package:flutter/material.dart';

import '../../../core/demo/demo_bar.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/heritage.dart';
import '../../../core/demo/demo_mode.dart';
import 'signup_screen.dart';
import 'login_screen.dart';
import '../../guide_partner_signup/guide_partner_signup.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  void _push(BuildContext context, Widget page) => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (context) => page),
      );

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    Widget link(String text, VoidCallback onTap, {bool strong = false}) =>
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: JsType.of(
                context,
                strong ? JsText.labelL : JsText.labelM,
                color: c.textBrand,
              ).copyWith(
                decoration: strong ? TextDecoration.underline : null,
                decorationColor: c.textBrand,
              ),
            ),
          ),
        );

    return Scaffold(
      backgroundColor: c.canvas,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight - 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Arched hero — Amman limestone (Figma A2 Welcome).
                  SizedBox(
                    height: (box.maxHeight * 0.5).clamp(240.0, 440.0),
                    child: ArchClip(
                      topRadiusFactor: 0.5,
                      borderColor: c.borderBrass,
                      child: Image.asset(
                        'assets/images/redesign/amman_limestone.jpg',
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Container(width: 24, height: 4, color: c.primary),
                      const SizedBox(width: 6),
                      Container(width: 12, height: 4, color: c.borderStrong),
                      const SizedBox(width: 6),
                      Container(width: 12, height: 4, color: c.borderStrong),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const JsLabel('Jordan, the quiet way.', role: JsText.h1),
                  const SizedBox(height: 6),
                  JsLabel(
                    'Local guides, family kitchens and places most visitors '
                    'drive past.',
                    role: JsText.bodyM,
                    color: c.textSecondary,
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () => _push(context, const SignUpScreen()),
                    child: const Text('Get started'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => _push(context, const LoginScreen()),
                    child: const Text('Log in'),
                  ),
                  const SizedBox(height: 12),
                  link(
                    'Become a guide',
                    () => _push(
                      context,
                      const GuidePartnerSignupScreen(role: SignupRole.guide),
                    ),
                  ),
                  link(
                    'Become a partner',
                    () => _push(
                      context,
                      const GuidePartnerSignupScreen(role: SignupRole.partner),
                    ),
                  ),
                  // Local demo entry - shown only in demo-enabled debug builds.
                  if (DemoMode.isEnabled)
                    link(
                      'Try demo (no account)',
                      () async {
                        final navigator = Navigator.of(context);
                        final messenger = ScaffoldMessenger.of(context);
                        final started = await startDemo(navigator);
                        if (!started) {
                          messenger.showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Demo is unavailable while signed in to a real account.',
                              ),
                            ),
                          );
                        }
                      },
                      strong: true,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
