import 'package:flutter/material.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../planner/demo_listing_text.dart';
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
      (true, false, _) when b.guideNotLinked => (
          context.tr('Request received', 'استلمنا طلبك'),
          context.tr('JordanSide has your request, but this guide’s account is not connected to requests yet, so the guide has not been told. Nothing is confirmed.',
              'وصل طلبك إلى JordanSide، لكن حساب هذا المرشد غير مربوط بالطلبات بعد، لذا لم يُبلَّغ المرشد. لا شيء مؤكَّد.'),
        ),
      (true, true, _) => (
          context.tr('Request saved', 'حُفظ الطلب'),
          context.tr('It has not been sent to the guide.', 'لم يُرسل إلى المرشد.'),
        ),
      (true, _, _) => (
          context.tr('Request sent to ${listingText(context, b.guideName)}', 'أُرسل الطلب إلى ${listingText(context, b.guideName)}'),
          b.source == BookingSource.demo
              ? context.tr('The guide accepts first, then you pay. Nothing is charged until then.', 'المرشد بقبل أول، وبعدها بتدفع. وقبلها ما بيندفع إشي.')
              : context.tr('The guide checks the date and accepts or declines. Nothing is confirmed until then.',
                  'يتحقق المرشد من الموعد ثم يقبل أو يرفض. لا شيء مؤكَّد قبل ذلك.'),
        ),
      (false, false, BookingStatus.confirmed) => (
          context.tr('Your seats are booked', 'تم حجز مقاعدك'),
          b.source == BookingSource.demo
              ? context.tr('Your guide has your booking.', 'حجزك وصل للمرشد.')
              : context.tr('JordanSide confirmed your seats.', 'أكّدت JordanSide مقاعدك.'),
        ),
      (false, false, BookingStatus.awaitingGuide) => (
          context.tr('Request sent to ${listingText(context, b.guideName)}', 'أُرسل الطلب إلى ${listingText(context, b.guideName)}'),
          context.tr('Your seats are confirmed only after the guide accepts.', 'مقاعدك بتتأكد بس بعد ما يقبل المرشد.'),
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
            en: 'Saved on this device only. Sign in and book again to send it to JordanSide and the guide. This is not a confirmed booking.',
            ar: 'محفوظ على هذا الجهاز فقط. سجّل الدخول واحجز مجددًا لإرساله إلى JordanSide والمرشد. هذا ليس حجزًا مؤكَّدًا.',
          ),
          const SizedBox(height: 12),
        ],
        SectionCard(children: [
          KeyValueRow(context.tr('Trip', 'الرحلة'), context.tr(b.titleEn, b.titleAr)),
          KeyValueRow(context.tr('When', 'الموعد'), tripDate(context, b.start)),
          KeyValueRow(context.tr('Guide', 'المرشد'), listingText(context, b.guideName)),
          KeyValueRow(private ? context.tr('Participants', 'المشاركون') : context.tr('Seats', 'المقاعد'), '${b.participants}'),
          KeyValueRow(
            context.tr('Amount', 'المبلغ'),
            b.amountComplete ? jod(context, b.amount) : context.tr('from ${jod(context, b.amount)}', 'من ${jod(context, b.amount)}'),
            bold: true,
          ),
          KeyValueRow(context.tr('Payment', 'الدفع'), paymentText(context, b)),
        ]),
      ]),
    );
  }
}
