import 'package:flutter/material.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../models/booking.dart';
import '../widgets/booking_widgets.dart';
import 'my_bookings_screen.dart';

/// After booking or sending a request (Figma G8 / P7). States honestly
/// whether the server confirmed it.
class BookingConfirmationScreen extends StatelessWidget {
  const BookingConfirmationScreen({super.key, required this.booking});
  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final b = booking;
    final device = b.source == BookingSource.device;
    final private = b.model == BookingModel.privateGuide;
    final (title, body) = switch ((private, device, b.status)) {
      (true, _, _) => (
          context.tr('Request sent to ${b.guideName}', 'أُرسل الطلب إلى ${b.guideName}'),
          context.tr('The guide checks the date and accepts or declines. Nothing is confirmed until then.',
              'يتحقق المرشد من الموعد ثم يقبل أو يرفض. لا شيء مؤكَّد قبل ذلك.'),
        ),
      (false, false, BookingStatus.confirmed) => (
          context.tr('Your seats are booked', 'تم حجز مقاعدك'),
          context.tr('JordanSide confirmed your seats.', 'أكّدت JordanSide مقاعدك.'),
        ),
      _ => (
          context.tr('Reservation saved', 'تم حفظ الحجز'),
          context.tr('Waiting for confirmation.', 'بانتظار التأكيد.'),
        ),
    };
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Booking', 'الحجز')),
      bottomNavigationBar: JsCtaBar(children: [
        FilledButton(
          onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute<void>(
            builder: (_) => MyBookingsScreen(initialTab: b.status == BookingStatus.confirmed ? 0 : 1),
          )),
          child: Text(context.tr('View my bookings', 'عرض حجوزاتي')),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
          child: Text(context.tr('Done', 'تم')),
        ),
      ]),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Center(
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(color: device ? c.warningBg : c.successBg, shape: BoxShape.circle),
            child: Icon(device ? Icons.schedule : Icons.check, size: 34, color: device ? c.warning : c.success),
          ),
        ),
        const SizedBox(height: 14),
        JsLabel(title, role: JsText.h2, align: TextAlign.center),
        const SizedBox(height: 6),
        JsLabel(body, role: JsText.bodyM, color: c.textSecondary, align: TextAlign.center),
        const SizedBox(height: 16),
        Center(child: bookingPill(context, b)),
        const SizedBox(height: 16),
        if (device) ...[
          const DeviceOnlyBanner(
            en: 'Saved on this device only — the booking service is not connected yet, so JordanSide and the guide have not received this. It is not a confirmed booking.',
            ar: 'محفوظ على هذا الجهاز فقط — خدمة الحجز غير مربوطة بعد، لذا لم تستلمه JordanSide ولا المرشد. هذا ليس حجزًا مؤكَّدًا.',
          ),
          const SizedBox(height: 12),
        ],
        SectionCard(children: [
          KeyValueRow(context.tr('Trip', 'الرحلة'), context.tr(b.titleEn, b.titleAr)),
          KeyValueRow(context.tr('When', 'الموعد'), tripDate(context, b.start)),
          KeyValueRow(context.tr('Guide', 'المرشد'), b.guideName),
          KeyValueRow(private ? context.tr('Participants', 'المشاركون') : context.tr('Seats', 'المقاعد'), '${b.participants}'),
          KeyValueRow(
            context.tr('Amount', 'المبلغ'),
            b.amountComplete ? jod(context, b.amount) : context.tr('from ${jod(context, b.amount)}', 'من ${jod(context, b.amount)}'),
            bold: true,
          ),
          KeyValueRow(
            context.tr('Payment', 'الدفع'),
            b.payment == PaymentStatus.paid
                ? context.tr('Paid', 'مدفوع')
                : context.tr('Not taken in the app', 'لا يتم داخل التطبيق'),
          ),
        ]),
      ]),
    );
  }
}
