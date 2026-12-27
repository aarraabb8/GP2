import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/demo/demo_mode.dart';
import '../../core/theme/js_colors.dart';
import '../../core/theme/js_typography.dart';
import '../../core/widgets/js_components.dart';
import '../../core/widgets/not_active.dart';
import '../../core/widgets/v5_kit.dart';
import '../bookings/models/money.dart';
import '../bookings/widgets/booking_widgets.dart' show jod;

/// One line of the payment summary.
typedef PayLine = (String label, Jod amount);

/// The public test cards. No other number is accepted, so nobody can type a
/// real card into this screen.
abstract final class TestCards {
  static const works = '4242424242424242';
  static const declined = '4000000000000002';

  static String digits(String s) => s.replaceAll(RegExp(r'\D'), '');
  static bool isTest(String s) => const {works, declined}.contains(digits(s));

  /// "4242 4242 4242 4242".
  static String grouped(String s) => RegExp(r'.{1,4}').allMatches(digits(s)).map((m) => m[0]).join(' ');

  /// MM/YY that is not in the past.
  static bool expiryOk(String s, DateTime now) {
    final m = RegExp(r'^(\d{2})/(\d{2})$').firstMatch(s.trim());
    if (m == null) return false;
    final month = int.parse(m[1]!), year = 2000 + int.parse(m[2]!);
    return month >= 1 && month <= 12 && !DateTime(year, month + 1).isBefore(now);
  }
}

/// "Card •••• 4242".
String cardLabel(BuildContext context, String last4) => context.tr('Card •••• $last4', 'بطاقة ${bidi('•••• $last4')}');

/// Opens the test payment. Returns the last four digits of the test card once
/// "paid", or null. Nothing is charged, nothing is sent, and the card number is
/// never stored. Outside the demo the screen opens, its last step says that card
/// payment is not active, and the answer is always null.
Future<String?> openTestPayment(
  BuildContext context, {
  required String title,
  required List<PayLine> lines,
  String? note,
}) async {
  return Navigator.of(context).push(MaterialPageRoute<String>(
    builder: (_) => TestPaymentScreen(title: title, lines: lines, note: note),
  ));
}

/// The strip that says no money is real.
class TestModeStrip extends StatelessWidget {
  const TestModeStrip({super.key});

  @override
  Widget build(BuildContext context) => JsNotice(
        tone: JsTone.warning,
        icon: Icons.science_outlined,
        title: context.tr('Test mode, no real money', 'وضع تجريبي، بدون مصاري حقيقية'),
        text: context.tr('Do not type a real card. Only the test cards work here.', 'لا تكتب بطاقة حقيقية. بس البطاقات التجريبية بتشتغل هون.'),
      );
}

/// Figma PAY1 to PAY4.
class TestPaymentScreen extends StatefulWidget {
  const TestPaymentScreen({super.key, required this.title, required this.lines, this.note});
  final String title;
  final List<PayLine> lines;
  final String? note;

  @override
  State<TestPaymentScreen> createState() => _TestPaymentScreenState();
}

enum _Step { form, processing, failed }

class _TestPaymentScreenState extends State<TestPaymentScreen> {
  final _form = GlobalKey<FormState>();
  final _number = TextEditingController();
  final _expiry = TextEditingController();
  final _cvc = TextEditingController();
  _Step _step = _Step.form;

  Jod get _total => widget.lines.fold(Jod.zero, (sum, l) => sum + l.$2);

  @override
  void dispose() {
    _number.dispose();
    _expiry.dispose();
    _cvc.dispose();
    super.dispose();
  }

  void _useTestCard() => setState(() {
        final next = DateTime.now().year + 2;
        _number.text = TestCards.grouped(TestCards.works);
        _expiry.text = '12/${(next % 100).toString().padLeft(2, '0')}';
        _cvc.text = '123';
      });

  Future<void> _pay() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    if (!DemoMode.isActive) {
      return showNotActive(context,
          text: context.tr('Paying by card does not work yet. Nothing was charged and nothing was booked.', 'الدفع بالبطاقة لسا ما بيشتغل. ما اندفع إشي وما انحجز إشي.'));
    }
    final digits = TestCards.digits(_number.text);
    setState(() => _step = _Step.processing);
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    if (digits == TestCards.declined) {
      setState(() => _step = _Step.failed);
      return;
    }
    Navigator.of(context).pop(digits.substring(digits.length - 4));
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: _step != _Step.processing,
        child: Scaffold(
          backgroundColor: context.js.canvas,
          appBar: JsTopBar(title: context.tr('Payment', 'الدفع')),
          bottomNavigationBar: switch (_step) {
            _Step.form => JsCtaBar(children: [
                FilledButton(onPressed: _pay, child: Text(context.tr('Pay ${jod(context, _total)}', 'ادفع ${jod(context, _total)}'))),
              ]),
            _Step.processing => null,
            _Step.failed => JsCtaBar(children: [
                FilledButton(onPressed: () => setState(() => _step = _Step.form), child: Text(context.tr('Try another card', 'جرّب بطاقة ثانية'))),
                TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(context.tr('Go back', 'رجوع'))),
              ]),
          },
          body: JsReadableWidth(
            child: switch (_step) {
              _Step.form => _formView(context),
              _Step.processing => _state(
                  context,
                  const SizedBox(width: 44, height: 44, child: CircularProgressIndicator()),
                  context.tr('Checking your payment', 'عم نتأكد من الدفع'),
                  context.tr('Keep this page open.', 'خلّي هالصفحة مفتوحة.'),
                ),
              _Step.failed => _state(
                  context,
                  Icon(Icons.credit_card_off_outlined, size: 48, color: context.js.danger),
                  context.tr('The card was declined', 'البطاقة انرفضت'),
                  context.tr('Nothing was charged and nothing was booked.', 'ما اندفع إشي وما انحجز إشي.'),
                ),
            },
          ),
        ),
      );

  Widget _state(BuildContext context, Widget icon, String title, String text) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            icon,
            const SizedBox(height: 18),
            JsLabel(title, role: JsText.h2, align: TextAlign.center),
            const SizedBox(height: 6),
            JsLabel(text, color: context.js.textSecondary, align: TextAlign.center),
          ]),
        ),
      );

  Widget _formView(BuildContext context) {
    final c = context.js;
    return Form(
      key: _form,
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
        if (!DemoMode.isActive)
          NotActiveStrip(text: context.tr('This shows how paying by card will work.', 'هاي بتفرجيك كيف رح يكون الدفع بالبطاقة.')),
        const TestModeStrip(),
        const SizedBox(height: 16),
        JsLabel(widget.title, role: JsText.h2),
        const SizedBox(height: 14),
        TextFormField(
          key: const ValueKey('card-number'),
          controller: _number,
          keyboardType: TextInputType.number,
          textDirection: TextDirection.ltr,
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[0-9 ]')), LengthLimitingTextInputFormatter(19)],
          decoration: InputDecoration(labelText: context.tr('Card number', 'رقم البطاقة'), hintText: '4242 4242 4242 4242'),
          validator: (v) => TestCards.isTest(v ?? '') ? null : context.tr('Use a test card. Real cards are not accepted.', 'استخدم بطاقة تجريبية. البطاقات الحقيقية ما بتنقبل.'),
        ),
        const SizedBox(height: 12),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: TextFormField(
              controller: _expiry,
              keyboardType: TextInputType.datetime,
              textDirection: TextDirection.ltr,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[0-9/]')), LengthLimitingTextInputFormatter(5)],
              decoration: InputDecoration(labelText: context.tr('Expiry', 'الانتهاء'), hintText: '12/30'),
              validator: (v) => TestCards.expiryOk(v ?? '', DateTime.now()) ? null : context.tr('Month / year', 'شهر / سنة'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextFormField(
              controller: _cvc,
              keyboardType: TextInputType.number,
              textDirection: TextDirection.ltr,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
              decoration: InputDecoration(labelText: context.tr('Security code', 'رمز الأمان'), hintText: '123'),
              validator: (v) => (v ?? '').length == 3 ? null : context.tr('3 digits', '3 أرقام'),
            ),
          ),
        ]),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: _useTestCard,
            icon: const Icon(Icons.credit_card, size: 18),
            label: Text(context.tr('Fill in the test card', 'عبّي البطاقة التجريبية')),
          ),
        ),
        const SizedBox(height: 10),
        JsCard(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Column(children: [
            for (final (label, amount) in widget.lines) JsKeyValue(label, jod(context, amount)),
            JsKeyValue(context.tr('Total', 'المجموع'), jod(context, _total), divider: false),
          ]),
        ),
        if (widget.note != null) ...[
          const SizedBox(height: 12),
          JsLabel(widget.note!, role: JsText.bodyS, color: c.textSecondary),
        ],
      ]),
    );
  }
}
