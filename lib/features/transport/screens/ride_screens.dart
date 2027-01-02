import 'package:flutter/material.dart';

import '../../../core/data/live_service.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/day_picker.dart';
import '../../../core/widgets/backend_state.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/not_active.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../bookings/widgets/booking_widgets.dart' show CountStepper, jod;
import '../../emergency/trip_safety.dart';
import '../../food/data/restaurant_catalog.dart' show JordanTown;
import '../../rewards/data/rewards_store.dart';
import '../../rewards/screens/rewards_screens.dart' show CompletedScreen;
import '../../rewards/widgets/reward_widgets.dart' show StateNotice;
import '../data/ride_store.dart';
import '../models/ride.dart';
import 'getting_there_screen.dart';

// Booking a ride (Figma V2 · page 52, X5–X13). With the server functions the
// offers and requests are real and the driver is paid on the day. Without them
// everything is a sample, labelled so, and no request is made.

void _push(BuildContext context, Widget page) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

String _hour(int h) => '${h.toString().padLeft(2, '0')}:00';

String vehicleText(BuildContext context, VehicleKind v, int seats) =>
    context.tr('${v.nameEn}, $seats seats', '${v.nameAr}، ${arCount(seats, one: 'مقعد واحد', two: 'مقعدان', few: 'مقاعد', many: 'مقعدًا')}');

/// "5 hours" / "less than an hour", in both languages.
String hoursText(BuildContext context, int h) => h <= 0
    ? context.tr('Less than an hour', 'أقل من ساعة')
    : context.isRtl
        ? arCount(h, one: 'ساعة', two: 'ساعتين', few: 'ساعات', many: 'ساعة')
        : '$h ${h == 1 ? 'hour' : 'hours'}';

JsBadge rideBadge(BuildContext context, Ride r, DateTime now) => switch (r.status) {
      RideStatus.waiting => r.isExpired(now)
          ? JsBadge(context.tr('Ended, no answer', 'انتهى بدون رد'))
          : JsBadge(context.tr('Waiting', 'بالانتظار'), tone: JsTone.warning),
      RideStatus.confirmed => JsBadge(context.tr('Confirmed', 'مؤكد'), tone: JsTone.success),
      RideStatus.marked => JsBadge(context.tr('Waiting for you to confirm', 'بانتظار تأكيدك'), tone: JsTone.warning),
      RideStatus.completed => JsBadge(context.tr('Completed', 'مكتمل'), tone: JsTone.success),
      RideStatus.declined => JsBadge(context.tr('Declined', 'مرفوض')),
      RideStatus.cancelled => JsBadge(context.tr('Cancelled', 'ملغي')),
      RideStatus.noShow => JsBadge(context.tr('Marked as not attended', 'مسجّل غياب')),
      RideStatus.notDone => JsBadge(context.tr('Did not happen', 'ما صار')),
    };

/// X5: offers between two towns on one date.
class RideOffersScreen extends StatefulWidget {
  const RideOffersScreen({super.key, required this.from, required this.to, required this.date, required this.people});
  final JordanTown from, to;
  final DateTime date;
  final int people;

  @override
  State<RideOffersScreen> createState() => _RideOffersScreenState();
}

class _RideOffersScreenState extends State<RideOffersScreen> {
  late DateTime _date = widget.date;
  final _store = RideStore.instance;

  @override
  void initState() {
    super.initState();
    _store.ensureLoaded();
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(_store.now());
    final d = await pickDay(
      context: context,
      initialDate: _date.isBefore(today) ? today : _date,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (d != null) setState(() => _date = d);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: routeName(context, widget.from, widget.to)),
      body: JsReadableWidth(
        child: ListenableBuilder(
          listenable: _store,
          builder: (context, _) {
            final offers = _store.offersBetween(widget.from, widget.to)..sort((a, b) => a.hour.compareTo(b.hour));
            return ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
              Row(children: [
                Expanded(child: JsLabel('${jsDate(context, _date)} · ${peopleText(context, widget.people)}', color: c.textSecondary)),
                TextButton(onPressed: _pickDate, child: Text(context.tr('Other dates', 'تواريخ ثانية'))),
              ]),
              const SizedBox(height: 8),
              if (!_store.available && _store.phase == ServicePhase.preview) const NotActiveStrip(),
              if (!_store.live && _store.shown.isNotEmpty) ...[
                JsNotice(
                  title: context.tr('Sample providers', 'مزوّدون تجريبيون'),
                  text: context.tr('These are not real companies or prices.', 'هاي مش شركات ولا أسعار حقيقية.'),
                ),
                const SizedBox(height: 12),
              ],
              ServiceLoadState(store: _store, retry: _store.ensureLoaded),
              if (offers.isEmpty && (_store.available || _store.shown.isNotEmpty))
                StateNotice(
                  icon: Icons.directions_car_outlined,
                  title: context.tr('No rides on this route yet', 'لسا ما في مشاوير على هالطريق'),
                  text: context.tr('Compare the other ways to get there.', 'قارن طرق الوصول الثانية.'),
                ),
              if (offers.isEmpty && !_store.available && _store.shown.isNotEmpty) ...[
                JsSectionHeader(title: context.tr('Samples on other routes', 'أمثلة على طرق ثانية')),
                const SizedBox(height: 8),
                for (final o in _store.shown)
                  if (o.state == OfferState.on && o.takenSeats < o.seats) ...[
                    JsLabel(routeName(context, o.from, o.to), role: JsText.labelL, color: c.textSecondary),
                    const SizedBox(height: 6),
                    _OfferCard(offer: o, date: _date, people: widget.people),
                    const SizedBox(height: 12),
                  ],
              ],
              for (final o in offers) Padding(padding: const EdgeInsets.only(bottom: 10), child: _OfferCard(offer: o, date: _date, people: widget.people)),
            ]);
          },
        ),
      ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.offer, required this.date, required this.people});
  final RideOffer offer;
  final DateTime date;
  final int people;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final o = offer;
    final left = RideStore.instance.seatsLeft(o, date);
    return JsCard(
      onTap: left == 0 ? null : () => _push(context, RideOfferScreen(offerId: o.id, date: date, people: people)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            JsLabel(context.tr(o.providerEn, o.providerAr), role: JsText.title),
            JsLabel('${_hour(o.hour)} · ${vehicleText(context, o.vehicle, o.seats)}', role: JsText.bodyS, color: c.textSecondary),
            JsLabel(context.tr(o.pickupEn, o.pickupAr), role: JsText.bodyS, color: c.textSecondary),
            const SizedBox(height: 6),
            left == 0
                ? JsBadge(context.tr('Full on this date', 'ممتلئ بهذا التاريخ'))
                : left < people
                    ? JsBadge(context.tr('Not enough seats for $people', 'ما بتكفي ${peopleText(context, people)}'), tone: JsTone.warning)
                    : o.perPerson
                        ? JsBadge(context.tr('$left of ${o.seats} seats left', 'باقي $left من ${o.seats} مقعد'), tone: JsTone.success)
                        : JsBadge(context.tr('Fits ${peopleText(context, people)}', 'بتكفي ${peopleText(context, people)}'), tone: JsTone.success),
          ]),
        ),
        const SizedBox(width: 8),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          JsLabel(jod(context, o.price), role: JsText.labelL, color: left == 0 ? c.textTertiary : c.textAccent),
          JsLabel(o.perPerson ? context.tr('Per person', 'للشخص') : context.tr('For the car', 'للسيارة'), role: JsText.bodyS, color: c.textTertiary),
        ]),
      ]),
    );
  }
}

/// X6 / X7: ride detail with the request form.
class RideOfferScreen extends StatefulWidget {
  const RideOfferScreen({super.key, required this.offerId, required this.date, required this.people});
  final String offerId;
  final DateTime date;
  final int people;

  @override
  State<RideOfferScreen> createState() => _RideOfferScreenState();
}

class _RideOfferScreenState extends State<RideOfferScreen> {
  final _store = RideStore.instance;
  final _pickup = TextEditingController();
  final _notes = TextEditingController();
  final _phone = TextEditingController();
  late int _people = widget.people;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _pickup.dispose();
    _notes.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _send(RideOffer o) async {
    if (!o.perPerson && _pickup.text.trim().isEmpty) {
      setState(() => _error = context.tr('Write where the driver should pick you up.', 'اكتب من وين ياخذك السائق.'));
      return;
    }
    if (!_store.available) {
      setState(() => _error = null);
      return showNotActive(context,
          text: context.tr('Booking a ride does not work yet. No request was sent and nothing was booked.', 'حجز المشاوير لسا ما بيشتغل. ما انبعث أي طلب وما انحجز إشي.'));
    }
    if (_store.live && !phoneLooksRight(_phone.text)) {
      setState(() => _error = context.tr('Check the phone number.', 'تأكد من رقم التلفون.'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    RideIssue? issue;
    Ride? ride;
    try {
      (issue, ride) = await _store.request(
        offer: o,
        date: widget.date,
        people: _people,
        pickup: o.perPerson ? context.tr(o.pickupEn, o.pickupAr) : _pickup.text,
        phone: _phone.text,
        notes: _notes.text,
      );
    } catch (e) {
      if (!mounted) return;
      return setState(() {
        _busy = false;
        _error = backendMessage(context, e);
      });
    }
    if (!mounted) return;
    if (ride != null) {
      await Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => RideStatusScreen(rideId: ride!.id)));
      return;
    }
    setState(() {
      _busy = false;
      _error = switch (issue) {
        RideIssue.notEnoughSeats => context.tr('There are not enough seats now.', 'ما ضل مقاعد كافية.'),
        RideIssue.dateNotAvailable => context.tr('This departure has passed. Choose another date.', 'هالموعد فات. اختر تاريخ ثاني.'),
        _ => context.tr('This is not available now.', 'هالإشي مش متاح هلأ.'),
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final o = _store.offer(widget.offerId);
        if (o == null) {
          return Scaffold(appBar: JsTopBar(title: context.tr('Ride detail', 'تفاصيل المشوار')), body: const SizedBox.shrink());
        }
        final left = _store.seatsLeft(o, widget.date);
        final tooMany = _people > left;
        final guest = _store.live && !_store.signedIn;
        return Scaffold(
          backgroundColor: c.canvas,
          appBar: JsTopBar(title: context.tr('Ride detail', 'تفاصيل المشوار')),
          bottomNavigationBar: JsCtaBar(children: [
            FilledButton(
              onPressed: _busy || tooMany || guest ? null : () => _send(o),
              child: Text(context.tr('Send request · ${jod(context, o.totalFor(_people))}', 'ابعث الطلب · ${jod(context, o.totalFor(_people))}')),
            ),
          ]),
          body: JsReadableWidth(
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
              if (!_store.available) const NotActiveStrip(),
              if (guest) ...[const SignInToUse(), const SizedBox(height: 14)],
              JsLabel(routeName(context, o.from, o.to), role: JsText.h2),
              JsLabel(
                o.sample && _store.live
                    ? bidi(context.tr(o.providerEn, o.providerAr))
                    : o.sample
                    ? context.tr('${o.providerEn} · sample provider', '${o.providerAr} · مزوّد تجريبي')
                    : context.tr('${o.providerEn} · checked by JordanSide', '${bidi(o.providerAr)} · JordanSide راجع أوراقه'),
                color: c.textSecondary,
              ),
              const SizedBox(height: 14),
              JsCard(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(children: [
                  JsKeyValue(context.tr('Date and time', 'التاريخ والوقت'), '${jsDate(context, widget.date)} · ${_hour(o.hour)}'),
                  JsKeyValue(context.tr('Vehicle', 'المركبة'), vehicleText(context, o.vehicle, o.seats)),
                  JsKeyValue(context.tr('Pickup', 'الانطلاق'), context.tr(o.pickupEn, o.pickupAr)),
                  JsKeyValue(context.tr('Drop-off', 'النزول'), townName(context, o.to)),
                  if (o.includesEn.isNotEmpty) JsKeyValue(context.tr('Includes', 'يشمل'), context.tr(o.includesEn, o.includesAr)),
                  JsKeyValue(context.tr('Payment', 'الدفع'), context.tr('To the driver, on the day', 'للسائق يوم المشوار')),
                  JsKeyValue(
                    o.perPerson ? context.tr('Per person', 'للشخص') : context.tr('For the car', 'للسيارة'),
                    jod(context, o.price),
                    divider: false,
                  ),
                ]),
              ),
              const SizedBox(height: 14),
              JsCard(
                child: Row(children: [
                  Expanded(child: JsLabel(context.tr('People', 'عدد الأشخاص'), role: JsText.labelL)),
                  CountStepper(value: _people, min: 1, max: 14, onChanged: (v) => setState(() => _people = v)),
                ]),
              ),
              if (tooMany) ...[
                const SizedBox(height: 8),
                JsNotice(
                  tone: JsTone.warning,
                  icon: Icons.event_seat_outlined,
                  title: left == 0
                      ? context.tr('Full on this date', 'ممتلئ بهذا التاريخ')
                      : context.tr('Only $left seats are free. Choose $left or fewer, or a bigger vehicle.', 'في $left مقاعد بس. اختر $left أو أقل، أو مركبة أكبر.'),
                ),
              ],
              if (!o.perPerson) ...[
                const SizedBox(height: 14),
                TextField(controller: _pickup, maxLength: 120, decoration: InputDecoration(labelText: context.tr('Pickup address', 'عنوان الانطلاق'))),
              ],
              if (_store.live) ...[
                const SizedBox(height: 6),
                PhoneField(controller: _phone, helper: context.tr('The driver sees it only after accepting.', 'السائق بشوفه بس بعد ما يقبل.')),
              ],
              const SizedBox(height: 6),
              TextField(
                controller: _notes,
                maxLength: 200,
                maxLines: 3,
                minLines: 1,
                decoration: InputDecoration(labelText: context.tr('Bags or notes (optional)', 'شنط أو ملاحظات (اختياري)')),
              ),
              if (_error != null) ...[JsNotice(tone: JsTone.danger, icon: Icons.error_outline, title: _error!), const SizedBox(height: 10)],
              JsNotice(
                tone: JsTone.brand,
                title: context.tr('Sent as a request', 'بنبعته كطلب'),
                text: context.tr('The provider answers within 24 hours, and always before the ride leaves. Your seat is confirmed only after they accept.',
                    'المزوّد بردّ خلال 24 ساعة، ودايمًا قبل موعد المشوار. مقعدك بتأكد بس بعد ما يقبل.'),
              ),
            ]),
          ),
        );
      },
    );
  }
}

/// X8–X12: waiting, confirmed, declined, ended.
class RideStatusScreen extends StatelessWidget {
  const RideStatusScreen({super.key, required this.rideId});
  final String rideId;

  Future<void> _cancel(BuildContext context, Ride r) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(ctx.tr('Cancel this ride?', 'بدك تلغي المشوار؟')),
        content: Text(ctx.tr('Nothing was paid, so nothing is charged. The provider is told.', 'ما اندفع إشي، فما بنخصم إشي. وبنخبّر المزوّد.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('Keep it', 'خليه'))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('Cancel ride', 'إلغاء المشوار'))),
        ],
      ),
    );
    if (yes == true && context.mounted) await tryServer(context, () => RideStore.instance.cancel(r.id));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final store = RideStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final r = store.byId(rideId);
        final now = store.now();
        if (r == null) {
          return Scaffold(appBar: JsTopBar(title: context.tr('Your ride', 'مشوارك')), body: const SizedBox.shrink());
        }
        final provider = context.tr(r.providerEn, r.providerAr);
        final over = r.isExpired(now) || r.status == RideStatus.declined || r.status == RideStatus.notDone || r.status == RideStatus.cancelled;
        return Scaffold(
          backgroundColor: c.canvas,
          appBar: JsTopBar(title: r.status == RideStatus.waiting ? context.tr('Your ride request', 'طلب المشوار') : context.tr('Your ride', 'مشوارك')),
          body: JsReadableWidth(
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
              Align(alignment: AlignmentDirectional.centerStart, child: rideBadge(context, r, now)),
              const SizedBox(height: 8),
              JsLabel(routeName(context, r.from, r.to), role: JsText.h2),
              JsLabel(jsDate(context, r.start, time: true), color: c.textSecondary),
              const SizedBox(height: 14),
              if (r.status == RideStatus.marked) RideDoneNotice(ride: r),
              if (r.isWaiting(now))
                JsNotice(
                  tone: JsTone.warning,
                  icon: Icons.schedule,
                  title: context.tr('$provider has until ${jsDate(context, r.deadline, time: true)} to answer', '$provider معه وقت يرد لحد ${jsDate(context, r.deadline, time: true)}'),
                  text: context.tr('${hoursText(context, r.hoursLeft(now))} left. Nothing is confirmed yet.', 'باقي ${hoursText(context, r.hoursLeft(now))}. لسا ما في إشي مؤكد.'),
                ),
              if (r.isExpired(now))
                JsNotice(
                  tone: JsTone.neutral,
                  icon: Icons.timer_off_outlined,
                  title: context.tr('$provider did not answer in time', '$provider ما رد بالوقت'),
                  text: context.tr('Nothing was charged.', 'ما اندفع إشي.'),
                ),
              if (r.status == RideStatus.declined || r.status == RideStatus.notDone)
                JsNotice(
                  tone: JsTone.neutral,
                  icon: Icons.event_busy_outlined,
                  title: context.tr('$provider could not take this ride', '$provider ما قدر ياخذ المشوار'),
                  text: '${r.declineReason == null ? '' : '${bidi(r.declineReason!)}\n'}${context.tr('Nothing was charged.', 'ما اندفع إشي.')}',
                ),
              if (r.status == RideStatus.noShow)
                JsNotice(
                  tone: JsTone.neutral,
                  icon: Icons.person_off_outlined,
                  title: context.tr('The driver marked that you did not come', 'السائق سجّل إنك ما أجيت'),
                  text: r.problem != null
                      ? context.tr('Your objection was saved.', 'اعتراضك انحفظ.')
                      : context.tr('Not correct? You can object.', 'مش صحيح؟ بتقدر تعترض.'),
                  action: r.problem != null ? null : context.tr('Report a problem', 'بلّغ عن مشكلة'),
                  onAction: () => reportRideProblem(context, r),
                ),
              if (r.status == RideStatus.confirmed)
                JsCard(
                  child: Row(children: [
                    JsAvatar(store.live ? r.driver ?? '' : context.tr('Sami K.', 'سامي خ.')),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        JsLabel(store.live ? bidi(r.driver ?? '') : context.tr('Sami K., driver', 'سامي خ.، السائق'), role: JsText.labelL),
                        JsLabel(store.live ? context.tr('Driver and plate, from the provider', 'السائق واللوحة، من المزوّد') : context.tr('Sample driver and plate', 'سائق ولوحة تجريبية'), role: JsText.bodyS, color: c.textSecondary),
                      ]),
                    ),
                  ]),
                ),
              const SizedBox(height: 14),
              JsCard(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(children: [
                  JsKeyValue(context.tr('Provider', 'المزوّد'), store.live ? bidi(r.providerEn) : context.tr('${r.providerEn} · sample', '${r.providerAr} · تجريبي')),
                  JsKeyValue(context.tr('People', 'عدد الأشخاص'), '${r.people}'),
                  if (r.pickup.isNotEmpty) JsKeyValue(context.tr('Pickup', 'الانطلاق'), bidi(r.pickup)),
                  JsKeyValue(context.tr('Price', 'السعر'), jod(context, r.price)),
                  JsKeyValue(context.tr('Payment', 'الدفع'), context.tr('To the driver, on the day', 'للسائق يوم المشوار'), divider: false),
                ]),
              ),
              const SizedBox(height: 16),
              if (r.status == RideStatus.confirmed) ...[
                TripSafetyButton(trip: TripToShare(title: routeName(context, r.from, r.to), when: jsDate(context, r.start, time: true), withWhom: r.driver == null ? provider : '$provider · ${r.driver}')),
                const SizedBox(height: 8),
              ],
              if (over) ...[
                FilledButton(
                  onPressed: () => _push(context, RideOffersScreen(from: r.from, to: r.to, date: r.start.isAfter(now) ? DateUtils.dateOnly(r.start) : DateUtils.dateOnly(now).add(const Duration(days: 1)), people: r.people)),
                  child: Text(context.tr('Other rides', 'مشاوير ثانية')),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => _push(context, GettingThereScreen(to: r.to, date: r.start, people: r.people)),
                  child: Text(context.tr('See other ways to get there', 'شوف طرق ثانية للوصول')),
                ),
              ],
              if (r.isWaiting(now) || (r.status == RideStatus.confirmed && r.start.isAfter(now)))
                OutlinedButton(
                  style: OutlinedButton.styleFrom(foregroundColor: c.danger, side: BorderSide(color: c.danger)),
                  onPressed: () => _cancel(context, r),
                  child: Text(r.status == RideStatus.waiting ? context.tr('Cancel request', 'إلغاء الطلب') : context.tr('Cancel ride', 'إلغاء المشوار')),
                ),
            ]),
          ),
        );
      },
    );
  }
}

/// Saves what went wrong with a ride.
Future<void> reportRideProblem(BuildContext context, Ride r) async {
  final text = await showDialog<String>(context: context, builder: (_) => const _ProblemDialog());
  if (text == null || text.trim().isEmpty) return;
  if (!context.mounted || !await tryServer(context, () => RideStore.instance.reportProblem(r.id, text))) return;
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(RideStore.instance.live
      ? context.tr('Your report was sent to JordanSide.', 'بلاغك وصل لـ JordanSide.')
      : context.tr('Your report was saved on this device.', 'بلاغك انحفظ على هالجهاز.'))));
}

class _ProblemDialog extends StatefulWidget {
  const _ProblemDialog();
  @override
  State<_ProblemDialog> createState() => _ProblemDialogState();
}

class _ProblemDialogState extends State<_ProblemDialog> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        scrollable: true,
        title: Text(context.tr('What went wrong?', 'شو المشكلة؟')),
        content: TextField(controller: _text, autofocus: true, maxLength: 300, maxLines: 4, minLines: 2),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(context.tr('Close', 'إغلاق'))),
          TextButton(onPressed: () => Navigator.pop(context, _text.text), child: Text(context.tr('Save', 'حفظ'))),
        ],
      );
}

/// X13: "How was your ride?"
class ConfirmRideScreen extends StatefulWidget {
  const ConfirmRideScreen({super.key, required this.rideId});
  final String rideId;

  @override
  State<ConfirmRideScreen> createState() => _ConfirmRideScreenState();
}

class _ConfirmRideScreenState extends State<ConfirmRideScreen> {
  bool _busy = false;

  Future<void> _confirm(Ride r) async {
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    final title = routeName(context, r.from, r.to);
    await RewardsStore.instance.ensureLoaded();
    if (!mounted) return;
    var ok = false;
    await tryServer(context, () async => ok = await RideStore.instance.confirmDone(r.id));
    await RewardsStore.instance.sync();
    if (!mounted) return;
    if (!ok) {
      setState(() => _busy = false);
      return;
    }
    await navigator.pushReplacement(MaterialPageRoute<void>(builder: (_) => CompletedScreen(entryId: 'ride:${r.id}', title: title)));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final r = RideStore.instance.byId(widget.rideId);
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('How was your ride?', 'كيف كان مشوارك؟')),
      body: r == null || !(r.status == RideStatus.marked || _busy)
          ? Center(child: JsLabel(context.tr('Nothing to confirm here.', 'ما في إشي بحاجة لتأكيد.')))
          : JsReadableWidth(
              child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
                JsLabel(routeName(context, r.from, r.to), role: JsText.h2),
                JsLabel(jsDate(context, r.start, time: true), color: c.textSecondary),
                const SizedBox(height: 14),
                JsLabel(context.tr('${r.providerEn} marked your ride as completed.', '${r.providerAr} سجّل إنه مشوارك اكتمل.')),
                const SizedBox(height: 20),
                FilledButton(onPressed: _busy ? null : () => _confirm(r), child: Text(context.tr('Yes, it happened', 'نعم، صار'))),
                const SizedBox(height: 10),
                OutlinedButton(onPressed: _busy ? null : () => reportRideProblem(context, r), child: Text(context.tr('Report a problem', 'بلّغ عن مشكلة'))),
                const SizedBox(height: 20),
                JsNotice(
                  tone: JsTone.brand,
                  title: context.tr('Why we ask', 'ليش بنسألك'),
                  text: context.tr('So your trip record stays correct.', 'عشان يضل سجل رحلاتك صحيح.'),
                ),
              ]),
            ),
    );
  }
}

/// A finished ride that waits for the traveller.
class RideDoneNotice extends StatelessWidget {
  const RideDoneNotice({super.key, required this.ride});
  final Ride ride;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: JsNotice(
          tone: JsTone.warning,
          icon: Icons.directions_car_outlined,
          title: context.tr('How was your ride?', 'كيف كان مشوارك؟'),
          text: routeName(context, ride.from, ride.to),
          action: context.tr('Confirm the ride', 'أكّد المشوار'),
          onAction: () => _push(context, ConfirmRideScreen(rideId: ride.id)),
        ),
      );
}

/// A ride in the Trips tab.
class RideTile extends StatelessWidget {
  const RideTile({super.key, required this.ride});
  final Ride ride;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return JsCard(
      onTap: () => _push(context, RideStatusScreen(rideId: ride.id)),
      child: Row(children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(color: c.oliveTint, borderRadius: BorderRadius.circular(JsRadius.lg)),
          child: Icon(Icons.directions_car_outlined, color: c.textBrand),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            JsLabel(routeName(context, ride.from, ride.to), role: JsText.labelL, maxLines: 2),
            JsLabel('${jsDate(context, ride.start, time: true)} · ${context.tr(ride.providerEn, ride.providerAr)}', role: JsText.bodyS, color: c.textSecondary),
            const SizedBox(height: 6),
            rideBadge(context, ride, RideStore.instance.now()),
          ]),
        ),
        Icon(Icons.chevron_right, color: c.textSecondary),
      ]),
    );
  }
}
