import 'package:flutter/material.dart';

import '../../core/theme/js_colors.dart';
import '../../core/theme/js_typography.dart';
import '../../core/widgets/js_components.dart';
import '../../core/navigation/root_shell.dart';
import '../planner/screens/plan_screen.dart';
import '../bookings/screens/group_trips_screen.dart';
import '../bookings/screens/private_guide_screen.dart';
import 'data/trip_plan_store.dart';
import 'screens/trip_details_screen.dart';

/// "Plan a trip" (Figma page 12 · PROPOSED T2): one start point for the four
/// ways to plan. Extends the V3 "choose booking model" step (GROUP G0).
Future<void> showPlanTripSheet(BuildContext context) async {
  final navigator = Navigator.of(context);
  final newPlanTitle = context.tr('My Jordan trip', 'رحلتي في الأردن');
  final shell = RootShellScope.maybeOf(context);
  final choice = await showModalBottomSheet<int>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) {
      final c = ctx.js;
      Widget option(int i, IconData icon, String title, String body) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: c.surface,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(JsRadius.xl), side: BorderSide(color: c.border)),
              child: InkWell(
                borderRadius: BorderRadius.circular(JsRadius.xl),
                onTap: () => Navigator.pop(ctx, i),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(color: c.oliveTint, borderRadius: BorderRadius.circular(JsRadius.lg)),
                      child: Icon(icon, color: c.textBrand),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        JsLabel(title, role: JsText.labelL),
                        JsLabel(body, role: JsText.bodyS, color: c.textSecondary),
                      ]),
                    ),
                    Icon(ctx.isRtl ? Icons.chevron_left : Icons.chevron_right, color: c.textSecondary),
                  ]),
                ),
              ),
            ),
          );
      return SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          children: [
            JsLabel(ctx.tr('Plan a trip', 'خطّط رحلة'), role: JsText.h2),
            const SizedBox(height: 4),
            JsLabel(ctx.tr('Choose how you want to travel.', 'اختر الطريقة التي تريد أن تسافر بها.'), role: JsText.bodyM, color: c.textSecondary),
            const SizedBox(height: 14),
            option(0, Icons.edit_calendar_outlined, ctx.tr('Build my own', 'خطّط بنفسك'),
                ctx.tr('Pick dates and add places, guides, food and transport.', 'اختر التواريخ وأضف الأماكن والمرشدين والطعام والمواصلات.')),
            option(1, Icons.auto_awesome_outlined, ctx.tr('Suggest a plan for me', 'اقترح لي خطة'),
                ctx.tr('Answer a few questions and get a draft plan.', 'أجب عن بعض الأسئلة واحصل على مسودة خطة.')),
            option(2, Icons.groups_outlined, ctx.tr('Join a group trip', 'انضم إلى رحلة جماعية'),
                ctx.tr('Organised trips with a guide and fixed dates.', 'رحلات منظَّمة مع مرشد ومواعيد محددة.')),
            option(3, Icons.person_pin_circle_outlined, ctx.tr('Request a private guide', 'اطلب مرشدًا خاصًا'),
                ctx.tr('Your own guide for your group and your dates.', 'مرشد خاص لمجموعتك وفي مواعيدك.')),
          ],
        ),
      );
    },
  );
  if (choice == null) return;
  switch (choice) {
    case 0:
      final plan = await TripPlanStore.instance.createPlan(title: newPlanTitle);
      navigator.push(MaterialPageRoute<void>(builder: (_) => TripDetailsScreen(planId: plan.id)));
    case 1:
      if (shell != null) {
        shell.select(RootTab.plan.index);
      } else {
        navigator.push(MaterialPageRoute<void>(builder: (_) => const TripPlannerScreen()));
      }
    case 2:
      navigator.push(MaterialPageRoute<void>(builder: (_) => const GroupTripsScreen()));
    case 3:
      navigator.push(MaterialPageRoute<void>(builder: (_) => const PrivateGuideScreen()));
  }
}
