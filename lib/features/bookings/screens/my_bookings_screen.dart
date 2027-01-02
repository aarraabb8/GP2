import 'package:flutter/material.dart';

import '../../../core/demo/demo_clock.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/backend_state.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../payments/test_payment_screen.dart';
import '../../planner/demo_listing_text.dart';
import '../data/booking_remote.dart';
import '../data/booking_store.dart';
import '../data/booking_support.dart';
import '../models/booking.dart';
import '../models/cancellation_policy.dart';
import '../models/group_trip.dart';
import '../../emergency/trip_safety.dart';
import '../widgets/booking_widgets.dart';
import '../widgets/check_in_code_card.dart';
import 'booking_messages_screens.dart';
import 'booking_support_screens.dart';
import 'group_trips_screen.dart';
import 'private_guide_screen.dart';
import 'trip_day_screens.dart';
import '../../map/data/trip_route.dart';
import '../../map/widgets/trip_map_card.dart';

enum _Tab { upcoming, pending, completed, cancelled }

/// Which list a booking belongs to. Shared by My bookings and the Trips hub.
enum BookingBucket { upcoming, pending, completed, cancelled }

BookingBucket bookingBucket(Booking b, DateTime now) {
  final cancel = b.cancellation;
  if (cancel != null && cancel.status != CancellationStatus.rejected) return BookingBucket.cancelled;
  if (b.status == BookingStatus.cancelled || b.status == BookingStatus.declined) return BookingBucket.cancelled;
  if (b.isExpiredUnconfirmed(now)) return BookingBucket.cancelled;
  if (b.status == BookingStatus.completed || b.start.isBefore(now)) return BookingBucket.completed;
  if (b.status == BookingStatus.confirmed) return BookingBucket.upcoming;
  return BookingBucket.pending;
}

/// My bookings (Figma page 19, B1): Upcoming · Pending · Completed ·
/// Cancelled, for both booking models.
class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key, this.store, this.initialTab = 0});
  final BookingStore? store;

  /// 0 Upcoming · 1 Pending · 2 Completed · 3 Cancelled.
  final int initialTab;

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  late final store = widget.store ?? BookingStore.instance;

  @override
  void initState() {
    super.initState();
    store.reload();
  }

  _Tab _tabOf(Booking b, DateTime now) => _Tab.values[bookingBucket(b, now).index];

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final labels = [
      context.tr('Upcoming', 'القادمة'),
      context.tr('Pending', 'قيد الانتظار'),
      context.tr('Completed', 'المكتملة'),
      context.tr('Cancelled', 'الملغاة'),
    ];
    return DefaultTabController(
      length: 4,
      initialIndex: widget.initialTab,
      child: Scaffold(
        backgroundColor: c.canvas,
        appBar: JsTopBar(title: context.tr('My bookings', 'حجوزاتي')),
        body: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final now = store.now();
            final all = store.bookings;
            return Column(children: [
              TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                labelStyle: JsType.of(context, JsText.labelL),
                labelColor: c.textPrimary,
                unselectedLabelColor: c.textSecondary,
                indicatorColor: c.primary,
                tabs: [
                  for (final t in _Tab.values)
                    Tab(text: '${labels[t.index]} (${all.where((b) => _tabOf(b, now) == t).length})'),
                ],
              ),
              Expanded(
                child: store.loading && all.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : TabBarView(children: [
                        for (final t in _Tab.values) _list(context, all.where((b) => _tabOf(b, now) == t).toList(), t),
                      ]),
              ),
            ]);
          },
        ),
      ),
    );
  }

  Widget _list(BuildContext context, List<Booking> items, _Tab tab) {
    if (items.isEmpty) {
      return ListView(children: [
        StateMessage(
          icon: Icons.luggage_outlined,
          title: context.tr('Nothing here yet', 'لا شيء هنا بعد'),
          body: tab == _Tab.upcoming
              ? context.tr('Join a group trip or book a private guide.', 'انضم إلى رحلة جماعية أو احجز مرشدًا خاصًا.')
              : null,
          action: tab == _Tab.upcoming ? context.tr('Browse group trips', 'تصفّح الرحلات الجماعية') : null,
          onAction: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const GroupTripsScreen())),
        ),
        if (tab == _Tab.upcoming)
          Center(
            child: TextButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const PrivateGuideScreen())),
              child: Text(context.tr('Book a private guide', 'احجز مرشدًا خاصًا')),
            ),
          ),
      ]);
    }
    return RefreshIndicator(
      onRefresh: store.refreshFromServer,
      child: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) => BookingTile(
          booking: items[i],
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => BookingDetailScreen(bookingId: items[i].id, store: store)),
          ),
        ),
      ),
    );
  }
}

/// Figma "V3/Booking Item".
class BookingTile extends StatelessWidget {
  const BookingTile({super.key, required this.booking, required this.onTap});
  final Booking booking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final b = booking;
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(JsRadius.xl), side: BorderSide(color: c.border)),
      child: InkWell(
        borderRadius: BorderRadius.circular(JsRadius.xl),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: c.oliveTint, borderRadius: BorderRadius.circular(JsRadius.lg)),
              child: Icon(b.model == BookingModel.groupTrip ? Icons.groups_outlined : Icons.person_pin_circle_outlined,
                  color: c.textBrand),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(context.tr(b.titleEn, b.titleAr), maxLines: 1, overflow: TextOverflow.ellipsis, style: JsType.of(context, JsText.labelL)),
                Text('${tripDate(context, b.start)} · ${listingText(context, b.guideName)}',
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: JsType.of(context, JsText.bodyS, color: c.textSecondary)),
                const SizedBox(height: 6),
                Wrap(spacing: 6, runSpacing: 4, children: [
                  b.isExpiredUnconfirmed(DemoClock.now())
                      ? StatusPill(context.tr('Expired · never confirmed', 'انتهى · لم يُؤكَّد'), tone: PillTone.neutral)
                      : bookingPill(context, b),
                  if (b.source == BookingSource.device) StatusPill(context.tr('On this device', 'على هذا الجهاز'), icon: Icons.phone_android),
                ]),
              ]),
            ),
            JsForwardIconHelper.icon(context),
          ]),
        ),
      ),
    );
  }
}

/// Chevron that follows the reading direction.
abstract final class JsForwardIconHelper {
  static Widget icon(BuildContext context) =>
      Icon(Icons.chevron_right, color: context.js.textSecondary);
}

/// Booking details (Figma B2/B3) with status timeline and cancel entry.
class BookingDetailScreen extends StatelessWidget {
  const BookingDetailScreen({super.key, required this.bookingId, required this.store});
  final String bookingId;
  final BookingStore store;

  Future<void> _pay(BuildContext context, Booking b) async {
    final card = await openTestPayment(
      context,
      title: context.tr(b.titleEn, b.titleAr),
      lines: [(context.tr('Guide and services', 'المرشد والخدمات'), b.amount)],
      note: demoRefundText(context),
    );
    if (card != null) await store.demoPay(b.id, card);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final b = store.byId(bookingId);
        if (b == null) {
          return Scaffold(
            appBar: JsTopBar(title: context.tr('Booking', 'الحجز')),
            body: StateMessage(icon: Icons.search_off, title: context.tr('Booking not found', 'الحجز غير موجود')),
          );
        }
        final canCancel = b.canRequestCancellation(store.now());
        return Scaffold(
          backgroundColor: c.canvas,
          appBar: JsTopBar(title: context.tr('Booking details', 'تفاصيل الحجز')),
          body: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 32), children: [
            Wrap(spacing: 6, runSpacing: 6, children: [
              StatusPill(
                b.model == BookingModel.groupTrip
                    ? context.tr('Organized group trip', 'رحلة جماعية منظَّمة')
                    : context.tr('Private guide', 'مرشد خاص'),
                tone: PillTone.brand,
              ),
              bookingPill(context, b),
            ]),
            const SizedBox(height: 8),
            JsLabel(context.tr(b.titleEn, b.titleAr), role: JsText.h2),
            const SizedBox(height: 12),
            TripDayNotice(booking: b, store: store),
            if (b.source == BookingSource.server && b.isOn) CheckInCodeCard(key: ValueKey('code-${b.id}'), booking: b),
            if (b.source != BookingSource.device && b.isOn && store.now().isBefore(b.start.add(const Duration(hours: 24)))) ...[
              _Safety(key: ValueKey('safety-${b.id}'), booking: b, store: store),
              const SizedBox(height: 12),
            ],
            if (b.source == BookingSource.server && b.status == BookingStatus.declined && b.cancellation == null) ...[
              JsNotice(
                tone: JsTone.neutral,
                icon: Icons.event_busy_outlined,
                title: context.tr('The guide could not take this booking', 'لم يتمكن المرشد من قبول هذا الحجز'),
                text: '${b.declineReason == null || b.declineReason!.isEmpty ? '' : '${bidi(b.declineReason!)}\n'}${context.tr('Nothing was charged. You can ask another guide.', 'لم يُدفع أي مبلغ. يمكنك طلب مرشد آخر.')}',
              ),
              const SizedBox(height: 12),
            ],
            if (b.source == BookingSource.demo && b.status == BookingStatus.declined && b.cancellation == null) ...[
              JsNotice(
                tone: JsTone.neutral,
                icon: Icons.event_busy_outlined,
                title: context.tr('The guide could not take this booking', 'المرشد ما قدر ياخذ الحجز'),
                text: '${b.declineReason == null || b.declineReason!.isEmpty ? '' : '${bidi(b.declineReason!)}\n'}${context.tr('Nothing was charged.', 'ما اندفع إشي.')}',
              ),
              const SizedBox(height: 12),
            ],
            if (b.source == BookingSource.device) ...[
              const DeviceOnlyBanner(
                en: 'Saved on this device only. It has not been sent to JordanSide or the guide yet.',
                ar: 'محفوظ على هذا الجهاز فقط. لم يُرسل بعد إلى JordanSide أو المرشد.',
              ),
              const SizedBox(height: 12),
            ],
            if (b.isUpcoming && !b.isExpiredUnconfirmed(store.now())) ...[
              TripMapCard(
                tripId: 'booking:${b.id}',
                title: listingText(context, context.tr(b.titleEn, b.titleAr)),
                route: (towns) => TripRoute.ofBooking(b, towns: towns),
              ),
              const SizedBox(height: 12),
            ],
            SectionCard(children: [
              KeyValueRow(context.tr('When', 'الموعد'), tripDate(context, b.start)),
              KeyValueRow(context.tr('Guide', 'المرشد'), listingText(context, b.guideName)),
              if (b.destinationEn.isNotEmpty)
                KeyValueRow(context.tr('Destination', 'الوجهة'), context.tr(b.destinationEn, b.destinationAr)),
              if (b.tripId != null) _MeetingPoint(key: ValueKey(b.tripId), booking: b, store: store),
              KeyValueRow(
                b.model == BookingModel.groupTrip ? context.tr('Seats', 'المقاعد') : context.tr('Participants', 'المشاركون'),
                '${b.participants}',
              ),
              for (final s in b.services)
                KeyValueRow(
                    s.perPerson && s.price != null && b.participants > 1
                        ? context.tr('${s.titleEn} · ${b.participants} × ${jod(context, s.price!)}', '${s.titleAr} · ${b.participants} × ${jod(context, s.price!)}')
                        : context.tr(s.titleEn, s.titleAr),
                    s.price == null
                        ? context.tr('Price set by provider', 'السعر يحدّده المزوّد')
                        : jod(context, s.perPerson ? s.price! * b.participants : s.price!)),
              Divider(color: c.border),
              KeyValueRow(
                context.tr('Booking amount', 'قيمة الحجز'),
                b.amountComplete ? jod(context, b.amount) : context.tr('from ${jod(context, b.amount)}', 'من ${jod(context, b.amount)}'),
                bold: true,
              ),
              KeyValueRow(context.tr('Payment', 'الدفع'), paymentText(context, b)),
            ]),
            if (b.awaitsPayment && !b.isExpiredUnconfirmed(store.now())) ...[
              const SizedBox(height: 12),
              JsNotice(
                tone: JsTone.success,
                icon: Icons.check_circle_outline,
                title: context.tr('${listingText(context, b.guideName)} accepted your request', '${listingText(context, b.guideName)} قبل طلبك'),
                text: context.tr('Pay to confirm it.', 'ادفع ليتأكد الحجز.'),
              ),
              const SizedBox(height: 10),
              FilledButton(onPressed: () => _pay(context, b), child: Text(context.tr('Pay ${jod(context, b.amount)}', 'ادفع ${jod(context, b.amount)}'))),
            ],
            if (b.cancellation == null && store.demoFoodChanged(b)) ...[
              const SizedBox(height: 12),
              JsNotice(
                tone: JsTone.warning,
                icon: Icons.no_food_outlined,
                title: context.tr('The food on this trip changed', 'الأكل بهالرحلة تغيّر'),
                text: context.tr('The cook cannot make it. You can cancel now and get all of it back.', 'الطبّاخة ما بتقدر تعمله. بتقدر تلغي هلأ وبترجعلك كل المصاري.'),
              ),
            ],
            if (b.cancellation != null) ...[
              const SizedBox(height: 12),
              RefundTimeline(booking: b),
            ],
            const SizedBox(height: 16),
            if (b.source == BookingSource.server) ConversationLinks(key: ValueKey('messages-${b.id}-${b.status.name}'), bookingId: b.id),
            if (BookingHelpDesk.support case final support? when b.source != BookingSource.device)
              BookingAftercare(key: ValueKey('${b.id}-${b.status.name}'), booking: b, support: support, now: store.now()),
            if (canCancel)
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: c.danger, side: BorderSide(color: c.danger)),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(builder: (_) => CancelBookingScreen(booking: b, store: store)),
                ),
                icon: const Icon(Icons.event_busy_outlined),
                label: Text(context.tr('Cancel booking', 'إلغاء الحجز')),
              ),
          ]),
        );
      },
    );
  }
}

/// Where to meet, read from the trip itself so a change by the guide shows.
class _MeetingPoint extends StatefulWidget {
  const _MeetingPoint({super.key, required this.booking, required this.store});
  final Booking booking;
  final BookingStore store;

  @override
  State<_MeetingPoint> createState() => _MeetingPointState();
}

class _MeetingPointState extends State<_MeetingPoint> {
  late final _trip = widget.store.tripOf(widget.booking);

  @override
  Widget build(BuildContext context) => FutureBuilder<GroupTrip?>(
        future: _trip,
        builder: (context, snap) {
          final t = snap.data;
          final place = t == null ? '' : context.tr(t.meetingPointEn, t.meetingPointAr);
          return place.isEmpty
              ? const SizedBox.shrink()
              : KeyValueRow(context.tr('Meeting point', 'نقطة اللقاء'), listingText(context, place));
        },
      );
}

/// The safety button, with the meeting point once it is known.
class _Safety extends StatefulWidget {
  const _Safety({super.key, required this.booking, required this.store});
  final Booking booking;
  final BookingStore store;

  @override
  State<_Safety> createState() => _SafetyState();
}

class _SafetyState extends State<_Safety> {
  late final _trip = widget.booking.tripId == null ? Future<GroupTrip?>.value() : widget.store.tripOf(widget.booking);

  @override
  Widget build(BuildContext context) => FutureBuilder<GroupTrip?>(
        future: _trip,
        builder: (context, snap) {
          final b = widget.booking, t = snap.data;
          return TripSafetyButton(
            trip: TripToShare(
              title: listingText(context, context.tr(b.titleEn, b.titleAr)),
              when: tripDate(context, b.start),
              withWhom: listingText(context, b.guideName),
              place: t == null ? '' : listingText(context, context.tr(t.meetingPointEn, t.meetingPointAr)),
            ),
          );
        },
      );
}

/// Cancellation and refund status (Figma R1–R4).
class RefundTimeline extends StatelessWidget {
  const RefundTimeline({super.key, required this.booking});
  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final r = booking.cancellation!;
    final paid = booking.payment == PaymentStatus.paid;
    final s = r.status;
    final steps = <(String, String?, _StepState)>[
      if (booking.cancelledForGood)
        (context.tr('Booking cancelled', 'أُلغي الحجز'), tripDate(context, r.requestedAt), _StepState.done)
      else
        (context.tr('Cancellation requested', 'طُلب الإلغاء'), tripDate(context, r.requestedAt), _StepState.done),
      if (booking.cancelledForGood)
        ...const []
      else if (r.decisionNote == 'device_only')
        (
          context.tr('Cancelled on this device', 'أُلغي على هذا الجهاز'),
          context.tr('It was never sent, so nothing needed approval.', 'لم يُرسل أصلًا، لذا لا يحتاج إلى موافقة.'),
          _StepState.done,
        )
      else if (s == CancellationStatus.rejected)
        (context.tr('Cancellation rejected', 'رُفض الإلغاء'), r.decisionNote, _StepState.failed)
      else ...[
        (
          context.tr('Cancellation approved', 'تمت الموافقة على الإلغاء'),
          null,
          s == CancellationStatus.requested ? _StepState.current : _StepState.done,
        ),
        if (paid && (r.refund?.fils ?? 1) > 0) ...[
          (
            context.tr('Refund processing', 'الاسترداد قيد المعالجة'),
            null,
            switch (s) {
              CancellationStatus.requested => _StepState.upcoming,
              CancellationStatus.approved || CancellationStatus.refundProcessing => _StepState.current,
              _ => _StepState.done,
            },
          ),
          (
            context.tr('Refund completed', 'اكتمل الاسترداد'),
            null,
            s == CancellationStatus.refunded ? _StepState.done : _StepState.upcoming,
          ),
        ],
      ],
    ];
    return SectionCard(
      title: context.tr('Cancellation & refund', 'الإلغاء والاسترداد'),
      children: [
        for (final (title, detail, state) in steps)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(
                switch (state) {
                  _StepState.done => Icons.check_circle,
                  _StepState.current => Icons.radio_button_checked,
                  _StepState.upcoming => Icons.radio_button_unchecked,
                  _StepState.failed => Icons.cancel,
                },
                size: 20,
                color: switch (state) {
                  _StepState.done => c.success,
                  _StepState.current => c.warning,
                  _StepState.upcoming => c.textTertiary,
                  _StepState.failed => c.danger,
                },
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: JsType.of(context, JsText.labelL)),
                  if (detail != null) Text(detail, style: JsType.of(context, JsText.bodyS, color: c.textSecondary)),
                ]),
              ),
            ]),
          ),
        Divider(color: c.border, height: 20),
        KeyValueRow(context.tr('Cancellation fee', 'رسوم الإلغاء'),
            r.decisionNote == 'device_only'
                // Never sent, so nothing was charged whatever the policy says.
                ? context.tr('None, never sent', 'لا شيء، لم يُرسَل')
                : r.fee == null ? context.tr('To be confirmed', 'قيد التأكيد') : jod(context, r.fee!)),
        KeyValueRow(context.tr('Refund amount', 'مبلغ الاسترداد'),
            r.decisionNote == 'device_only'
                ? context.tr('None, nothing was paid', 'لا شيء، لم يُدفع أي مبلغ')
                : r.refund == null ? context.tr('To be confirmed', 'قيد التأكيد') : jod(context, r.refund!),
            bold: true),
        if (!paid)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              context.tr('No money was charged in the app, so there is nothing to send back. Settle any amount paid directly with the guide.',
                  'لم يُخصم أي مبلغ داخل التطبيق، لذا لا يوجد ما يُعاد. سوِّ أي مبلغ دُفع مباشرةً مع المرشد.'),
              style: JsType.of(context, JsText.bodyS, color: c.textSecondary),
            ),
          ),
      ],
    );
  }
}

enum _StepState { done, current, upcoming, failed }

/// Cancellation policy, refund breakdown and confirmation (Figma C1–C4).
class CancelBookingScreen extends StatefulWidget {
  const CancelBookingScreen({super.key, required this.booking, required this.store});
  final Booking booking;
  final BookingStore store;

  @override
  State<CancelBookingScreen> createState() => _CancelBookingScreenState();
}

class _CancelBookingScreenState extends State<CancelBookingScreen> {
  static const _reasonsEn = ['Change of plans', 'Booked by mistake', 'Health or safety', 'Weather', 'Other'];
  static const _reasonsAr = ['تغيّرت خططي', 'حجزت بالخطأ', 'سبب صحي أو أمني', 'الطقس', 'سبب آخر'];
  int? reason;
  bool busy = false;

  Future<void> _confirm(RefundEstimate est) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(ctx.tr('Cancel this booking?', 'إلغاء هذا الحجز؟')),
        content: Text(widget.booking.source == BookingSource.device
            // Never sent to anyone and nothing paid: nothing is charged.
            ? ctx.tr('This request was never sent and nothing was paid, so nothing is charged. It is marked as cancelled on this device. This cannot be undone.',
                'لم يُرسَل هذا الطلب ولم يُدفع شيء، لذا لا تُفرض أي رسوم. سيُعلَّم كملغى على هذا الجهاز. لا يمكن التراجع.')
            : est.isKnown
            ? ctx.tr('Fee ${jod(ctx, est.fee!)} · refund ${jod(ctx, est.refund!)}. This cannot be undone.',
                'الرسوم ${jod(ctx, est.fee!)} · الاسترداد ${jod(ctx, est.refund!)}. لا يمكن التراجع.')
            : ctx.tr('JordanSide will confirm the fee and refund before anything is final.',
                'ستؤكد JordanSide الرسوم والاسترداد قبل أن يصبح أي شيء نهائيًا.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('Keep booking', 'الإبقاء على الحجز'))),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: ctx.js.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ctx.tr('Cancel booking', 'إلغاء الحجز')),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => busy = true);
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final tooLate = context.tr('This booking can no longer be cancelled in the app.', 'لم يعد بالإمكان إلغاء هذا الحجز من التطبيق.');
    final offline = context.tr('Can’t reach JordanSide. The booking was not cancelled. Try again.', 'تعذّر الوصول إلى JordanSide. الحجز ما انلغى. جرّب مرة ثانية.');
    final signIn = context.tr('Sign in again to cancel. The booking was not cancelled.', 'سجّل الدخول مرة ثانية عشان تلغي. الحجز ما انلغى.');
    final unsure = context.tr('No answer from JordanSide, so it is not certain that this was cancelled. Look at the booking before you try again.',
        'ما وصل رد من JordanSide، فمش أكيد إذا انلغى. شوف الحجز قبل ما تجرّب مرة ثانية.');
    final sent = widget.booking.source == BookingSource.server && widget.booking.payment == PaymentStatus.notCollected
        ? context.tr('Booking cancelled', 'أُلغي الحجز')
        : context.tr('Cancellation requested', 'تم طلب الإلغاء');
    try {
      await widget.store.requestCancellation(widget.booking, reason: reason == null ? null : _reasonsEn[reason!]);
      messenger.showSnackBar(SnackBar(content: Text(sent)));
      nav.pop();
    } on BookingRejected {
      if (mounted) messenger.showSnackBar(jsMessage(context, tooLate));
    } on BookingBackendUnavailable catch (e) {
      // The booking is as it was, or nobody knows yet. Never say that it is too
      // late when only the connection failed.
      if (mounted) messenger.showSnackBar(jsMessage(context, e.reason == 'timeout' ? unsure : e.reason == 'signed_out' ? signIn : offline));
    } on Object catch (e) {
      if (mounted) messenger.showSnackBar(jsMessage(context, backendMessage(context, e)));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final b = widget.booking;
    final policy = widget.store.config.cancellationPolicy;
    final est = widget.store.refundFor(b);
    final free = b.source == BookingSource.demo && b.payment != PaymentStatus.paid;
    final hours = b.start.difference(widget.store.now()).inHours;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Cancel booking', 'إلغاء الحجز')),
      bottomNavigationBar: JsCtaBar(children: [
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: c.danger),
          onPressed: busy ? null : () => _confirm(est),
          child: busy
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(est.isKnown ? context.tr('Cancel booking', 'إلغاء الحجز') : context.tr('Request cancellation', 'طلب الإلغاء')),
        ),
        TextButton(onPressed: () => Navigator.pop(context), child: Text(context.tr('Keep my booking', 'الإبقاء على حجزي'))),
      ]),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), children: [
        JsLabel(context.tr(b.titleEn, b.titleAr), role: JsText.h2),
        Text(
            hours >= 48
                ? context.tr('Starts in ${hours ~/ 24} days', 'تبدأ بعد ${hours ~/ 24} أيام')
                : context.tr('Starts in $hours hours', 'تبدأ بعد $hours ساعة'),
            style: JsType.of(context, JsText.bodyM, color: c.textSecondary)),
        const SizedBox(height: 16),
        SectionCard(
          title: context.tr('Cancellation policy', 'سياسة الإلغاء'),
          trailing: policy.isConfigured ? null : ConfigTag(context.tr('To be configured', 'قيد الإعداد')),
          children: [
            if (!policy.isConfigured)
              Text(
                context.tr('The cancellation fee tiers have not been set yet. Your request goes to JordanSide, who confirm the fee and any refund.',
                    'لم تُحدَّد شرائح رسوم الإلغاء بعد. يُرسَل طلبك إلى JordanSide لتأكيد الرسوم وأي استرداد.'),
                style: JsType.of(context, JsText.bodyM, color: c.textSecondary),
              )
            else
              for (final t in ([...policy.tiers]..sort((a, b) => b.minHoursBefore.compareTo(a.minHoursBefore))))
                KeyValueRow(
                  context.tr('${t.minHoursBefore}+ hours before', 'قبل ${t.minHoursBefore} ساعة أو أكثر'),
                  '${t.feePercent}%${t.fixedFee.isZero ? '' : ' + ${jod(context, t.fixedFee)}'}',
                ),
            if (free)
              Text(context.tr('You have not paid, so cancelling is free.', 'لسا ما دفعت، فالإلغاء مجاني.'), style: JsType.of(context, JsText.bodyS, color: c.textSecondary))
            else if (widget.store.demoFoodChanged(b))
              Text(context.tr('The food on this trip changed, so you get all of it back.', 'الأكل بهالرحلة تغيّر، فبترجعلك كل المصاري.'), style: JsType.of(context, JsText.bodyS, color: c.textSecondary)),
          ],
        ),
        const SizedBox(height: 12),
        SectionCard(title: context.tr('Refund calculation', 'حساب الاسترداد'), children: [
          KeyValueRow(
            context.tr('Booking amount', 'قيمة الحجز'),
            b.amountComplete ? jod(context, b.amount) : context.tr('from ${jod(context, b.amount)}', 'من ${jod(context, b.amount)}'),
          ),
          if (!b.amountComplete)
            Text(
              context.tr('Part of the price is set by the provider, so the fee is estimated on the known part only.',
                  'جزء من السعر يحدده المزوّد، لذا تُقدَّر الرسوم على الجزء المعروف فقط.'),
              style: JsType.of(context, JsText.bodyS, color: c.textSecondary),
            ),
          KeyValueRow(context.tr('Cancellation fee', 'رسوم الإلغاء'),
              est.fee == null ? context.tr('To be confirmed', 'قيد التأكيد') : '− ${jod(context, est.fee!)}'),
          Divider(color: c.border),
          KeyValueRow(context.tr('Estimated refund', 'الاسترداد التقديري'),
              est.refund == null ? context.tr('To be confirmed', 'قيد التأكيد') : jod(context, est.refund!),
              bold: true),
          if (b.source == BookingSource.device)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                context.tr('This request was never sent to JordanSide or the guide, so nothing is charged. The fee above only shows what the policy would apply to a sent booking.',
                    'لم يُرسَل هذا الطلب إلى JordanSide أو المرشد، لذا لا تُفرض أي رسوم. الرسوم أعلاه توضّح فقط ما تطبّقه السياسة على حجز مُرسَل.'),
                style: JsType.of(context, JsText.bodyS, color: c.textSecondary),
              ),
            )
          else if (b.payment != PaymentStatus.paid)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                context.tr('No payment was taken in the app, so no money will be sent back by JordanSide.',
                    'لم يتم أي دفع داخل التطبيق، لذا لن تعيد JordanSide أي مبلغ.'),
                style: JsType.of(context, JsText.bodyS, color: c.textSecondary),
              ),
            ),
        ]),
        const SizedBox(height: 16),
        JsSectionHeader(title: context.tr('Reason (optional)', 'السبب (اختياري)')),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (var i = 0; i < _reasonsEn.length; i++)
            ChoiceChip(
              label: Text(context.tr(_reasonsEn[i], _reasonsAr[i])),
              selected: reason == i,
              onSelected: (v) => setState(() => reason = v ? i : null),
            ),
        ]),
      ]),
    );
  }
}
