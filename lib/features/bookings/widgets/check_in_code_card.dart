import 'dart:async';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../impact/screens/impact_screen.dart';
import '../data/attendance_store.dart';
import '../models/booking.dart';

/// A QR code that scanners can read in the light and in the dark theme.
class JsQr extends StatelessWidget {
  const JsQr(this.data, {super.key, this.size = 180});
  final String data;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(JsRadius.lg)),
          child: QrImageView(data: data, size: size, padding: EdgeInsets.zero),
        ),
      );
}

/// The traveller's check-in code on a booking, and what came of it. Empty
/// when the booking has no code or the server does not have this yet.
class CheckInCodeCard extends StatefulWidget {
  const CheckInCodeCard({super.key, required this.booking});
  final Booking booking;

  @override
  State<CheckInCodeCard> createState() => _CheckInCodeCardState();
}

class _CheckInCodeCardState extends State<CheckInCodeCard> {
  BookingCode? _code;
  Timer? _again;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final code = await AttendanceStore.instance.myCode(widget.booking.id);
    if (!mounted) return;
    setState(() => _code = code);
    // While the guide is taking codes, the answer should appear by itself.
    final now = DateTime.now();
    if (code != null && code.status != Attendance.present && now.isAfter(code.opens) && now.isBefore(code.closes)) {
      _again = Timer(const Duration(seconds: 8), _load);
    }
  }

  @override
  void dispose() {
    _again?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final code = _code;
    if (code == null) return const SizedBox.shrink();
    final now = DateTime.now();
    final Widget body;
    if (code.status == Attendance.present) {
      final ended = now.isAfter(code.closes.subtract(const Duration(hours: 12)));
      body = JsNotice(
        tone: JsTone.success,
        icon: Icons.how_to_reg_outlined,
        title: context.tr('You are checked in', 'تم تسجيل حضورك'),
        text: context.tr('Your guide confirmed it, ${jsDate(context, code.markedAt!, time: true)}.', 'أكّده المرشد، ${jsDate(context, code.markedAt!, time: true)}.'),
        action: ended ? context.tr('See your local impact', 'شوف أثر رحلتك') : null,
        onAction: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ImpactScreen())),
      );
    } else if (now.isAfter(code.closes)) {
      if (code.status == null) return const SizedBox.shrink();
      body = _absent(context, open: false);
    } else if (now.isBefore(code.opens.subtract(const Duration(hours: 22)))) {
      body = JsNotice(
        tone: JsTone.neutral,
        icon: Icons.qr_code_2,
        title: context.tr('Your check-in code opens here one day before', 'كود الحضور بيفتح هون قبل الرحلة بيوم'),
        text: context.tr('Show it to your guide when you meet.', 'فرجيه للمرشد لما تلتقوا.'),
      );
    } else {
      body = Column(children: [
        if (code.status == Attendance.absent) ...[_absent(context, open: true), const SizedBox(height: 12)],
        JsCard(
          color: c.oliveTint,
          borderColor: c.borderBrass,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            JsLabel(context.tr('Your check-in code', 'كود الحضور'), role: JsText.title),
            const SizedBox(height: 4),
            JsLabel(
              context.tr('Show it to your guide when you meet. They scan it or type the letters.', 'فرجيه للمرشد لما تلتقوا. بيعمله scan أو بيكتب الأحرف.'),
              color: c.textSecondary,
            ),
            const SizedBox(height: 14),
            Center(child: JsQr(code.qr)),
            const SizedBox(height: 12),
            Semantics(
              label: context.tr('Code ${code.code.split('').join(' ')}', 'الكود ${code.code.split('').join(' ')}'),
              child: ExcludeSemantics(
                child: Text(
                  code.spaced,
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.ltr,
                  style: JsType.of(context, JsText.title, color: c.textBrand).copyWith(fontSize: 30, letterSpacing: 4),
                ),
              ),
            ),
            const SizedBox(height: 8),
            JsLabel(
              context.tr('Do not send it to anyone else. It proves you were there.', 'لا تبعثه لحدا ثاني. هو اللي بيثبت إنك حضرت.'),
              role: JsText.bodyS,
              color: c.textSecondary,
              align: TextAlign.center,
            ),
          ]),
        ),
      ]);
    }
    return Padding(padding: const EdgeInsets.only(bottom: 12), child: body);
  }

  Widget _absent(BuildContext context, {required bool open}) => JsNotice(
        tone: JsTone.neutral,
        icon: Icons.person_off_outlined,
        title: context.tr('Your guide marked that you did not come', 'المرشد سجّل إنك ما أجيت'),
        text: open
            ? context.tr('Not correct? Show your guide the code below, or report a problem.', 'مش صحيح؟ فرجي المرشد الكود اللي تحت، أو بلّغ عن مشكلة.')
            : context.tr('Not correct? Report a problem below.', 'مش صحيح؟ بلّغ عن مشكلة من تحت.'),
      );
}
