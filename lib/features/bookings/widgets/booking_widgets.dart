import 'package:flutter/material.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart' show arCount;
import '../../payments/test_payment_screen.dart' show cardLabel;
import '../booking_config.dart';
import '../models/booking.dart';
import '../models/family_suitability.dart';
import '../models/group_trip.dart';
import '../models/money.dart';
import '../models/price_quote.dart';

/// "JOD 20" / "20 د.أ" for the current direction.
String jod(BuildContext context, Jod amount) => amount.label(arabic: context.isRtl);

/// Weekday · day month · HH:mm in the current language.
String tripDate(BuildContext context, DateTime d, {bool time = true}) {
  const en = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const ar = ['الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
  const mEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  const mAr = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
  final rtl = context.isRtl;
  final hm = '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  final day = '${(rtl ? ar : en)[d.weekday - 1]} ${d.day} ${(rtl ? mAr : mEn)[d.month - 1]}';
  return time ? '$day · $hm' : day;
}

/// Tone of a [StatusPill].
enum PillTone { neutral, brand, success, warning, danger }

/// Figma "V3/Status Pill".
class StatusPill extends StatelessWidget {
  const StatusPill(this.label, {super.key, this.tone = PillTone.neutral, this.icon});
  final String label;
  final PillTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final (bg, fg) = switch (tone) {
      PillTone.neutral => (c.surfaceAlt, c.textSecondary),
      PillTone.brand => (c.oliveTint, c.textBrand),
      PillTone.success => (c.successBg, c.success),
      PillTone.warning => (c.warningBg, c.warning),
      PillTone.danger => (c.dangerBg, c.danger),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(JsRadius.pill)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 13, color: fg), const SizedBox(width: 4)],
        Flexible(child: Text(label, style: JsType.of(context, JsText.labelM, color: fg))),
      ]),
    );
  }
}

/// Pill for a booking's state (cancellation first, then booking status).
StatusPill bookingPill(BuildContext context, Booking b) {
  final cancel = b.cancellation;
  // A request kept on this device never reached the guide or JordanSide, so
  // it must not read as waiting for anyone or as approved by anyone.
  if (b.source == BookingSource.device) {
    if (cancel != null) return StatusPill(context.tr('Cancelled on this device', 'أُلغي على هذا الجهاز'), tone: PillTone.neutral);
    if (b.status == BookingStatus.awaitingGuide) return StatusPill(context.tr('Not sent to the guide', 'لم يُرسَل إلى المرشد'), tone: PillTone.warning);
  }
  if (b.cancelledForGood) return StatusPill(context.tr('Cancelled', 'ملغى'), tone: PillTone.neutral);
  if (cancel != null) {
    return switch (cancel.status) {
      CancellationStatus.requested => StatusPill(context.tr('Cancellation pending', 'الإلغاء قيد المراجعة'), tone: PillTone.warning),
      CancellationStatus.approved => StatusPill(context.tr('Cancellation approved', 'تمت الموافقة على الإلغاء'), tone: PillTone.success),
      CancellationStatus.rejected => StatusPill(context.tr('Cancellation rejected', 'رُفض الإلغاء'), tone: PillTone.danger),
      CancellationStatus.refundProcessing => StatusPill(context.tr('Refund processing', 'الاسترداد قيد المعالجة'), tone: PillTone.warning),
      CancellationStatus.refunded => StatusPill(context.tr('Refunded', 'تم الاسترداد'), tone: PillTone.success),
    };
  }
  if (b.source == BookingSource.demo && b.status == BookingStatus.confirmed) {
    switch (b.guideMark) {
      case GuideMark.present:
        return StatusPill(context.tr('Waiting for you to confirm', 'بانتظار تأكيدك'), tone: PillTone.warning);
      case GuideMark.noShow:
        return StatusPill(context.tr('Marked as not attended', 'مسجّلة غياب'), tone: PillTone.neutral);
      case null:
    }
  }
  if (b.awaitsPayment) return StatusPill(context.tr('Accepted, pay to confirm', 'انقبل، ادفع ليتأكد'), tone: PillTone.warning);
  return switch (b.status) {
    BookingStatus.awaitingGuide => StatusPill(context.tr('Awaiting guide', 'بانتظار المرشد'), tone: PillTone.warning),
    BookingStatus.pending => StatusPill(context.tr('Pending', 'قيد الانتظار'), tone: PillTone.warning),
    BookingStatus.confirmed => StatusPill(context.tr('Confirmed', 'مؤكَّد'), tone: PillTone.success),
    BookingStatus.completed => StatusPill(context.tr('Completed', 'مكتمل'), tone: PillTone.neutral),
    BookingStatus.cancelled => StatusPill(context.tr('Cancelled', 'ملغى'), tone: PillTone.danger),
    BookingStatus.declined => StatusPill(context.tr('Declined', 'مرفوض'), tone: PillTone.danger),
  };
}

/// Brass dashed tag for values the business has not decided (Figma
/// "V3/Config Tag").
class ConfigTag extends StatelessWidget {
  const ConfigTag(this.label, {super.key});
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: c.warningBg,
        borderRadius: BorderRadius.circular(JsRadius.pill),
        border: Border.all(color: c.borderBrass),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.tune, size: 12, color: c.textAccent),
        const SizedBox(width: 4),
        Flexible(child: Text(label, style: JsType.of(context, JsText.labelM, color: c.textAccent))),
      ]),
    );
  }
}

/// "8 years" / "8 سنين" / "12 سنة".
String yearsText(BuildContext context, int n) =>
    context.tr(n == 1 ? '1 year' : '$n years', arCount(n, one: 'سنة', two: 'سنتين', few: 'سنين', many: 'سنة'));

/// Who can come, in one short line. The guide of the trip decided it.
String suitsText(BuildContext context, FamilySuitability f) {
  final min = f.minimumAge, best = f.recommendedMinAge;
  if (!f.childrenAllowed) return context.tr('Adults only', 'للكبار بس');
  if (min != null && min > 0) return context.tr('Children from ${yearsText(context, min)}', 'الأطفال من عمر ${yearsText(context, min)}');
  if (best != null && best > 0) return context.tr('Best from ${yearsText(context, best)}', 'أنسب من عمر ${yearsText(context, best)}');
  return context.tr('Suits all ages', 'مناسبة لكل الأعمار');
}

String traitText(BuildContext context, TripTrait t) => switch (t) {
      TripTrait.longWalk => context.tr('Long walk', 'مشي طويل'),
      TripTrait.stairs => context.tr('Many stairs', 'درج كثير'),
      TripTrait.highEdges => context.tr('High edges', 'حواف عالية'),
      TripTrait.water => context.tr('Deep or fast water', 'ميّ عميقة أو قوية'),
      TripTrait.dark => context.tr('Dark or narrow places', 'أماكن معتمة أو ضيقة'),
      TripTrait.nightOut => context.tr('Night outdoors', 'نومة برّا'),
      TripTrait.bumpyRide => context.tr('Bumpy car ride', 'سيارة بتخضّ'),
      TripTrait.pushchair => context.tr('Pushchair works', 'عرباية الأطفال بتمشي'),
      TripTrait.playSpace => context.tr('Space to play', 'في مكان يلعبوا'),
      TripTrait.toilets => context.tr('Toilets nearby', 'في حمّامات قريبة'),
    };

IconData traitIcon(TripTrait t) => switch (t) {
      TripTrait.longWalk => Icons.directions_walk,
      TripTrait.stairs => Icons.stairs_outlined,
      TripTrait.highEdges => Icons.landscape_outlined,
      TripTrait.water => Icons.waves,
      TripTrait.dark => Icons.flashlight_on_outlined,
      TripTrait.nightOut => Icons.nights_stay_outlined,
      TripTrait.bumpyRide => Icons.directions_car_outlined,
      TripTrait.pushchair => Icons.child_friendly_outlined,
      TripTrait.playSpace => Icons.toys_outlined,
      TripTrait.toilets => Icons.wc_outlined,
    };

/// Who a trip suits, as one pill (Figma V5, page 56, C2).
class FamilyTags extends StatelessWidget {
  const FamilyTags(this.f, {super.key});
  final FamilySuitability f;

  @override
  Widget build(BuildContext context) {
    final limited = (f.minimumAge ?? f.recommendedMinAge ?? 0) > 0;
    return StatusPill(
      suitsText(context, f),
      tone: !f.childrenAllowed ? PillTone.danger : (limited ? PillTone.warning : PillTone.success),
      icon: Icons.family_restroom,
    );
  }
}

/// "Is it good for children?" on a trip page: the answer, why, and what the
/// guide wrote for parents (Figma V5, page 56, C2).
class ChildrenCard extends StatelessWidget {
  const ChildrenCard(this.f, {super.key});
  final FamilySuitability f;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final note = f.safetyNote?.trim() ?? '';
    return SectionCard(title: context.tr('Is it good for children?', 'مناسبة للأطفال؟'), children: [
      Align(alignment: AlignmentDirectional.centerStart, child: FamilyTags(f)),
      const SizedBox(height: 10),
      if (f.traits.isEmpty && note.isEmpty)
        Text(context.tr('The guide did not write why. Ask before you book.', 'المرشد ما كتب السبب. اسأله قبل ما تحجز.'),
            style: JsType.of(context, JsText.bodyS, color: c.textSecondary)),
      for (final t in f.traits)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [
            Icon(traitIcon(t), size: 18, color: t.helps ? c.success : c.textSecondary),
            const SizedBox(width: 8),
            Expanded(child: Text(traitText(context, t), style: JsType.of(context, JsText.bodyM))),
          ]),
        ),
      if (note.isNotEmpty) ...[
        const SizedBox(height: 6),
        DeviceOnlyBanner(en: note, ar: note),
      ],
      const SizedBox(height: 8),
      Text(context.tr('Set by the guide of this trip', 'حدّدها مرشد الرحلة نفسه'), style: JsType.of(context, JsText.bodyS, color: c.textSecondary)),
    ]);
  }
}

/// Seats for a card. A guest cannot see how many are booked, so a guest gets
/// the size of the group and never a number of free seats.
String seatsShort(BuildContext context, GroupTrip t) => t.seatsKnown
    ? context.tr(t.seatsLeft == 1 ? '1 seat left' : '${t.seatsLeft} seats left', arCount(t.seatsLeft, one: 'مقعد واحد متبقٍ', two: 'مقعدان متبقيان', few: 'مقاعد متبقية', many: 'مقعدًا متبقيًا'))
    : context.tr('Up to ${t.capacity} people', 'حتى ${arCount(t.capacity, one: 'شخص واحد', two: 'شخصين', few: 'أشخاص', many: 'شخصًا')}');

/// Seats left with a bar (Figma "V3/Capacity Meter").
class CapacityMeter extends StatelessWidget {
  const CapacityMeter(this.trip, {super.key});
  final GroupTrip trip;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    if (!trip.seatsKnown) {
      return JsLabel(
        context.tr('Up to ${trip.capacity} seats. Sign in to see how many are left.', 'حتى ${trip.capacity} مقعدًا. سجّل الدخول لمعرفة المتبقي.'),
        role: JsText.bodyM,
        color: c.textSecondary,
      );
    }
    final a = trip.availability;
    final color = switch (a) {
      SeatAvailability.available => c.success,
      SeatAvailability.fewLeft => c.warning,
      SeatAvailability.full => c.danger,
    };
    final label = switch (a) {
      SeatAvailability.full => context.tr('Fully booked', 'مكتملة الحجز'),
      _ => context.tr('${trip.seatsLeft} of ${trip.capacity} ${trip.capacity == 1 ? 'seat' : 'seats'} left', '${trip.seatsLeft} من ${trip.capacity} مقعدًا متاحة'),
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text(label, style: JsType.of(context, JsText.labelL, color: color))),
        Text(context.tr('${trip.bookedSeats} booked', '${trip.bookedSeats} محجوزة'),
            style: JsType.of(context, JsText.bodyS, color: c.textSecondary)),
      ]),
      const SizedBox(height: 6),
      ClipRRect(
        borderRadius: BorderRadius.circular(4),
        // The two texts above say it in words.
        child: ExcludeSemantics(
          child: LinearProgressIndicator(
            value: trip.capacity == 0 ? 1 : trip.bookedSeats / trip.capacity,
            minHeight: 6,
            backgroundColor: c.surfaceAlt,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ),
    ]);
  }
}

/// Bordered card section with a title.
class SectionCard extends StatelessWidget {
  const SectionCard({super.key, this.title, required this.children, this.trailing, this.color});
  final String? title;
  final Widget? trailing;
  final List<Widget> children;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    // Material (not a coloured Container) so ListTiles and ink inside paint
    // correctly.
    return Material(
      color: color ?? c.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(JsRadius.xl), side: BorderSide(color: c.border)),
      clipBehavior: Clip.antiAlias,
      child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (title != null) ...[
          Row(children: [
            Expanded(child: JsLabel(title!, role: JsText.title)),
            if (trailing != null) trailing!,
          ]),
          const SizedBox(height: 12),
        ],
        ...children,
      ]),
      ),
    );
  }
}

/// Label · value row.
class KeyValueRow extends StatelessWidget {
  const KeyValueRow(this.label, this.value, {super.key, this.bold = false, this.valueWidget});
  final String label;
  final String value;
  final bool bold;
  final Widget? valueWidget;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Text(label,
              style: JsType.of(context, bold ? JsText.labelL : JsText.bodyM, color: bold ? c.textPrimary : c.textSecondary)),
        ),
        const SizedBox(width: 12),
        // A long value wraps next to its label instead of squeezing it.
        if (valueWidget != null)
          ConstrainedBox(constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width / 2), child: valueWidget!)
        else if (value.length > 16)
          Expanded(flex: 3, child: Text(value, textAlign: TextAlign.end, style: JsType.of(context, bold ? JsText.title : JsText.labelL)))
        else
          Text(value, style: JsType.of(context, bold ? JsText.title : JsText.labelL)),
      ]),
    );
  }
}

/// Price breakdown card used by both booking models.
class PriceBreakdown extends StatelessWidget {
  const PriceBreakdown(this.quote, {super.key, this.config});
  final PriceQuote quote;
  final BookingConfig? config;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return SectionCard(
      title: context.tr('Price breakdown', 'تفاصيل السعر'),
      children: [
        for (final l in quote.lines)
          KeyValueRow(
            context.tr(l.labelEn, l.labelAr),
            '',
            valueWidget: l.amount == null
                ? ConfigTag(context.tr('Set by provider', 'يحدّده المزوّد'))
                : Wrap(spacing: 6, alignment: WrapAlignment.end, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    if (l.note == 'unit_tbc') ConfigTag(context.tr('Unit TBC', 'الوحدة قيد التحديد')),
                    Text(jod(context, l.amount!), style: JsType.of(context, JsText.labelL)),
                  ]),
          ),
        Divider(color: c.border, height: 20),
        KeyValueRow(
          quote.isComplete ? context.tr('Total', 'الإجمالي') : context.tr('Total so far', 'الإجمالي حتى الآن'),
          quote.isComplete ? jod(context, quote.total) : context.tr('from ${jod(context, quote.total)}', 'من ${jod(context, quote.total)}'),
          bold: true,
        ),
        if (!quote.isComplete)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              context.tr(
                'Some prices are set by the provider or still being decided. You will see the final amount before anything is charged.',
                'بعض الأسعار يحدّدها المزوّد أو ما زالت قيد التحديد. سترى المبلغ النهائي قبل أي دفع.',
              ),
              style: JsType.of(context, JsText.bodyS, color: c.textSecondary),
            ),
          ),
      ],
    );
  }
}

/// Toggle row for an optional service (Figma "V3/Service Option").
class ServiceOptionTile extends StatelessWidget {
  const ServiceOptionTile({super.key, required this.service, required this.selected, required this.onChanged});
  final OptionalService service;
  final bool selected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final price = service.price;
    return Material(
      color: selected ? c.oliveTint : c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(JsRadius.xl),
        side: BorderSide(color: selected ? c.primary : c.border, width: selected ? 1.5 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(JsRadius.xl),
        onTap: () => onChanged(!selected),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Icon(service.kind == ServiceKind.food ? Icons.restaurant_outlined : Icons.directions_car_outlined, color: c.textBrand),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(context.tr(service.titleEn, service.titleAr), style: JsType.of(context, JsText.labelL)),
                if (service.detailEn.isNotEmpty)
                  Text(context.tr(service.detailEn, service.detailAr),
                      style: JsType.of(context, JsText.bodyS, color: c.textSecondary)),
                const SizedBox(height: 6),
                price == null
                    ? ConfigTag(context.tr('Price set by provider', 'السعر يحدّده المزوّد'))
                    : Text(
                        service.perPerson
                            ? context.tr('${jod(context, price)} per person', '${jod(context, price)} للشخص')
                            : jod(context, price),
                        style: JsType.of(context, JsText.labelM, color: c.textBrand)),
              ]),
            ),
            Checkbox(value: selected, onChanged: (v) => onChanged(v ?? false)),
          ]),
        ),
      ),
    );
  }
}

/// Banner explaining that something was only saved on this device.
class DeviceOnlyBanner extends StatelessWidget {
  const DeviceOnlyBanner({super.key, required this.en, required this.ar});
  final String en, ar;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.warningBg,
        borderRadius: BorderRadius.circular(JsRadius.lg),
        border: Border.all(color: c.borderBrass),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.info_outline, size: 18, color: c.warning),
        const SizedBox(width: 8),
        Expanded(child: Text(context.tr(en, ar), style: JsType.of(context, JsText.bodyS, color: c.textPrimary))),
      ]),
    );
  }
}

/// Step header "STEP 2 OF 4" with a segmented bar (Figma "V3/Steps").
class StepHeader extends StatelessWidget {
  const StepHeader({super.key, required this.step, required this.count, required this.title});
  final int step, count;
  final String title;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        for (var i = 1; i <= count; i++) ...[
          Expanded(
            child: Container(
              height: 4,
              decoration: BoxDecoration(
                color: i <= step ? c.primary : c.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          if (i < count) const SizedBox(width: 4),
        ],
      ]),
      const SizedBox(height: 10),
      Text(context.tr('STEP $step OF $count', 'الخطوة $step من $count'),
          style: JsType.of(context, JsText.caps, color: c.textAccent)),
      const SizedBox(height: 2),
      JsLabel(title, role: JsText.h2),
    ]);
  }
}

/// Small +/- stepper.
class CountStepper extends StatelessWidget {
  const CountStepper({super.key, required this.value, required this.min, required this.max, required this.onChanged});
  final int value, min, max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    Widget btn(IconData i, bool enabled, int next, String label) => IconButton.outlined(
          tooltip: label,
          onPressed: enabled ? () => onChanged(next) : null,
          icon: Icon(i, size: 18),
          style: IconButton.styleFrom(side: BorderSide(color: c.border)),
        );
    return Row(mainAxisSize: MainAxisSize.min, children: [
      btn(Icons.remove, value > min, value - 1, context.tr('Fewer', 'أقل')),
      SizedBox(
        width: 40,
        child: Text('$value', textAlign: TextAlign.center, style: JsType.of(context, JsText.title)),
      ),
      btn(Icons.add, value < max, value + 1, context.tr('More', 'أكثر')),
    ]);
  }
}

/// Error / empty / loading block used by list screens.
class StateMessage extends StatelessWidget {
  const StateMessage({super.key, required this.icon, required this.title, this.body, this.action, this.onAction});
  final IconData icon;
  final String title;
  final String? body;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      child: Column(children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(color: c.oliveTint, shape: BoxShape.circle),
          child: Icon(icon, color: c.textBrand, size: 28),
        ),
        const SizedBox(height: 14),
        JsLabel(title, role: JsText.h3, align: TextAlign.center),
        if (body != null) ...[
          const SizedBox(height: 6),
          JsLabel(body!, role: JsText.bodyM, color: c.textSecondary, align: TextAlign.center),
        ],
        if (action != null) ...[
          const SizedBox(height: 16),
          OutlinedButton(onPressed: onAction, child: Text(action!)),
        ],
      ]),
    );
  }
}

/// How a booking is paid.
String paymentText(BuildContext context, Booking b) => b.payment == PaymentStatus.paid
    ? (b.testCard == null ? context.tr('Paid', 'مدفوع') : '${context.tr('Paid, test', 'مدفوع، تجريبي')} · ${cardLabel(context, b.testCard!)}')
    : b.source == BookingSource.demo && (b.awaitsPayment || b.status == BookingStatus.awaitingGuide)
        ? context.tr('Not paid yet', 'لسا ما اندفع')
        : context.tr('Not taken in the app', 'لا يتم داخل التطبيق');
