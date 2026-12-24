import 'package:flutter/material.dart';

import '../../features/authentication/screens/welcome_screen.dart';
import '../../features/cooks/screens/cook_workspace_screen.dart';
import '../../features/provider/provider_workspace_screen.dart';
import '../../features/transport/screens/transport_workspace_screen.dart';
import '../navigation/root_shell.dart';
import '../theme/app_settings.dart';
import '../theme/js_colors.dart';
import '../theme/js_typography.dart';
import '../widgets/js_components.dart';
import '../widgets/v5_kit.dart';
import 'demo_data.dart';
import 'demo_mode.dart';

String demoRoleName(BuildContext context, DemoRole r) => switch (r) {
      DemoRole.tourist => context.tr('Tourist', 'سائح'),
      DemoRole.guide => context.tr('Guide', 'مرشد'),
      DemoRole.cook => context.tr('Home cook', 'طبخ بيتي'),
      DemoRole.driver => context.tr('Transport provider', 'مزوّد نقل'),
    };

IconData demoRoleIcon(DemoRole r) => switch (r) {
      DemoRole.tourist => Icons.luggage_outlined,
      DemoRole.guide => Icons.hiking,
      DemoRole.cook => Icons.soup_kitchen_outlined,
      DemoRole.driver => Icons.directions_car_outlined,
    };

/// First screen of [role]. Each role lives in the normal app screens.
Widget _homeOf(DemoRole role) => switch (role) {
      DemoRole.tourist => const RootShell(),
      DemoRole.guide => const ProviderWorkspaceScreen(),
      DemoRole.cook => const CookWorkspaceScreen(),
      DemoRole.driver => const TransportWorkspaceScreen(),
    };

/// Starts the demo as [role] (or switches to it) and opens its first screen.
/// Returns false when demo mode is off or a real user is signed in.
Future<bool> enterDemo(NavigatorState navigator, DemoRole role) async {
  if (!DemoMode.start()) return false;
  DemoMode.role.value = role;
  await DemoData.prepare();
  await DemoData.saveRole(role);
  if (!navigator.mounted) return true;
  navigator.pushAndRemoveUntil(MaterialPageRoute<void>(builder: (_) => _homeOf(role)), (_) => false);
  return true;
}

/// Leaves the demo and opens the role choice again. The demo data stays.
Future<void> leaveToRoleChoice(NavigatorState navigator) async {
  DemoMode.end();
  await DemoData.saveRole(null);
  if (!navigator.mounted) return;
  navigator.pushAndRemoveUntil(MaterialPageRoute<void>(builder: (_) => const DemoRoleScreen()), (_) => false);
}

/// "Who do you want to be?" (Figma V2 · page 50, D1).
class DemoRoleScreen extends StatefulWidget {
  const DemoRoleScreen({super.key, this.resume = false});

  /// Continue with the role of the last run, if there is one.
  final bool resume;

  @override
  State<DemoRoleScreen> createState() => _DemoRoleScreenState();
}

class _DemoRoleScreenState extends State<DemoRoleScreen> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.resume) _resume();
  }

  Future<void> _resume() async {
    final role = await DemoData.savedRole();
    if (role != null && mounted) await _enter(role);
  }

  Future<void> _enter(DemoRole role) async {
    if (_busy) return;
    setState(() => _busy = true);
    final ok = await enterDemo(Navigator.of(context), role);
    if (!ok && mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final roles = [
      (DemoRole.tourist, context.tr('Book a trip, travel, fill your passport', 'احجز رحلة، سافر، وعبّي جوازك')),
      (DemoRole.guide, context.tr('Answer requests, run the trip, mark attendance', 'ردّ على الطلبات، قود الرحلة، وسجّل الحضور')),
      (DemoRole.cook, context.tr('Add dishes, answer requests, cook for trips', 'أضف أطباق، ردّ على الطلبات، واطبخ للرحلات')),
      (DemoRole.driver, context.tr('Offer rides, accept requests, complete the ride', 'اعرض مشاوير، اقبل طلبات، وكمّل المشوار')),
    ];
    return Scaffold(
      backgroundColor: c.canvas,
      body: SafeArea(
        child: JsReadableWidth(
          maxWidth: 560,
          child: ListView(padding: const EdgeInsets.fromLTRB(20, 20, 20, 24), children: [
            Row(children: [
              Expanded(child: JsLabel('JordanSide', role: JsText.title, color: c.textBrand)),
              Flexible(child: JsBadge(context.tr('Demo version', 'نسخة تجريبية'), tone: JsTone.info)),
            ]),
            const SizedBox(height: 28),
            JsLabel(context.tr('Who do you want to be?', 'مين بدك تكون؟'), role: JsText.h1),
            const SizedBox(height: 6),
            JsLabel(
              context.tr('Try the app from four sides. You can switch at any time.', 'جرّب التطبيق من أربع جهات. بتقدر تبدّل بأي وقت.'),
              color: c.textSecondary,
            ),
            const SizedBox(height: 20),
            for (final (role, text) in roles)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: JsCard(
                  onTap: _busy ? null : () => _enter(role),
                  padding: const EdgeInsets.all(16),
                  child: Row(children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(color: c.oliveTint, borderRadius: BorderRadius.circular(JsRadius.lg)),
                      child: Icon(demoRoleIcon(role), color: c.textBrand),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        JsLabel(demoRoleName(context, role), role: JsText.h3),
                        const SizedBox(height: 2),
                        JsLabel(text, role: JsText.bodyS, color: c.textSecondary),
                      ]),
                    ),
                    Icon(Icons.chevron_right, color: c.textTertiary),
                  ]),
                ),
              ),
            const SizedBox(height: 4),
            JsNotice(
              tone: JsTone.info,
              title: context.tr('Everything here is sample data', 'كل البيانات هون تجريبية'),
              text: context.tr('No account, no real money, nothing is sent to anyone. It stays on this device.',
                  'بدون حساب وبدون مصاري حقيقية، وما بنرسل إشي لحدا. كله على هذا الجهاز.'),
            ),
            const SizedBox(height: 12),
            Center(
              child: TextButton.icon(
                icon: const Icon(Icons.language, size: 18),
                onPressed: () => AppSettings.instance.setLanguage(context.isRtl ? AppLanguage.english : AppLanguage.arabic),
                label: Text(context.isRtl ? 'English' : 'العربية'),
              ),
            ),
            if (!kDemoOnlyBuild)
              Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute<void>(builder: (_) => const WelcomeScreen()),
                    (_) => false,
                  ),
                  child: Text(context.tr('Back to the normal app', 'الرجوع للتطبيق العادي')),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
