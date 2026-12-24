import 'package:flutter/material.dart';

import '../../core/theme/js_colors.dart';
import '../../core/theme/js_typography.dart';
import '../../core/widgets/js_components.dart';
import '../../core/widgets/v5_kit.dart';
import 'data/cook_store.dart';
import 'models/cook.dart';

Future<T?> cookPush<T>(BuildContext context, Widget page) => Navigator.of(context).push<T>(MaterialPageRoute<T>(builder: (_) => page));

/// "6 dawali" / "6 دوالي", joined for a whole order.
String linesText(BuildContext context, FoodOrder o) => o.lines.map((l) => '${l.count} × ${context.tr(l.nameEn, l.nameAr)}').join(context.tr(', ', '، '));

String portionsText(BuildContext context, int n) =>
    context.tr(n == 1 ? '1 portion' : '$n portions', arCount(n, one: 'حصة واحدة', two: 'حصتان', few: 'حصص', many: 'حصة'));

String townOf(BuildContext context, Cook c) => context.tr(c.town.nameEn, c.town.nameAr);

String factsText(BuildContext context, CookDish d) =>
    d.facts.isEmpty ? context.tr('Not declared, ask first', 'مش مذكور، اسأل أول') : [for (final f in DishFact.values) if (d.facts.contains(f)) context.tr(f.nameEn, f.nameAr)].join(context.tr(', ', '، '));

String issueText(BuildContext context, FoodIssue i, Cook c) => switch (i) {
      FoodIssue.unavailable => context.tr('Food orders are not open yet.', 'طلبات الأكل لسا ما فتحت.'),
      FoodIssue.nothingChosen => context.tr('Choose at least one dish.', 'اختر طبق واحد على الأقل.'),
      FoodIssue.tooLate => context.tr(
          c.daysBefore == 1 ? 'Order at least one day before.' : 'Order at least ${c.daysBefore} days before.',
          'اطلب قبل ${arCount(c.daysBefore, one: 'يوم', two: 'يومين', few: 'أيام', many: 'يوم')} على الأقل.',
        ),
      FoodIssue.dayOff => context.tr('${c.nameEn} does not cook on this day.', '${c.nameAr} ما بتطبخ بهاليوم.'),
      FoodIssue.tooMany => context.tr('${c.nameEn} cannot make that many on this day.', '${c.nameAr} ما بتقدر تعمل هالكمية بهاليوم.'),
      FoodIssue.noDelivery => context.tr('${c.nameEn} does not deliver.', 'ما في توصيل من ${c.nameAr}.'),
    };

JsBadge foodBadge(BuildContext context, FoodOrder o, DateTime now) {
  if (o.isEnded(now)) return JsBadge(context.tr('Ended, no answer', 'انتهى بدون رد'));
  return switch (o.status) {
    FoodStatus.waiting => JsBadge(context.tr('Waiting for the cook', 'بانتظار الطبّاخة'), tone: JsTone.warning),
    FoodStatus.accepted => JsBadge(context.tr('Accepted', 'مقبول'), tone: JsTone.success),
    FoodStatus.cooked => JsBadge(context.tr('Cooked', 'جاهز'), tone: JsTone.success),
    FoodStatus.onWay => JsBadge(context.tr('On its way', 'بالطريق'), tone: JsTone.success),
    FoodStatus.delivered => JsBadge(context.tr('Delivered', 'وصل'), tone: JsTone.neutral),
    FoodStatus.declined => JsBadge(context.tr('Cannot be made', 'ما بيزبط'), tone: JsTone.danger),
    FoodStatus.cancelled => JsBadge(context.tr('Cancelled', 'ملغى')),
  };
}

/// A cook in a list. [selected] turns it into a choice.
class CookTile extends StatelessWidget {
  const CookTile({super.key, required this.cook, required this.onTap, this.selected});
  final Cook cook;
  final VoidCallback onTap;
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final on = selected ?? false;
    return JsCard(
      onTap: onTap,
      color: on ? c.oliveTint : null,
      borderColor: on ? c.primary : null,
      child: Row(children: [
        JsAvatar(context.tr(cook.nameEn, cook.nameAr), size: 48),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            JsLabel(context.tr(cook.nameEn, cook.nameAr), role: JsText.title),
            JsLabel(cook.menu.map((d) => context.tr(d.nameEn, d.nameAr)).join(context.tr(', ', '، ')), role: JsText.bodyS, color: c.textSecondary, maxLines: 2),
            JsLabel('${context.tr('Home cook', 'طبخ بيتي')} · ${townOf(context, cook)}', role: JsText.bodyS, color: c.textTertiary),
          ]),
        ),
        const SizedBox(width: 8),
        Icon(selected == null ? (Icons.chevron_right) : (on ? Icons.radio_button_checked : Icons.radio_button_unchecked), color: on ? c.primary : c.textTertiary),
      ]),
    );
  }
}

/// − n + for a dish.
class DishCounter extends StatelessWidget {
  const DishCounter({super.key, required this.dish, required this.value, required this.onChanged});
  final CookDish dish;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final name = context.tr(dish.nameEn, dish.nameAr);
    Widget button(IconData icon, String label, int? next) => IconButton.outlined(tooltip: label, onPressed: next == null ? null : () => onChanged(next), icon: Icon(icon, size: 18));
    return Row(mainAxisSize: MainAxisSize.min, children: [
      if (value > 0) ...[
        button(Icons.remove, context.tr('Fewer: $name', 'أقل: $name'), value - 1),
        SizedBox(width: 28, child: JsLabel('$value', role: JsText.labelL, align: TextAlign.center)),
      ],
      button(Icons.add, context.tr('More: $name', 'أكثر: $name'), value < dish.maxPerDay ? value + 1 : null),
    ]);
  }
}

/// One step of an order's progress.
class StepLine extends StatelessWidget {
  const StepLine({super.key, required this.title, required this.done, this.text, this.last = false});
  final String title;
  final String? text;
  final bool done, last;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Column(children: [
          Icon(done ? Icons.check_circle : Icons.radio_button_unchecked, size: 20, color: done ? c.success : c.textTertiary),
          if (!last) Expanded(child: Container(width: 2, color: done ? c.success : c.border)),
        ]),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: last ? 0 : 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              JsLabel(title, role: JsText.labelL, color: done ? c.textPrimary : c.textSecondary),
              if (text != null) JsLabel(text!, role: JsText.bodyS, color: c.textSecondary),
            ]),
          ),
        ),
      ]),
    );
  }
}
