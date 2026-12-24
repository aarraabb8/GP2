import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../core/demo/demo_mode.dart';
import '../../core/theme/js_colors.dart';
import '../../core/theme/js_typography.dart';
import '../../core/widgets/js_components.dart';
import '../../core/widgets/v5_kit.dart';
import '../bookings/data/booking_store.dart';
import '../bookings/data/booking_support.dart';
import '../bookings/models/group_trip.dart';
import '../bookings/models/money.dart';
import '../bookings/screens/booking_support_screens.dart';
import '../bookings/screens/guide_trips_screen.dart';
import '../bookings/screens/trip_day_screens.dart';
import '../bookings/models/booking.dart';
import '../rewards/widgets/reward_widgets.dart' show MenuRow;
import '../map/data/map_points.dart';
import '../map/widgets/meeting_point_picker.dart';

/// Provider workspace (Figma V5 · page 21, W1–W12).
///
/// Tabs: Today · Requests · Listings · Calendar · Earnings. Data comes from
/// [BookingStore]: the guide's trips from the server when the bookings
/// backend is available, otherwise trips saved on this device (clearly
/// marked). Requests come from the server for a signed-in guide. Payouts are
/// not built, so that part says so instead of faking data.
class ProviderWorkspaceScreen extends StatefulWidget {
  const ProviderWorkspaceScreen({super.key, this.store});
  final BookingStore? store;

  @override
  State<ProviderWorkspaceScreen> createState() => _ProviderWorkspaceScreenState();
}

class _ProviderWorkspaceScreenState extends State<ProviderWorkspaceScreen> {
  int _tab = 0;
  late final BookingStore _store = widget.store ?? BookingStore.instance;
  TripList? _trips;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final t = await _store.myGuideTrips();
      if (mounted) {
        setState(() {
          _trips = t;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _push(Widget w) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final titles = [
      context.tr('Today', 'اليوم'),
      context.tr('Requests', 'الطلبات'),
      context.tr('Listings', 'العروض'),
      context.tr('Calendar', 'التقويم'),
      context.tr('Earnings', 'الأرباح'),
    ];
    final icons = [Icons.wb_sunny_outlined, Icons.inbox_outlined, Icons.list_alt, Icons.calendar_month_outlined, Icons.account_balance_wallet_outlined];
    final Widget body;
    if (_error != null) {
      body = Center(
        child: JsNotice(
          tone: JsTone.danger,
          title: context.tr('Couldn’t load your workspace', 'تعذّر تحميل مساحة العمل'),
          text: context.tr('Check your connection and try again.', 'تحقق من الاتصال وحاول مجددًا.'),
          action: context.tr('Try again', 'حاول مجددًا'),
          onAction: _load,
        ),
      );
    } else if (_trips == null) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      body = RefreshIndicator(
        onRefresh: _load,
        child: switch (_tab) {
          0 => _Today(trips: _trips!, store: _store, onRequests: () => setState(() => _tab = 1), onOpen: (t) => _push(ManageTripScreen(trip: t, store: _store)), onNew: () => _push(NewListingScreen(store: _store))),
          1 => const _Requests(),
          2 => _Listings(trips: _trips!, onOpen: (t) => _push(ManageTripScreen(trip: t, store: _store)), onNew: () => _push(NewListingScreen(store: _store))),
          3 => _Calendar(trips: _trips!, onOpen: (t) => _push(ManageTripScreen(trip: t, store: _store))),
          _ => _Earnings(trips: _trips!),
        },
      );
    }
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: titles[_tab]),
      body: Column(children: [
        if (_trips != null && !_trips!.fromServer && !DemoMode.isActive)
          JsPhaseBanner(context.tr('Not connected to JordanSide · listings are saved on this device only and travellers can’t see them',
              'نظام الحجوزات غير متصل · العروض محفوظة على هذا الجهاز فقط ولا يراها المسافرون')),
        Expanded(child: JsReadableWidth(child: body)),
      ]),
      bottomNavigationBar: NavigationBar(
        backgroundColor: c.navBg,
        indicatorColor: c.accent,
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((s) => JsType.of(context, JsText.labelM, color: s.contains(WidgetState.selected) ? c.navFg : c.navFgMuted)),
        destinations: [
          for (var i = 0; i < titles.length; i++)
            NavigationDestination(icon: Icon(icons[i], color: c.navFg), selectedIcon: Icon(icons[i], color: JsColors.basalt), label: titles[i]),
        ],
      ),
    );
  }
}

String _date(BuildContext context, DateTime d) => jsDate(context, d);

class _Today extends StatelessWidget {
  const _Today({required this.trips, required this.store, required this.onOpen, required this.onNew, required this.onRequests});
  final VoidCallback onRequests;
  final TripList trips;
  final BookingStore store;
  final ValueChanged<GroupTrip> onOpen;
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final now = store.now();
    final upcoming = trips.trips.where((t) => t.end.isAfter(now)).toList()..sort((a, b) => a.start.compareTo(b.start));
    final next = upcoming.isEmpty ? null : upcoming.first;
    return ListView(padding: const EdgeInsets.all(20), children: [
      JsLabel(_date(context, now), role: JsText.h2),
      const SizedBox(height: 4),
      JsLabel(context.tr('Provider mode', 'وضع المزوّد'), role: JsText.bodyS, color: c.textTertiary),
      const SizedBox(height: 16),
      ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final waiting = [
            for (final b in store.demoBookings)
              if (b.status == BookingStatus.awaitingGuide && b.cancellation == null && !b.isExpiredUnconfirmed(store.now())) b,
          ].length;
          if (waiting == 0) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: MenuRow(
              icon: Icons.inbox_outlined,
              title: context.tr('$waiting waiting for your answer', arCount(waiting, one: 'طلب واحد بانتظار ردك', two: 'طلبان بانتظار ردك', few: 'طلبات بانتظار ردك', many: 'طلبًا بانتظار ردك')),
              subtitle: context.tr('Open requests', 'افتح الطلبات'),
              onTap: onRequests,
            ),
          );
        },
      ),
      AttendanceList(store: store),
      JsSectionHeader(title: context.tr('Next session', 'الجلسة القادمة')),
      if (next == null)
        JsNotice(
          tone: JsTone.brand,
          icon: Icons.add_circle_outline,
          title: context.tr('No upcoming sessions', 'لا جلسات قادمة'),
          text: context.tr('Create a listing to start receiving bookings.', 'أنشئ عرضًا لتبدأ باستقبال الحجوزات.'),
          action: context.tr('New listing', 'عرض جديد'),
          onAction: onNew,
        )
      else
        _TripCard(trip: next, onTap: () => onOpen(next)),
      const SizedBox(height: 20),
      JsSectionHeader(title: context.tr('This week', 'هذا الأسبوع')),
      if (upcoming.where((t) => t.start.difference(now).inDays < 7).skip(next == null ? 0 : 1).isEmpty)
        JsLabel(context.tr('Nothing else scheduled in the next 7 days.', 'لا شيء آخر مجدول خلال 7 أيام.'), role: JsText.bodyS, color: c.textTertiary),
      for (final t in upcoming.where((t) => t.start.difference(now).inDays < 7).skip(next == null ? 0 : 1))
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('${_date(context, t.start)} · ${context.tr(t.titleEn, t.titleAr)}'),
          subtitle: Padding(padding: const EdgeInsets.only(top: 4), child: Align(alignment: AlignmentDirectional.centerStart, child: _runsBadge(context, t))),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => onOpen(t),
        ),
    ]);
  }
}

Widget _runsBadge(BuildContext context, GroupTrip t) {
  final booked = t.bookedSeats;
  if (!t.published) return JsBadge(context.tr('Paused', 'موقوف'), tone: JsTone.neutral);
  if (booked >= t.capacity) return JsBadge(context.tr('Full', 'مكتمل'), tone: JsTone.info);
  if (booked == 0) return JsBadge(context.tr('No bookings yet', 'لا حجوزات بعد'), tone: JsTone.warning);
  return JsBadge(context.tr('$booked/${t.capacity} booked', '$booked/${t.capacity} محجوز'), tone: JsTone.success);
}

class _TripCard extends StatelessWidget {
  const _TripCard({required this.trip, required this.onTap});
  final GroupTrip trip;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final t = trip;
    return JsCard(
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          JsPhoto(JsImages.forPlace(t.destinationEn), width: 56, height: 56, radius: JsRadius.lg),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              JsLabel(context.tr(t.titleEn, t.titleAr), role: JsText.labelL, maxLines: 2),
              JsLabel('${_date(context, t.start)} · ${context.tr(t.meetingPointEn, t.meetingPointAr)}', role: JsText.bodyS, color: context.js.textSecondary, maxLines: 1),
            ]),
          ),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: JsLabel(context.tr('${t.bookedSeats} of ${t.capacity} seats booked', '${t.bookedSeats} من ${t.capacity} مقاعد محجوزة'), role: JsText.bodyS)),
          _runsBadge(context, t),
        ]),
        const SizedBox(height: 8),
        JsProgress(t.capacity == 0 ? 0 : t.bookedSeats / t.capacity),
        const SizedBox(height: 10),
        OutlinedButton(onPressed: onTap, child: Text(context.tr('Open participants & settings', 'المشاركون والإعدادات'))),
      ]),
    );
  }
}

class _Requests extends StatelessWidget {
  const _Requests();
  @override
  Widget build(BuildContext context) {
    final support = BookingHelpDesk.support;
    if (support != null) return GuideRequestList(support: support);
    return ListView(padding: const EdgeInsets.all(20), children: [
        JsNotice(
          tone: JsTone.info,
          icon: Icons.inbox_outlined,
          title: context.tr('Private requests inbox', 'صندوق الطلبات الخاصة'),
          text: context.tr(
            'Private guide requests arrive here with accept and decline. Sign in with a guide account to see yours.',
            'تصل هنا طلبات الإرشاد الخاص مع القبول والرفض. سجّل الدخول بحساب مرشد لرؤية طلباتك.',
          ),
        ),
        const SizedBox(height: 16),
        JsLabel(context.tr('Group-trip bookings are confirmed automatically and appear under Listings → participants.', 'حجوزات الرحلات الجماعية تُؤكد تلقائيًا وتظهر في العروض ← المشاركون.'),
            role: JsText.bodyS, color: context.js.textSecondary),
      ]);
  }
}

class _Listings extends StatelessWidget {
  const _Listings({required this.trips, required this.onOpen, required this.onNew});
  final TripList trips;
  final ValueChanged<GroupTrip> onOpen;
  final VoidCallback onNew;
  @override
  Widget build(BuildContext context) {
    final list = [...trips.trips]..sort((a, b) => b.start.compareTo(a.start));
    return ListView(padding: const EdgeInsets.all(20), children: [
      FilledButton.icon(onPressed: onNew, icon: const Icon(Icons.add), label: Text(context.tr('New listing', 'عرض جديد'))),
      const SizedBox(height: 16),
      if (list.isEmpty)
        JsLabel(context.tr('No listings yet.', 'لا عروض بعد.'), role: JsText.bodyM, color: context.js.textSecondary)
      else
        for (final t in list) Padding(padding: const EdgeInsets.only(bottom: 12), child: _TripCard(trip: t, onTap: () => onOpen(t))),
    ]);
  }
}

class _Calendar extends StatelessWidget {
  const _Calendar({required this.trips, required this.onOpen});
  final TripList trips;
  final ValueChanged<GroupTrip> onOpen;
  @override
  Widget build(BuildContext context) {
    final byDay = <DateTime, List<GroupTrip>>{};
    for (final t in trips.trips) {
      byDay.putIfAbsent(DateUtils.dateOnly(t.start), () => []).add(t);
    }
    final days = byDay.keys.toList()..sort();
    return ListView(padding: const EdgeInsets.all(20), children: [
      if (days.isEmpty) JsLabel(context.tr('No sessions scheduled.', 'لا جلسات مجدولة.'), role: JsText.bodyM, color: context.js.textSecondary),
      for (final d in days) ...[
        JsLabel(_date(context, d), role: JsText.caps, color: context.js.textTertiary),
        for (final t in byDay[d]!)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event_outlined),
            title: Text(context.tr(t.titleEn, t.titleAr)),
            subtitle: Text('${TimeOfDay.fromDateTime(t.start).format(context)} · ${t.bookedSeats}/${t.capacity}'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => onOpen(t),
          ),
        const SizedBox(height: 8),
      ],
      const SizedBox(height: 8),
      JsLabel(context.tr('Blocking days off needs the availability backend (not deployed yet).', 'حجب أيام العطل يحتاج نظام التوفر (غير منشور بعد).'),
          role: JsText.bodyS, color: context.js.textTertiary),
    ]);
  }
}

class _Earnings extends StatelessWidget {
  const _Earnings({required this.trips});
  final TripList trips;
  @override
  Widget build(BuildContext context) {
    var fils = 0;
    for (final t in trips.trips) {
      fils += t.pricePerSeat.fils * t.bookedSeats;
    }
    final total = Jod.fils(fils);
    return ListView(padding: const EdgeInsets.all(20), children: [
      JsPhaseBanner(context.tr('PILOT · explorers pay you directly. In-app payments and payouts are Phase 2.', 'تجريبي · يدفع المستكشفون لك مباشرة. الدفع داخل التطبيق والتحويلات في المرحلة الثانية.')),
      const SizedBox(height: 16),
      JsCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          JsLabel(context.tr('Expected from booked seats', 'المتوقع من المقاعد المحجوزة'), role: JsText.bodyS, color: context.js.textSecondary),
          JsLabel(total.label(arabic: context.isRtl), role: JsText.h1),
          JsLabel(context.tr('Collected by you, not by JordanSide. Cancellations are not deducted here.', 'تحصّله أنت وليس جوردن سايد. الإلغاءات غير مخصومة هنا.'),
              role: JsText.bodyS, color: context.js.textTertiary),
        ]),
      ),
      const SizedBox(height: 16),
      for (final t in trips.trips.where((t) => t.bookedSeats > 0))
        JsKeyValue(context.tr(t.titleEn, t.titleAr), Jod.fils(t.pricePerSeat.fils * t.bookedSeats).label(arabic: context.isRtl)),
    ]);
  }
}

/// New listing (Figma W6–W8, W13): basics come from the existing trip
/// editor; this step adds the meeting point with the privacy option.
class NewListingScreen extends StatefulWidget {
  const NewListingScreen({super.key, required this.store});
  final BookingStore store;
  @override
  State<NewListingScreen> createState() => _NewListingScreenState();
}

class _NewListingScreenState extends State<NewListingScreen> {
  MeetingPoint _point = const MeetingPoint(exact: LatLng(31.9539, 35.9106), publicName: '');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: JsTopBar(title: context.tr('New listing', 'عرض جديد')),
      body: JsReadableWidth(
        child: ListView(padding: const EdgeInsets.all(20), children: [
          JsLabel(context.tr('Where do guests meet you?', 'أين يلتقي بك الضيوف؟'), role: JsText.h2),
          const SizedBox(height: 4),
          JsLabel(context.tr('Step 1 · meeting point. Next: title, schedule, price and capacity.', 'الخطوة 1 · نقطة اللقاء. التالي: العنوان والموعد والسعر والسعة.'),
              role: JsText.bodyS, color: context.js.textSecondary),
          const SizedBox(height: 16),
          MeetingPointPicker(value: _point, onChanged: (p) => setState(() => _point = p)),
          const SizedBox(height: 8),
          JsLabel(
            context.tr('The meeting point name is copied into the listing. Saving the map pin with the listing needs the listings backend (pending).',
                'يُنسخ اسم نقطة اللقاء إلى العرض. حفظ الدبوس مع العرض يحتاج نظام العروض (قيد الانتظار).'),
            role: JsText.bodyS,
            color: context.js.textTertiary,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => CreateGroupTripScreen(store: widget.store))),
            child: Text(context.tr('Continue', 'متابعة')),
          ),
        ]),
      ),
    );
  }
}
