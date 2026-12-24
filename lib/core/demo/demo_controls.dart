import 'package:flutter/material.dart';

import '../theme/app_settings.dart';
import '../theme/js_colors.dart';
import '../theme/js_typography.dart';
import '../widgets/js_components.dart';
import '../widgets/v5_kit.dart';
import 'demo_clock.dart';
import 'demo_data.dart';
import 'demo_mode.dart';
import 'demo_role_screen.dart';

/// Demo controls (Figma V2 · page 50, D3): switch role, jump to the trip day,
/// language, reset, leave.
Future<void> showDemoControls(NavigatorState navigator) => showModalBottomSheet<void>(
      context: navigator.overlay!.context,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (_) => _DemoControls(navigator: navigator),
    );

class _DemoControls extends StatelessWidget {
  const _DemoControls({required this.navigator});
  final NavigatorState navigator;

  Future<void> _jump(BuildContext context) async {
    final sheet = Navigator.of(context);
    final messenger = ScaffoldMessenger.maybeOf(navigator.context);
    if (!await DemoData.jumpToTripDay()) return;
    sheet.pop();
    final ctx = navigator.overlay?.context;
    if (ctx == null || !ctx.mounted) return;
    messenger?.showSnackBar(SnackBar(
      content: Text(ctx.tr('The demo date is now ${jsDate(ctx, DemoClock.now(), time: true)}', 'تاريخ التجربة صار ${jsDate(ctx, DemoClock.now(), time: true)}')),
    ));
  }

  Future<void> _reset(BuildContext context) async {
    final yes = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            JsLabel(ctx.tr('Reset the demo?', 'بدك تعيد ضبط التجربة؟'), role: JsText.h2),
            const SizedBox(height: 8),
            JsLabel(
              ctx.tr(
                'Bookings, points, stamps and messages made in this demo are removed for all three roles. The starting sample data comes back.',
                'بننشال كل الحجوزات والنقاط والأختام والرسائل اللي صارت بهالتجربة للأدوار الثلاثة، وبترجع البيانات الأولى.',
              ),
              color: ctx.js.textSecondary,
            ),
            const SizedBox(height: 20),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: ctx.js.danger),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(ctx.tr('Reset', 'إعادة ضبط')),
            ),
            const SizedBox(height: 10),
            OutlinedButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('Keep everything', 'خلّي كل إشي'))),
          ]),
        ),
      ),
    );
    if (yes != true) return;
    await DemoData.reset();
    // Opens the current role again, so no screen keeps removed data.
    await enterDemo(navigator, DemoMode.role.value);
    final ctx = navigator.overlay?.context;
    if (ctx == null || !ctx.mounted) return;
    await showDialog<void>(
      context: ctx,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.restart_alt, color: ctx.js.success),
        title: Text(ctx.tr('The demo is back to the start', 'رجعت التجربة للبداية')),
        content: Text(ctx.tr('You can begin any of the three roles again.', 'بتقدر تبدأ من جديد بأي دور من الثلاثة.')),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('OK', 'حسناً')))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final trip = DemoData.nextTripDay;
    Widget row(IconData icon, String title, String subtitle, VoidCallback? onTap, {Widget? trailing}) => ListTile(
          contentPadding: EdgeInsets.zero,
          enabled: onTap != null,
          leading: Icon(icon, color: onTap == null ? c.textDisabled : c.textBrand),
          title: Text(title),
          subtitle: Text(subtitle),
          trailing: trailing,
          onTap: onTap,
        );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          JsLabel(context.tr('Demo controls', 'أدوات التجربة'), role: JsText.h2),
          const SizedBox(height: 14),
          JsLabel(context.tr('You are using the app as', 'أنت تستخدم التطبيق كـ'), role: JsText.bodyS, color: c.textSecondary),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final r in DemoRole.values)
              JsChip(
                label: demoRoleName(context, r),
                selected: DemoMode.role.value == r,
                onTap: () {
                  Navigator.pop(context);
                  if (DemoMode.role.value != r) enterDemo(navigator, r);
                },
              ),
          ]),
          const SizedBox(height: 10),
          row(
            Icons.event_available_outlined,
            context.tr('Jump to the trip day', 'انتقل ليوم الرحلة'),
            trip == null
                ? context.tr('Works once a trip or ride you booked is accepted', 'بتشتغل لما تنقبل رحلة أو مشوار حجزته')
                : context.tr('Moves the demo date to ${jsDate(context, trip)}', 'بحوّل تاريخ التجربة إلى ${jsDate(context, trip)}'),
            trip == null ? null : () => _jump(context),
          ),
          row(
            Icons.language,
            context.tr('Language', 'اللغة'),
            context.tr('English', 'العربية'),
            () => AppSettings.instance.setLanguage(context.isRtl ? AppLanguage.english : AppLanguage.arabic),
            trailing: JsLabel(context.isRtl ? 'English' : 'العربية', role: JsText.labelL, color: c.textBrand),
          ),
          row(
            Icons.restart_alt,
            context.tr('Reset the demo', 'إعادة ضبط التجربة'),
            context.tr('Back to the starting data', 'رجوع للبيانات الأولى'),
            () => _reset(context),
          ),
          row(
            Icons.logout,
            context.tr('Leave to role choice', 'الرجوع لاختيار الدور'),
            context.tr('What you did stays on this device', 'اللي عملته بضل على هذا الجهاز'),
            () => leaveToRoleChoice(navigator),
          ),
          const SizedBox(height: 10),
          OutlinedButton(onPressed: () => Navigator.pop(context), child: Text(context.tr('Close', 'إغلاق'))),
        ]),
      ),
    );
  }
}
