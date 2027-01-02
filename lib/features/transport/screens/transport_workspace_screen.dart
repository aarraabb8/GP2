import 'package:flutter/material.dart';

import '../../../core/data/live_service.dart';
import '../../../core/demo/demo_data.dart' show demoPickup;
import '../../../core/demo/demo_mode.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/backend_state.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../bookings/models/money.dart';
import '../../bookings/widgets/booking_widgets.dart' show CountStepper, jod;
import '../../food/data/restaurant_catalog.dart' show JordanTown;
import '../../rewards/widgets/reward_widgets.dart' show MenuRow, StateNotice;
import '../data/ride_store.dart';
import '../models/ride.dart';
import 'getting_there_screen.dart' show peopleText, routeName, townName;
import 'ride_screens.dart' show hoursText, rideBadge, vehicleText;

// Transport provider workspace (Figma V2 · page 53, V1–V8). In the demo the
// visitor plays the sample provider "Rose Road Rides". With the server an
// approved transport provider works with real offers and requests.

void _push(BuildContext context, Widget page) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

String _passenger(BuildContext context, Ride r) =>
    r.passenger.isEmpty ? context.tr('Demo tourist', 'سائح تجريبي') : bidi(r.passenger);

class TransportWorkspaceScreen extends StatefulWidget {
  const TransportWorkspaceScreen({super.key});

  @override
  State<TransportWorkspaceScreen> createState() => _TransportWorkspaceScreenState();
}

class _TransportWorkspaceScreenState extends State<TransportWorkspaceScreen> {
  final _store = RideStore.instance;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  bool _reading = false;

  /// Reads again when a tab opens or on Refresh, so new requests show.
  Future<void> _reload() async {
    if (_reading) return;
    setState(() => _reading = true);
    await _load();
    if (mounted) setState(() => _reading = false);
  }

  void _openTab(int i) {
    setState(() => _tab = i);
    _reload();
  }

  Future<void> _load() => ServerCalls.source == null ? _store.ensureLoaded() : _store.loadWork();

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final tabs = [
      (Icons.wb_sunny_outlined, context.tr('Today', 'اليوم')),
      (Icons.inbox_outlined, context.tr('Requests', 'الطلبات')),
      (Icons.local_offer_outlined, context.tr('Offers', 'العروض')),
      (Icons.calendar_month_outlined, context.tr('Calendar', 'التقويم')),
      (Icons.account_balance_wallet_outlined, context.tr('Earnings', 'الأرباح')),
    ];
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(
        title: tabs[_tab].$2,
        trailing: _tab == 1 ? IconButton(onPressed: _reading ? null : _reload, tooltip: context.tr('Refresh', 'تحديث'), icon: const Icon(Icons.refresh)) : null,
      ),
      body: JsReadableWidth(
        child: ListenableBuilder(
          listenable: _store,
          builder: (context, _) {
            if (_store.phase == ServicePhase.preview && !DemoMode.isActive) {
              return ListView(padding: const EdgeInsets.all(20), children: [
                JsNotice(
                  tone: JsTone.info,
                  icon: Icons.storefront_outlined,
                  title: context.tr('Your tools are not open yet', 'أدواتك لسا ما فتحت'),
                  text: context.tr('You are approved. Your tools open here as soon as JordanSide turns this service on.', 'أنت معتمد. أدواتك بتفتح هون أول ما JordanSide يشغّل هالخدمة.'),
                ),
              ]);
            }
            if (ServerCalls.source != null && !(_store.live && _store.workLoaded)) {
              return ListView(padding: const EdgeInsets.all(20), children: [ServiceLoadState(store: _store, retry: _load, waiting: true)]);
            }
            final rides = _store.providerRides;
            return RefreshIndicator(onRefresh: _load, child: switch (_tab) {
              0 => _Today(rides: rides, store: _store, onRequests: () => _openTab(1)),
              1 => _Requests(rides: rides, store: _store),
              2 => _Offers(store: _store),
              3 => _Calendar(rides: rides, store: _store),
              _ => _Earnings(rides: rides, store: _store),
            });
          },
        ),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: c.navBg,
        indicatorColor: c.accent,
        selectedIndex: _tab,
        onDestinationSelected: _openTab,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((s) => JsType.of(context, JsText.labelM, color: s.contains(WidgetState.selected) ? c.navFg : c.navFgMuted)),
        destinations: [
          for (final (icon, label) in tabs)
            NavigationDestination(icon: Icon(icon, color: c.navFg), selectedIcon: Icon(icon, color: JsColors.basalt), label: label),
        ],
      ),
    );
  }
}

/// V1.
class _Today extends StatelessWidget {
  const _Today({required this.rides, required this.store, required this.onRequests});
  final List<Ride> rides;
  final RideStore store;
  final VoidCallback onRequests;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final now = store.now();
    final waiting = [for (final r in rides) if (r.isWaiting(now)) r];
    // Rides whose time came stay on top until the provider records them.
    final open = [for (final r in rides) if (r.status == RideStatus.confirmed) r];
    final next = open.firstOrNull;
    final later = [for (final r in open.skip(1)) if (r.start.difference(now).inDays < 7) r];
    final hours = waiting.isEmpty ? 0 : waiting.map((r) => r.hoursLeft(now)).reduce((a, b) => a < b ? a : b);
    return ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
      JsLabel(jsDate(context, now), role: JsText.h2),
      JsLabel(store.live ? context.tr('Provider mode · Transport', 'وضع المزوّد · مواصلات') : context.tr('Provider mode · Rose Road Rides, sample', 'وضع المزوّد · روز رود، تجريبي'), role: JsText.bodyS, color: c.textTertiary),
      const SizedBox(height: 16),
      if (waiting.isNotEmpty) ...[
        JsNotice(
          tone: JsTone.warning,
          icon: Icons.inbox_outlined,
          title: context.tr(
            waiting.length == 1 ? '1 request waiting' : '${waiting.length} requests waiting',
            arCount(waiting.length, one: 'طلب واحد بالانتظار', two: 'طلبان بالانتظار', few: 'طلبات بالانتظار', many: 'طلبًا بالانتظار'),
          ),
          text: context.tr('The oldest ends in ${hoursText(context, hours).toLowerCase()}', 'أقدمهم بنتهي بعد ${hoursText(context, hours)}'),
          action: context.tr('Open requests', 'افتح الطلبات'),
          onAction: onRequests,
        ),
        const SizedBox(height: 18),
      ],
      JsSectionHeader(title: context.tr('Next ride', 'المشوار القادم')),
      const SizedBox(height: 8),
      if (next == null)
        StateNotice(icon: Icons.directions_car_outlined, title: context.tr('No accepted rides', 'ما في مشاوير مقبولة'))
      else
        _RideCard(ride: next, store: store),
      if (later.isNotEmpty) ...[
        const SizedBox(height: 18),
        JsSectionHeader(title: context.tr('Later this week', 'باقي الأسبوع')),
        const SizedBox(height: 8),
        for (final r in later) Padding(padding: const EdgeInsets.only(bottom: 10), child: _RideCard(ride: r, store: store)),
      ],
    ]);
  }
}

class _RideCard extends StatelessWidget {
  const _RideCard({required this.ride, required this.store});
  final Ride ride;
  final RideStore store;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final now = store.now();
    final r = ride;
    return JsCard(
      onTap: () => _push(context, ProviderRideScreen(rideId: r.id)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: JsLabel(routeName(context, r.from, r.to), role: JsText.title)),
          const SizedBox(width: 8),
          JsLabel(jod(context, r.price), role: JsText.labelL, color: c.textAccent),
        ]),
        JsLabel('${jsDate(context, r.start, time: true)} · ${_passenger(context, r)} · ${peopleText(context, r.people)}', role: JsText.bodyS, color: c.textSecondary),
        const SizedBox(height: 8),
        if (r.isWaiting(now))
          JsBadge(context.tr('${r.hoursLeft(now)} h left', 'باقي ${r.hoursLeft(now)} س'), tone: JsTone.warning)
        else if (store.canFinish(r))
          JsBadge(context.tr('Finish the ride', 'إنهاء المشوار'), tone: JsTone.warning)
        else if (r.status == RideStatus.marked)
          JsBadge(context.tr('Waiting for the tourist to confirm', 'بانتظار تأكيد السائح'), tone: JsTone.warning)
        else
          rideBadge(context, r, now),
      ]),
    );
  }
}

/// V2.
class _Requests extends StatefulWidget {
  const _Requests({required this.rides, required this.store});
  final List<Ride> rides;
  final RideStore store;

  @override
  State<_Requests> createState() => _RequestsState();
}

class _RequestsState extends State<_Requests> {
  int _filter = 0;

  @override
  Widget build(BuildContext context) {
    final now = widget.store.now();
    final groups = [
      [for (final r in widget.rides) if (r.isWaiting(now)) r]..sort((a, b) => a.createdAt.compareTo(b.createdAt)),
      [for (final r in widget.rides) if (r.isActive) r],
      [for (final r in widget.rides.reversed) if (!r.isWaiting(now) && !r.isActive) r],
    ];
    final labels = [context.tr('Waiting', 'بالانتظار'), context.tr('Upcoming', 'القادمة'), context.tr('Done', 'المنتهية')];
    return ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (var i = 0; i < 3; i++) JsChip(label: '${labels[i]} · ${groups[i].length}', selected: _filter == i, onTap: () => setState(() => _filter = i)),
      ]),
      const SizedBox(height: 14),
      if (groups[_filter].isEmpty) StateNotice(icon: Icons.inbox_outlined, title: context.tr('Nothing here yet', 'لسا ما في إشي هون')),
      for (final r in groups[_filter]) Padding(padding: const EdgeInsets.only(bottom: 10), child: _RideCard(ride: r, store: widget.store)),
      if (_filter == 0)
        JsNotice(
          tone: JsTone.brand,
          title: context.tr('Reply within 24 hours', 'الرد خلال 24 ساعة'),
          text: context.tr('A request that is not answered in 24 hours, or before the ride leaves, ends on its own, and the tourist sees that.',
              'الطلب اللي ما بنرد عليه خلال 24 ساعة، أو قبل موعد المشوار، بنتهي لحاله، والسائح بيشوف هالإشي.'),
        ),
    ]);
  }
}

/// V3: one request or ride, for the provider.
class ProviderRideScreen extends StatelessWidget {
  const ProviderRideScreen({super.key, required this.rideId});
  final String rideId;

  Future<void> _decline(BuildContext context, Ride r) async {
    final reasons = [
      context.tr('Not free at this time', 'مش فاضي بهالوقت'),
      context.tr('The vehicle is too small', 'المركبة صغيرة'),
      context.tr('Too far to reach', 'المسافة بعيدة'),
      context.tr('Another reason', 'سبب ثاني'),
    ];
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(ctx.tr('Why can’t you take it?', 'ليش ما بتقدر تاخذه؟')),
        children: [for (final t in reasons) SimpleDialogOption(onPressed: () => Navigator.pop(ctx, t), child: Text(t))],
      ),
    );
    if (reason != null && context.mounted) await tryServer(context, () => RideStore.instance.decline(r.id, reason: reason));
  }

  Future<void> _accept(BuildContext context, Ride r) async {
    final messenger = ScaffoldMessenger.of(context);
    final conflict = context.tr('You already have a ride at this time.', 'عندك مشوار ثاني بنفس الوقت.');
    final gone = context.tr('This request is no longer open.', 'هالطلب ما عاد مفتوح.');
    final ok = context.tr('Accepted. The tourist is told.', 'انقبل. وبنخبّر السائح.');
    var driver = '';
    if (RideStore.instance.live) {
      final d = await showDialog<String>(context: context, builder: (_) => const _DriverDialog());
      if (d == null || !context.mounted) return;
      driver = d;
    }
    RideIssue? issue;
    if (!await tryServer(context, () async => issue = await RideStore.instance.accept(r.id, driver: driver))) return;
    messenger.showSnackBar(SnackBar(content: Text(issue == null ? ok : (issue == RideIssue.conflict ? conflict : gone))));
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
        if (r == null) return Scaffold(appBar: JsTopBar(title: context.tr('Ride request', 'طلب مشوار')), body: const SizedBox.shrink());
        final waiting = r.isWaiting(now);
        final conflict = waiting ? store.conflictOf(r) : null;
        return Scaffold(
          backgroundColor: c.canvas,
          appBar: JsTopBar(title: waiting ? context.tr('Ride request', 'طلب مشوار') : context.tr('Ride', 'المشوار')),
          bottomNavigationBar: waiting
              ? JsCtaBar(children: [
                  Row(children: [
                    Expanded(child: OutlinedButton(onPressed: () => _decline(context, r), child: Text(context.tr('Decline', 'رفض')))),
                    const SizedBox(width: 10),
                    Expanded(child: FilledButton(onPressed: conflict != null ? null : () => _accept(context, r), child: Text(context.tr('Accept', 'قبول')))),
                  ]),
                ])
              : r.status == RideStatus.confirmed
                  ? JsCtaBar(children: [
                      FilledButton(
                        onPressed: store.canFinish(r) ? () => _push(context, FinishRideScreen(rideId: r.id)) : null,
                        child: Text(context.tr('Finish the ride', 'إنهاء المشوار')),
                      ),
                    ])
                  : null,
          body: JsReadableWidth(
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: waiting
                    ? JsBadge(context.tr('${r.hoursLeft(now)} h left to answer', 'باقي ${r.hoursLeft(now)} س للرد'), tone: JsTone.warning)
                    : r.status == RideStatus.marked
                        ? JsBadge(context.tr('Waiting for the tourist to confirm', 'بانتظار تأكيد السائح'), tone: JsTone.warning)
                        : rideBadge(context, r, now),
              ),
              const SizedBox(height: 8),
              JsLabel(routeName(context, r.from, r.to), role: JsText.h2),
              const SizedBox(height: 14),
              JsCard(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(children: [
                  JsKeyValue(context.tr('Tourist', 'السائح'), _passenger(context, r)),
                  JsKeyValue(context.tr('Date and time', 'التاريخ والوقت'), jsDate(context, r.start, time: true)),
                  JsKeyValue(context.tr('People', 'عدد الأشخاص'), '${r.people}'),
                  JsKeyValue(context.tr('Pickup', 'الانطلاق'), store.live
                      ? (r.pickup.isEmpty ? (waiting ? context.tr('Shown after you accept', 'بيظهر بعد ما تقبل') : context.tr('Removed', 'انحذف')) : bidi(r.pickup))
                      : bidi(demoPickup(r, arabic: context.isRtl))),
                  if (r.phone != null && r.phone!.isNotEmpty) JsKeyValue(context.tr('Phone', 'التلفون'), bidi(r.phone!)),
                  if (r.driver != null && r.driver!.isNotEmpty) JsKeyValue(context.tr('Driver', 'السائق'), bidi(r.driver!)),
                  JsKeyValue(context.tr('Paid to you on the day', 'بتستلمه يوم المشوار'), jod(context, r.price), divider: false),
                ]),
              ),
              if (r.notes != null) ...[
                const SizedBox(height: 12),
                JsNotice(tone: JsTone.neutral, icon: Icons.notes, title: context.tr('Note from the tourist', 'ملاحظة السائح'), text: bidi(r.notes!)),
              ],
              if (r.problem != null) ...[
                const SizedBox(height: 12),
                JsNotice(tone: JsTone.warning, icon: Icons.report_outlined, title: context.tr('The tourist reported a problem', 'السائح بلّغ عن مشكلة'), text: bidi(r.problem!)),
              ],
              if (waiting) ...[
                const SizedBox(height: 12),
                conflict == null
                    ? JsNotice(tone: JsTone.success, icon: Icons.event_available_outlined, title: context.tr('No other ride at this time', 'ما في مشوار ثاني بنفس الوقت'))
                    : JsNotice(
                        tone: JsTone.danger,
                        icon: Icons.event_busy_outlined,
                        title: context.tr('You already have a ride at this time', 'عندك مشوار ثاني بنفس الوقت'),
                        text: '${routeName(context, conflict.from, conflict.to)} · ${jsDate(context, conflict.start, time: true)}',
                      ),
              ],
              if (r.status == RideStatus.confirmed && !store.canFinish(r)) ...[
                const SizedBox(height: 12),
                JsNotice(
                  title: context.tr('You can finish it after the ride time', 'بتقدر تنهيه بعد وقت المشوار'),
                  text: context.tr('A ride is never marked completed just because its time passed.', 'المشوار ما بيتسجل مكتمل لمجرد إنه وقته مرّ.'),
                ),
              ],
            ]),
          ),
        );
      },
    );
  }
}

/// Who drives and the plate number, so the traveller knows the right car.
class _DriverDialog extends StatefulWidget {
  const _DriverDialog();

  @override
  State<_DriverDialog> createState() => _DriverDialogState();
}

class _DriverDialogState extends State<_DriverDialog> {
  final _name = TextEditingController(), _plate = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _plate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ready = _name.text.trim().length >= 2 && _plate.text.trim().length >= 3;
    return AlertDialog(
      scrollable: true,
      title: Text(context.tr('Who drives?', 'مين السائق؟')),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: _name, autofocus: true, maxLength: 50, onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: context.tr('Driver’s name', 'اسم السائق'))),
        TextField(controller: _plate, maxLength: 20, onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: context.tr('Plate number', 'رقم اللوحة'))),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(context.tr('Cancel', 'إلغاء'))),
        FilledButton(onPressed: ready ? () => Navigator.pop(context, '${_name.text.trim()} · ${_plate.text.trim()}') : null, child: Text(context.tr('Accept', 'قبول'))),
      ],
    );
  }
}

/// V8.
class FinishRideScreen extends StatefulWidget {
  const FinishRideScreen({super.key, required this.rideId});
  final String rideId;

  @override
  State<FinishRideScreen> createState() => _FinishRideScreenState();
}

class _FinishRideScreenState extends State<FinishRideScreen> {
  RideOutcome? _outcome;

  Future<void> _save() async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final done = context.tr('Saved', 'انحفظ');
    final early = context.tr('You can do this after the ride time.', 'بتقدر تعملها بعد وقت المشوار.');
    RideIssue? issue;
    if (!await tryServer(context, () async => issue = await RideStore.instance.finish(widget.rideId, _outcome!))) return;
    if (!mounted) return;
    messenger.showSnackBar(issue == null ? SnackBar(content: Text(done)) : jsMessage(context, early));
    if (issue == null) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final options = [
      (RideOutcome.done, context.tr('Ride completed', 'المشوار اكتمل'), context.tr('The tourist is asked to confirm', 'بنطلب من السائح يأكد')),
      (RideOutcome.noShow, context.tr('Tourist did not come', 'السائح ما أجا'), context.tr('They can object', 'بيقدر يعترض')),
      (
        RideOutcome.couldNot,
        context.tr('I could not do the ride', 'ما قدرت أعمل المشوار'),
        context.tr('The tourist is told and can book another', 'بنخبّر السائح وبيقدر يحجز غيره')
      ),
    ];
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Finish the ride', 'إنهاء المشوار')),
      bottomNavigationBar: JsCtaBar(children: [
        FilledButton(onPressed: _outcome == null ? null : _save, child: Text(context.tr('Save', 'حفظ'))),
      ]),
      body: JsReadableWidth(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
          JsLabel(context.tr('How did it go?', 'كيف صار المشوار؟'), role: JsText.h2),
          const SizedBox(height: 14),
          for (final (value, title, text) in options)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Semantics(
                selected: _outcome == value,
                child: JsCard(
                  borderColor: _outcome == value ? c.primary : null,
                  color: _outcome == value ? c.oliveTint : null,
                  onTap: () => setState(() => _outcome = value),
                  child: Row(children: [
                    Icon(_outcome == value ? Icons.radio_button_checked : Icons.radio_button_unchecked, color: c.textBrand),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        JsLabel(title, role: JsText.labelL),
                        JsLabel(text, role: JsText.bodyS, color: c.textSecondary),
                      ]),
                    ),
                  ]),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

/// V4.
class _Offers extends StatelessWidget {
  const _Offers({required this.store});
  final RideStore store;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final offers = store.myOffers;
    final on = offers.where((o) => o.state == OfferState.on).length;
    final paused = offers.where((o) => o.state == OfferState.paused).length;
    return ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
      JsLabel(context.tr('$on on, $paused paused', '$on شغّالة، $paused موقوفة'), color: c.textSecondary),
      const SizedBox(height: 10),
      FilledButton.icon(
        onPressed: () => _push(context, const NewOfferScreen()),
        icon: const Icon(Icons.add),
        label: Text(context.tr('Add an offer', 'أضف عرض')),
      ),
      const SizedBox(height: 14),
      for (final o in offers)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: JsCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    JsLabel(routeName(context, o.from, o.to), role: JsText.title),
                    JsLabel('${vehicleText(context, o.vehicle, o.seats)} · ${jod(context, o.price)}', role: JsText.bodyS, color: c.textSecondary),
                    const SizedBox(height: 6),
                    switch (o.state) {
                      OfferState.on => JsBadge(context.tr('On', 'شغّال'), tone: JsTone.success),
                      OfferState.paused => JsBadge(context.tr('Paused', 'موقوف')),
                      OfferState.review => JsBadge(context.tr('Being reviewed', 'قيد المراجعة'), tone: JsTone.warning),
                      OfferState.rejected => JsBadge(context.tr('Not approved', 'ما انقبل'), tone: JsTone.danger),
                    },
                  ]),
                ),
                if (o.state == OfferState.on || o.state == OfferState.paused)
                  Semantics(
                    label: context.tr('Offer on', 'العرض شغّال'),
                    child: Switch(value: o.state == OfferState.on, onChanged: (v) => tryServer(context, () => store.setOfferOn(o.id, v))),
                  ),
              ]),
              if (o.state == OfferState.rejected && (o.reviewNote ?? '').isNotEmpty) JsLabel(bidi(o.reviewNote!), role: JsText.bodyS, color: c.danger),
              if (o.state == OfferState.review && !store.live)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    onPressed: () => store.demoApproveOffer(o.id),
                    child: Text(context.tr('Demo: approve as the admin', 'تجربة: وافق عليه كإدارة')),
                  ),
                ),
            ]),
          ),
        ),
      JsNotice(
        tone: JsTone.neutral,
        title: context.tr('A paused offer is hidden from tourists', 'العرض الموقوف ما بشوفه السائح'),
        text: context.tr('Rides you already accepted stay as they are.', 'المشاوير اللي قبلتها بتضل مثل ما هي.'),
      ),
    ]);
  }
}

/// V5.
class NewOfferScreen extends StatefulWidget {
  const NewOfferScreen({super.key});

  @override
  State<NewOfferScreen> createState() => _NewOfferScreenState();
}

class _NewOfferScreenState extends State<NewOfferScreen> {
  JordanTown _from = JordanTown.amman, _to = JordanTown.aqaba;
  VehicleKind _vehicle = VehicleKind.saloon;
  int _seats = 4;
  final _days = <int>{1, 2, 3, 4, 5, 6, 7};
  final _price = TextEditingController();
  final _includes = TextEditingController();
  final _pickup = TextEditingController();
  int _hour = 8;
  bool _perPerson = false;
  String? _priceError;
  bool _busy = false;

  static int _maxSeats(VehicleKind v) => switch (v) { VehicleKind.saloon => 4, VehicleKind.van => 8, VehicleKind.minibus => 20 };

  @override
  void dispose() {
    _price.dispose();
    _includes.dispose();
    _pickup.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final price = int.tryParse(_price.text.trim());
    if (price == null || price < 1 || price > 1000) {
      setState(() => _priceError = context.tr('Write a whole number from 1 to 1000', 'اكتب رقم صحيح من 1 إلى 1000'));
      return;
    }
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    final ok = await tryServer(
        context,
        () => RideStore.instance.addOffer(
            from: _from, to: _to, vehicle: _vehicle, seats: _seats, price: Jod.dinars(price), days: {..._days}, includes: _includes.text,
            hour: _hour, perPerson: _perPerson, pickup: _pickup.text));
    if (ok) return navigator.pop();
    if (mounted) setState(() => _busy = false);
  }

  Widget _town(String label, JordanTown value, ValueChanged<JordanTown> set) => DropdownButtonFormField<JordanTown>(
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: [for (final t in JordanTown.values) DropdownMenuItem(value: t, child: Text(townName(context, t), overflow: TextOverflow.ellipsis))],
        onChanged: (t) {
          if (t != null) setState(() => set(t));
        },
      );

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final names = [
      for (final (en, ar) in const [('Mon', 'الإثنين'), ('Tue', 'الثلاثاء'), ('Wed', 'الأربعاء'), ('Thu', 'الخميس'), ('Fri', 'الجمعة'), ('Sat', 'السبت'), ('Sun', 'الأحد')])
        context.tr(en, ar),
    ];
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('New offer', 'عرض جديد')),
      bottomNavigationBar: JsCtaBar(children: [
        FilledButton(onPressed: _busy || _from == _to || _days.isEmpty || (_perPerson && _pickup.text.trim().length < 3) ? null : _send, child: Text(context.tr('Send for review', 'أرسل للمراجعة'))),
      ]),
      body: JsReadableWidth(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
          _town(context.tr('From', 'من'), _from, (t) => _from = t),
          const SizedBox(height: 12),
          _town(context.tr('To', 'إلى'), _to, (t) => _to = t),
          if (_from == _to) ...[
            const SizedBox(height: 6),
            JsLabel(context.tr('Pick two different towns.', 'اختر مكانين مختلفين.'), role: JsText.bodyS, color: c.danger),
          ],
          const SizedBox(height: 18),
          JsLabel(context.tr('Vehicle', 'المركبة'), role: JsText.title),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final v in VehicleKind.values)
              JsChip(
                label: context.tr(v.nameEn, v.nameAr),
                selected: _vehicle == v,
                onTap: () => setState(() {
                  _vehicle = v;
                  _seats = _maxSeats(v);
                }),
              ),
          ]),
          const SizedBox(height: 14),
          JsCard(
            child: Row(children: [
              Expanded(child: JsLabel(context.tr('Seats', 'المقاعد'), role: JsText.labelL)),
              CountStepper(value: _seats, min: 1, max: _maxSeats(_vehicle), onChanged: (v) => setState(() => _seats = v)),
            ]),
          ),
          const SizedBox(height: 14),
          Wrap(spacing: 8, runSpacing: 8, children: [
            JsChip(label: context.tr('Whole car', 'السيارة كاملة'), selected: !_perPerson, onTap: () => setState(() => _perPerson = false)),
            JsChip(label: context.tr('Shared, per person', 'مشترك، للشخص'), selected: _perPerson, onTap: () => setState(() => _perPerson = true)),
          ]),
          const SizedBox(height: 14),
          DropdownButtonFormField<int>(
            initialValue: _hour,
            decoration: InputDecoration(labelText: context.tr('Leaves at', 'وقت الانطلاق')),
            items: [for (var h = 5; h <= 22; h++) DropdownMenuItem(value: h, child: Text('${h.toString().padLeft(2, '0')}:00'))],
            onChanged: (h) => setState(() => _hour = h ?? _hour),
          ),
          if (_perPerson) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _pickup,
              maxLength: 80,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(labelText: context.tr('Meeting point', 'نقطة التجمّع')),
            ),
          ],
          const SizedBox(height: 14),
          TextField(
            controller: _price,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() => _priceError = null),
            decoration: InputDecoration(labelText: _perPerson ? context.tr('Price per person (JOD)', 'السعر للشخص (د.أ)') : context.tr('Price for the car (JOD)', 'سعر السيارة (د.أ)'), errorText: _priceError),
          ),
          const SizedBox(height: 18),
          JsLabel(context.tr('Days you drive', 'أيام العمل'), role: JsText.title),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (var d = 1; d <= 7; d++)
              JsChip(label: names[d - 1], selected: _days.contains(d), onTap: () => setState(() => _days.contains(d) ? _days.remove(d) : _days.add(d))),
          ]),
          const SizedBox(height: 14),
          TextField(controller: _includes, maxLength: 80, decoration: InputDecoration(labelText: context.tr('What is included (optional)', 'شو يشمل (اختياري)'))),
          const SizedBox(height: 6),
          JsNotice(
            title: context.tr('Reviewed before it is shown', 'بنراجعه قبل ما يظهر'),
            text: context.tr('An admin checks the vehicle and licence first.', 'الإدارة بتتحقق من المركبة والرخصة أولاً.'),
          ),
        ]),
      ),
    );
  }
}

/// V6: the next five weeks.
class _Calendar extends StatefulWidget {
  const _Calendar({required this.rides, required this.store});
  final List<Ride> rides;
  final RideStore store;

  @override
  State<_Calendar> createState() => _CalendarState();
}

class _CalendarState extends State<_Calendar> {
  bool _marking = false;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final now = widget.store.now();
    final today = DateUtils.dateOnly(now);
    // Weeks start on Saturday, as in Jordan.
    final start = DateTime(today.year, today.month, today.day - (today.weekday + 1) % 7);
    final heads = context.isRtl ? ['سبت', 'أحد', 'إثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة'] : ['Sat', 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri'];
    List<Ride> of(DateTime d, bool Function(Ride) test) => [for (final r in widget.rides) if (DateUtils.isSameDay(r.start, d) && test(r)) r];
    final upcoming = [for (final r in widget.rides) if (r.isActive || r.isWaiting(now)) r];
    Widget legend(Color color, String text) => Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Flexible(child: JsLabel(text, role: JsText.bodyS)),
        ]);
    return ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
      Row(children: [
        for (final h in heads) Expanded(child: FittedBox(fit: BoxFit.scaleDown, child: JsLabel(h, role: JsText.bodyS, color: c.textTertiary))),
      ]),
      const SizedBox(height: 6),
      for (var w = 0; w < 5; w++)
        Row(children: [
          for (var i = 0; i < 7; i++)
            Expanded(
              child: Builder(builder: (context) {
                final d = DateTime(start.year, start.month, start.day + w * 7 + i);
                final past = d.isBefore(today);
                final ride = of(d, (r) => r.isActive).isNotEmpty;
                final request = of(d, (r) => r.isWaiting(now)).isNotEmpty;
                final off = widget.store.isDayOff(d);
                // A day with an accepted ride cannot be a day off.
                final canMark = _marking && !past && !ride;
                return Semantics(
                  button: canMark,
                  label: '${jsDate(context, d)}${ride ? ', ${context.tr('Ride', 'مشوار')}' : ''}${request ? ', ${context.tr('Request', 'طلب')}' : ''}${off ? ', ${context.tr('Day off', 'عطلة')}' : ''}',
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: canMark ? () => tryServer(context, () => widget.store.toggleDayOff(d)) : null,
                    child: Container(
                      height: 48,
                      margin: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: off ? c.surfaceAlt : c.surface,
                        borderRadius: BorderRadius.circular(JsRadius.sm),
                        border: Border.all(color: d == today ? c.primary : c.border),
                      ),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        JsLabel('${d.day}', role: JsText.labelM, color: past || off ? c.textDisabled : c.textPrimary),
                        const SizedBox(height: 3),
                        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          for (final color in [if (ride) c.success, if (request) c.warning, if (off) c.textTertiary])
                            Container(width: 6, height: 6, margin: const EdgeInsets.symmetric(horizontal: 1), decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                        ]),
                      ]),
                    ),
                  ),
                );
              }),
            ),
        ]),
      const SizedBox(height: 10),
      Wrap(spacing: 14, runSpacing: 6, children: [
        legend(c.success, context.tr('Ride', 'مشوار')),
        legend(c.warning, context.tr('Request', 'طلب')),
        legend(c.textTertiary, context.tr('Day off', 'عطلة')),
      ]),
      const SizedBox(height: 14),
      if (_marking) ...[
        JsLabel(context.tr('Tap a day to mark or free it. Days with an accepted ride stay open.', 'اكبس على اليوم عشان تحدده أو تفتحه. الأيام اللي فيها مشوار مقبول بتضل مفتوحة.'), role: JsText.bodyS, color: c.textSecondary),
        const SizedBox(height: 8),
      ],
      OutlinedButton(
        onPressed: () => setState(() => _marking = !_marking),
        child: Text(_marking ? context.tr('Done', 'تم') : context.tr('Mark days off', 'حدّد أيام عطلة')),
      ),
      const SizedBox(height: 18),
      for (final r in upcoming)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: MenuRow(
            icon: r.isActive ? Icons.directions_car_outlined : Icons.inbox_outlined,
            title: routeName(context, r.from, r.to),
            subtitle: jsDate(context, r.start, time: true),
            onTap: () => _push(context, ProviderRideScreen(rideId: r.id)),
          ),
        ),
    ]);
  }
}

/// V7: cash the tourists paid directly. JordanSide moves no money.
class _Earnings extends StatelessWidget {
  const _Earnings({required this.rides, required this.store});
  final List<Ride> rides;
  final RideStore store;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final now = store.now();
    final done = [for (final r in rides.reversed) if (r.status == RideStatus.completed) r];
    final month = [for (final r in done) if (now.difference(r.start).inDays < 30) r];
    final total = month.fold(Jod.zero, (sum, r) => sum + r.price);
    return ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
      JsCard(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          JsLabel(store.live ? context.tr('Paid to you directly in the last 30 days', 'استلمته مباشرة آخر 30 يوم') : context.tr('Paid to you directly in the last 30 days · sample', 'استلمته مباشرة آخر 30 يوم · تجريبي'), role: JsText.bodyS, color: c.textSecondary),
          JsLabel(jod(context, total), role: JsText.h1),
        ]),
      ),
      const SizedBox(height: 18),
      JsSectionHeader(title: context.tr('Completed rides', 'المشاوير المكتملة')),
      if (done.isEmpty) StateNotice(icon: Icons.directions_car_outlined, title: context.tr('Nothing here yet', 'لسا ما في إشي هون')),
      for (final r in done)
        Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.border))),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                JsLabel(routeName(context, r.from, r.to), role: JsText.labelL),
                JsLabel('${jsShortDate(context, r.start)} · ${_passenger(context, r)}', role: JsText.bodyS, color: c.textSecondary),
              ]),
            ),
            JsLabel(jod(context, r.price), role: JsText.labelL),
          ]),
        ),
      const SizedBox(height: 16),
      JsNotice(
        title: context.tr('Tourists pay you on the day', 'السائح بدفعلك يوم المشوار'),
        text: context.tr('JordanSide does not hold money and takes no fee during the pilot.', 'JordanSide ما بتمسك فلوس وما بتاخذ عمولة خلال الفترة التجريبية.'),
      ),
    ]);
  }
}
