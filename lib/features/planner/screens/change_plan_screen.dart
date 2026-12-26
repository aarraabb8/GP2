import 'package:flutter/material.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../bookings/widgets/booking_widgets.dart' show jod;
import '../../payments/test_payment_screen.dart';
import '../engine/planner_models.dart';
import '../plan_change.dart';
import 'plan_screen.dart' show aiPrivacyText;

/// "What should change?" (Figma V5 · AI1 to AI4). Pops with the new request
/// and plan.
class ChangePlanScreen extends StatefulWidget {
  const ChangePlanScreen({super.key, required this.request, required this.plan, required this.build, this.aiChange});
  final TripRequest request;
  final Plan plan;
  final Plan Function(TripRequest) build;

  /// Asks the AI planner. Null when it cannot be used at all; its answer is
  /// null when the simple rules should try instead.
  final Future<(TripRequest, Plan)?> Function(Set<PlanWish> wishes, String text)? aiChange;

  @override
  State<ChangePlanScreen> createState() => _ChangePlanScreenState();
}

enum _Step { form, making, failed }

class _ChangePlanScreenState extends State<ChangePlanScreen> {
  final _text = TextEditingController();
  final _wishes = <PlanWish>{};
  _Step _step = _Step.form;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
    PlanAllowance.instance.load();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _change() async {
    FocusScope.of(context).unfocus();
    if (widget.aiChange case final ask?) {
      setState(() => _step = _Step.making);
      final made = await ask({..._wishes}, _text.text);
      if (!mounted || _step != _Step.making) return;
      final result = made ?? changePlan(widget.request, widget.plan, readPlanChange(_text.text, _wishes), widget.build);
      if (result == null) {
        setState(() => _step = _Step.failed);
      } else {
        Navigator.of(context).pop(result);
      }
      return;
    }
    // Planned first, paid second: a change that cannot be made costs nothing.
    final result = changePlan(widget.request, widget.plan, readPlanChange(_text.text, _wishes), widget.build);
    if (result != null && !PlanAllowance.instance.changeIsFree) {
      final card = await openTestPayment(
        context,
        title: context.tr('Change my plan', 'غيّر خطتي'),
        lines: [(context.tr('1 request', 'طلب واحد'), PlanAllowance.price)],
      );
      if (card == null || !mounted) return;
    }
    setState(() => _step = _Step.making);
    await Future<void>.delayed(const Duration(milliseconds: 700));
    // Cancelled while it was working.
    if (!mounted || _step != _Step.making) return;
    if (result == null) {
      setState(() => _step = _Step.failed);
      return;
    }
    final navigator = Navigator.of(context);
    await PlanAllowance.instance.useChange();
    navigator.pop(result);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: PlanAllowance.instance,
        builder: (context, _) {
          final free = PlanAllowance.instance.changeIsFree;
          final ready = _wishes.isNotEmpty || _text.text.trim().length >= 3;
          final price = jod(context, PlanAllowance.price);
          return Scaffold(
            backgroundColor: context.js.canvas,
            appBar: JsTopBar(title: context.tr('Change my plan', 'غيّر خطتي')),
            bottomNavigationBar: switch (_step) {
              _Step.form => JsCtaBar(children: [
                  FilledButton(
                    onPressed: ready ? _change : null,
                    child: Text(free ? context.tr('Change my plan', 'غيّر خطتي') : context.tr('Pay $price and change', 'ادفع $price وغيّر')),
                  ),
                  if (!free) TextButton(onPressed: () => Navigator.pop(context), child: Text(context.tr('Edit by hand, free', 'عدّل بإيدك، مجانًا'))),
                ]),
              // A paid request is already paid, so it cannot be dropped here.
              _Step.making => free ? JsCtaBar(children: [OutlinedButton(onPressed: () => setState(() => _step = _Step.form), child: Text(context.tr('Cancel', 'إلغاء')))]) : null,
              _Step.failed => JsCtaBar(children: [
                  FilledButton(onPressed: () => setState(() => _step = _Step.form), child: Text(context.tr('Try again', 'جرّب مرة ثانية'))),
                  TextButton(onPressed: () => Navigator.pop(context), child: Text(context.tr('Edit by hand', 'عدّل بإيدك'))),
                ]),
            },
            body: JsReadableWidth(
              child: switch (_step) {
                _Step.form => _form(context, free, price),
                _Step.making => _state(context, const SizedBox(width: 44, height: 44, child: CircularProgressIndicator()), context.tr('Making your plan', 'عم نجهّز خطتك'), null),
                _Step.failed => _state(
                    context,
                    Icon(Icons.sentiment_dissatisfied_outlined, size: 48, color: context.js.textTertiary),
                    context.tr('We could not make this change', 'ما قدرنا نعمل هالتغيير'),
                    context.tr('It did not count, and you were not charged. Try one of the ready choices, or name a town.', 'ما انحسب عليك، وما اندفع إشي. جرّب خيار من الجاهزين، أو اكتب اسم بلد.'),
                  ),
              },
            ),
          );
        },
      );

  Widget _state(BuildContext context, Widget icon, String title, String? text) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            icon,
            const SizedBox(height: 18),
            JsLabel(title, role: JsText.h2, align: TextAlign.center),
            if (text != null) ...[const SizedBox(height: 6), JsLabel(text, color: context.js.textSecondary, align: TextAlign.center)],
          ]),
        ),
      );

  Widget _form(BuildContext context, bool free, String price) => ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
        JsLabel(context.tr('What should change?', 'شو بدك تغيّر؟'), role: JsText.h2),
        const SizedBox(height: 12),
        if (PlanAllowance.instance.limited) ...[
          free
              ? JsNotice(
                  tone: JsTone.brand,
                  title: context.tr('1 free change left today', 'ضايلك تغيير مجاني اليوم'),
                  text: context.tr('After it, each request is $price.', 'بعده كل طلب بـ $price.'),
                )
              : JsNotice(
                  tone: JsTone.warning,
                  title: context.tr('Today’s free change is used', 'خلص التغيير المجاني لليوم'),
                  text: context.tr('This request is $price. Test mode, no real money. You can still remove stops yourself for free.', 'هالطلب بـ $price. وضع تجريبي بدون مصاري حقيقية. وبتقدر تشيل محطات بإيدك مجانًا.'),
                ),
          const SizedBox(height: 14),
        ],
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final w in PlanWish.values)
            JsChip(label: context.tr(w.nameEn, w.nameAr), selected: _wishes.contains(w), onTap: () => setState(() => _wishes.contains(w) ? _wishes.remove(w) : _wishes.add(w))),
        ]),
        const SizedBox(height: 14),
        TextField(
          key: const ValueKey('plan-change'),
          controller: _text,
          maxLines: 3,
          maxLength: 200,
          decoration: InputDecoration(labelText: context.tr('Or write it', 'أو اكتبها'), hintText: context.tr('For example: add Ajloun', 'مثلًا: ضيف عجلون')),
        ),
        const SizedBox(height: 6),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: false,
          onChanged: null,
          title: Text(context.tr('Places outside the app', 'أماكن من برّا التطبيق')),
          subtitle: Text(context.tr('Not available yet.', 'مش متاحة لسا.')),
        ),
        const SizedBox(height: 8),
        JsLabel(
          widget.aiChange != null
              ? aiPrivacyText(context)
              : context.tr('For now changes follow simple rules, with places from the app only.', 'هلأ التغييرات بتمشي على قواعد بسيطة، ومن أماكن التطبيق بس.'),
          role: JsText.bodyS,
          color: context.js.textTertiary,
        ),
      ]);
}
