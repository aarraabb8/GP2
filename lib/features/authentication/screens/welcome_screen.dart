import 'package:flutter/material.dart';

import '../../../core/brand/js_logo.dart';
import '../../../core/demo/demo_bar.dart';
import '../../../core/demo/demo_mode.dart';
import '../../../core/navigation/root_shell.dart';
import '../../../core/theme/app_settings.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../guide_partner_signup/guide_partner_signup.dart';
import 'login_screen.dart';

/// Figma V5 · S1 Welcome — language choice and guest entry.
///
/// Full-bleed Amman photo, the JordanSide lockup, a language switch that
/// changes the whole app immediately, "Start exploring" (guest browsing,
/// no account needed), and sign-in. Providers have their own entry.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  void _push(BuildContext context, Widget page) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final settings = AppSettings.instance;
    return Scaffold(
      backgroundColor: JsColors.basalt,
      body: Stack(fit: StackFit.expand, children: [
        Image.asset(JsImages.amman, fit: BoxFit.cover, excludeFromSemantics: true),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x59141615), Color(0x99141615), Color(0xF2141615)],
              stops: [0.0, 0.4, 0.85],
            ),
          ),
        ),
        SafeArea(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight - 36),
                child: IntrinsicHeight(
                  child: Align(
                  alignment: Alignment.bottomCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: JsLogo(height: 36, colorway: JsLogoColorway.dark),
                        ),
                        const SizedBox(height: 18),
                        JsLabel(
                          context.tr('Experience Jordan with the people who live here', 'عِش الأردن مع أهله'),
                          role: JsText.display,
                          color: jsOnImage,
                        ),
                        const SizedBox(height: 10),
                        JsLabel(
                          context.tr(
                            'Local guides and hosts, places worth the trip, and a passport of everywhere you’ve been — for visitors and for Jordanians.',
                            'مرشدون ومضيفون محليون، أماكن تستحق الزيارة، وجواز لكل مكان زرته — للزوار وللأردنيين.',
                          ),
                          role: JsText.bodyL,
                          color: jsOnImage,
                        ),
                        const SizedBox(height: 20),
                        ListenableBuilder(
                          listenable: settings,
                          builder: (context, _) => _LanguageSwitch(
                            arabic: settings.isArabic,
                            onChanged: (ar) => settings.setLanguage(ar ? AppLanguage.arabic : AppLanguage.english),
                          ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: () => Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute<void>(builder: (_) => const RootShell()),
                            (_) => false,
                          ),
                          child: Text(context.tr('Start exploring', 'ابدأ الاستكشاف')),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: JsColors.limestone,
                            foregroundColor: JsColors.basalt,
                            side: BorderSide.none,
                          ),
                          onPressed: () => _push(context, const LoginScreen()),
                          child: Text(context.tr('Sign in or create account', 'سجّل الدخول أو أنشئ حسابًا')),
                        ),
                        const SizedBox(height: 10),
                        Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
                          JsLabel(context.tr('Guide, host or operator?', 'مرشد أو مضيف أو مشغّل؟'), role: JsText.bodyM, color: jsOnImage),
                          TextButton(
                            onPressed: () => openProviderSignup(context),
                            child: Text(context.tr('Join as a provider', 'انضم كمزوّد'), style: const TextStyle(color: JsColors.brass)),
                          ),
                        ]),
                        if (DemoMode.isEnabled)
                          TextButton(
                            onPressed: () async {
                              final navigator = Navigator.of(context);
                              final messenger = ScaffoldMessenger.of(context);
                              final msg = context.tr('Demo is unavailable while signed in to a real account.', 'العرض التجريبي غير متاح أثناء تسجيل الدخول بحساب حقيقي.');
                              if (!await startDemo(navigator)) {
                                messenger.showSnackBar(SnackBar(content: Text(msg)));
                              }
                            },
                            child: Text(context.tr('Try demo (no account)', 'جرّب العرض التجريبي (بدون حساب)'),
                                style: const TextStyle(color: jsOnImage, decoration: TextDecoration.underline, decorationColor: jsOnImage)),
                          ),
                      ],
                    ),
                  ),
                ),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

class _LanguageSwitch extends StatelessWidget {
  const _LanguageSwitch({required this.arabic, required this.onChanged});
  final bool arabic;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget seg(String label, bool selected, bool value) => Expanded(
          child: Semantics(
            button: true,
            selected: selected,
            child: GestureDetector(
              onTap: () => onChanged(value),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? JsColors.limestone : Colors.transparent,
                  borderRadius: BorderRadius.circular(JsRadius.lg - 2),
                ),
                child: Text(label,
                    style: JsType.of(context, JsText.labelL, color: selected ? JsColors.basalt : jsOnImage)),
              ),
            ),
          ),
        );
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0x33141615),
        borderRadius: BorderRadius.circular(JsRadius.lg + 2),
        border: Border.all(color: const Color(0x66F6F4EF)),
      ),
      child: Row(textDirection: TextDirection.ltr, children: [
        seg('English', !arabic, false),
        seg('العربية', arabic, true),
      ]),
    );
  }
}

/// Asks which kind of provider, then opens the sign-up.
Future<void> openProviderSignup(BuildContext context) async {
  final role = await showModalBottomSheet<SignupRole>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          JsLabel(ctx.tr('Become a provider', 'انضم كمزوّد'), role: JsText.h2),
          const SizedBox(height: 4),
          JsLabel(ctx.tr('Every provider is checked by JordanSide before going live.', 'تتحقق جوردن سايد من كل مزوّد قبل النشر.'),
              role: JsText.bodyS, color: ctx.js.textSecondary),
          const SizedBox(height: 12),
          ListTile(
            leading: const Icon(Icons.badge_outlined),
            title: Text(ctx.tr('Licensed guide', 'مرشد مرخّص')),
            subtitle: Text(ctx.tr('Tours, hikes and private guiding', 'جولات ومشي وإرشاد خاص')),
            onTap: () => Navigator.pop(ctx, SignupRole.guide),
          ),
          ListTile(
            leading: const Icon(Icons.storefront_outlined),
            title: Text(ctx.tr('Host, operator or service partner', 'مضيف أو مشغّل أو شريك خدمات')),
            subtitle: Text(ctx.tr('Home cooking, camps, transport, food', 'طبخ منزلي، مخيمات، نقل، طعام')),
            onTap: () => Navigator.pop(ctx, SignupRole.partner),
          ),
        ]),
      ),
    ),
  );
  if (role != null && context.mounted) {
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => GuidePartnerSignupScreen(role: role)));
  }
}
