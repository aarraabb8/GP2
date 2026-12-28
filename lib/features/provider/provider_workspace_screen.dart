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
import '../bookings/screens/check_in_screen.dart';
import '../bookings/screens/guide_trips_screen.dart';
import '../bookings/screens/trip_day_screens.dart';
import '../bookings/models/booking.dart';
import '../cooks/screens/cook_workspace_screen.dart';
import '../experience_requests/screens/local_screens.dart' show TravellerRequestsRow;
import '../rewards/widgets/reward_widgets.dart' show MenuRow;
import '../transport/screens/transport_workspace_screen.dart';
import '../authentication/screens/welcome_screen.dart' show openProviderSignup;
import '../map/data/map_points.dart';
import '../map/widgets/meeting_point_picker.dart';
import 'provider_access.dart';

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

  /// Null for guests and the demo, and until the server answered.
  ProviderAccess? _access;

  /// Private requests to this guide. They are bookings without a listing.
  List<GuideRequest> _requests = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final access = await ProviderAccessDesk.source?.load();
      final t = await _store.myGuideTrips();
      final requests = await BookingHelpDesk.support?.guideRequests() ?? const <GuideRequest>[];
      if (mounted) {
        setState(() {
          _access = access;
          _trips = t;
          _requests = requests;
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

  /// The tools below need an approved guide account. A suspended guide keeps
  /// them, because travellers may already have booked.
  bool get _blocked => switch (_access) {
        null || ProviderAccess.guideApproved || ProviderAccess.guideSuspended => false,
        _ => true,
      };

  Widget _accessNotice(BuildContext context) => switch (_access) {
        ProviderAccess.guidePending => JsNotice(
            tone: JsTone.warning,
            icon: Icons.schedule,
            title: context.tr('Your guide application is under review', 'طلبك كمرشد قيد المراجعة'),
            text: context.tr('An admin checks your documents. You get a notification with the decision, then you can publish trips here.',
                'تراجع الإدارة وثائقك. يصلك إشعار بالقرار، وبعدها تنشر رحلاتك من هنا.'),
          ),
        ProviderAccess.guideRejected => JsNotice(
            tone: JsTone.danger,
            icon: Icons.priority_high,
            title: context.tr('Your guide application was not approved', 'لم تتم الموافقة على طلبك كمرشد'),
            text: context.tr('Open the application to read the reason and send new documents.', 'افتح الطلب لقراءة السبب وإرسال وثائق جديدة.'),
            action: context.tr('Open the application', 'افتح الطلب'),
            onAction: () => openProviderSignup(context),
          ),
        ProviderAccess.partnerPending => JsNotice(
            tone: JsTone.warning,
            icon: Icons.schedule,
            title: context.tr('Your application is under review', 'طلبك قيد المراجعة'),
            text: context.tr('An admin checks your documents. You get a notification with the decision, then your tools open here.',
                'تراجع الإدارة وثائقك. يصلك إشعار بالقرار، وبعدها تفتح أدواتك هنا.'),
            action: context.tr('See my application', 'عرض طلبي'),
            onAction: () => openProviderSignup(context),
          ),
        ProviderAccess.partnerRejected => JsNotice(
            tone: JsTone.danger,
            icon: Icons.priority_high,
            title: context.tr('Your application was not approved', 'لم تتم الموافقة على طلبك'),
            text: context.tr('Open the application to read the reason and send new documents.', 'افتح الطلب لقراءة السبب وإرسال وثائق جديدة.'),
            action: context.tr('Open the application', 'افتح الطلب'),
            onAction: () => openProviderSignup(context),
          ),
        ProviderAccess.partnerSuspended => JsNotice(
            tone: JsTone.danger,
            icon: Icons.block,
            title: context.tr('Your provider account is suspended', 'حساب المزوّد موقوف'),
            text: context.tr('Travellers can’t see your offers. Contact JordanSide support.', 'لا يرى المسافرون عروضك. تواصل مع دعم JordanSide.'),
          ),
        _ => JsNotice(
            tone: JsTone.brand,
            icon: Icons.badge_outlined,
            title: context.tr('Provider mode is for approved providers', 'وضع المزوّد للمزوّدين المعتمدين'),
            text: context.tr('For guides, home cooks and drivers. Apply once with your documents. After an admin approves you, you work from here.',
                'للمرشدين والطبّاخين والسائقين. قدّم طلبك مع وثائقك مرة واحدة، وبعد موافقة الإدارة تعمل من هنا.'),
            action: context.tr('Join as a provider', 'انضم كمزوّد'),
            onAction: () => openProviderSignup(context),
          ),
      };

  @override
  Widget build(BuildContext context) {
    // Approved cooks and drivers have their own tools.
    if (_access == ProviderAccess.foodApproved) return const CookWorkspaceScreen();
    if (_access == ProviderAccess.transportApproved) return const TransportWorkspaceScreen();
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
    } else if (_blocked) {
      return Scaffold(
        backgroundColor: c.canvas,
        appBar: JsTopBar(title: context.tr('Provider mode', 'وضع المزوّد')),
        body: RefreshIndicator(
          onRefresh: _load,
          child: ListView(padding: const EdgeInsets.all(20), children: [_accessNotice(context)]),
        ),
      );
    } else {
      body = RefreshIndicator(
        onRefresh: _load,
        child: switch (_tab) {
          0 => _Today(trips: _trips!, requests: _requests, store: _store, onRequests: () => setState(() => _tab = 1), onOpen: (t) => _push(ManageTripScreen(trip: t, store: _store)), onNew: () => _push(NewListingScreen(store: _store))),
          1 => const _Requests(),
          2 => _Listings(trips: _trips!, onOpen: (t) => _push(ManageTripScreen(trip: t, store: _store)), onNew: () => _push(NewListingScreen(store: _store))),
          3 => _Calendar(trips: _trips!, requests: _requests, onRequests: () => setState(() => _tab = 1), onOpen: (t) => _push(ManageTripScreen(trip: t, store: _store))),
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
        if (_access == ProviderAccess.guideSuspended)
          JsPhaseBanner(context.tr('Your guide account is suspended · travellers can’t see your trips. Contact JordanSide support.',
              'حساب المرشد موقوف · لا يرى المسافرون رحلاتك. تواصل مع دعم JordanSide.')),
        Expanded(child: JsReadableWidth(child: body)),
      ]),
      bottomNavigationBar: NavigationBar(
        backgroundColor: c.navBg,
        indicatorColor: c.accent,
        selectedIndex: _tab,
        onDestinationSelected: (i) {
          setState(() => _tab = i);
          // An answer given under Requests changes Today and Calendar.
          if (i != 1) _load();
        },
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
  const _Today({required this.trips, required this.requests, required this.store, required this.onOpen, required this.onNew, required this.onRequests});
  final VoidCallback onRequests;
  final TripList trips;
  final List<GuideRequest> requests;
  final BookingStore store;
  final ValueChanged<GroupTrip> onOpen;
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final now = store.now();
    final upcoming = trips.trips.where((t) => t.end.isAfter(now)).toList()..sort((a, b) => a.start.compareTo(b.start));
    final next = upcoming.isEmpty ? null : upcoming.first;
    final private = requests.where((r) => r.isScheduled(now)).toList()..sort((a, b) => a.start.compareTo(b.start));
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
      if (requests.where((r) => r.isOpen).length case final open when open > 0)
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: MenuRow(
            icon: Icons.inbox_outlined,
            title: context.tr('$open waiting for your answer', arCount(open, one: 'طلب واحد بانتظار ردك', two: 'طلبان بانتظار ردك', few: 'طلبات بانتظار ردك', many: 'طلبًا بانتظار ردك')),
            subtitle: context.tr('Open requests', 'افتح الطلبات'),
            onTap: onRequests,
          ),
        ),
      const CheckInEntry(),
      AttendanceList(store: store),
      if (private.isNotEmpty) ...[
        JsSectionHeader(title: context.tr('Private trips you accepted', 'رحلات خاصة قبلتها')),
        for (final r in private) _PrivateRow(request: r, onTap: onRequests, withDate: true),
        const SizedBox(height: 12),
      ],
      JsSectionHeader(title: context.tr('Next session', 'الجلسة القادمة')),
      if (next == null && private.isNotEmpty)
        JsLabel(context.tr('No group trip scheduled.', 'لا رحلة جماعية مجدولة.'), role: JsText.bodyS, color: c.textTertiary)
      else if (next == null)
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

/// An accepted private trip in the guide's schedule.
class _PrivateRow extends StatelessWidget {
  const _PrivateRow({required this.request, required this.onTap, this.withDate = false});
  final GuideRequest request;
  final VoidCallback onTap;
  final bool withDate;

  @override
  Widget build(BuildContext context) {
    final time = TimeOfDay.fromDateTime(request.start).format(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.person_pin_circle_outlined),
      title: Text(context.tr(request.titleEn, request.titleAr)),
      subtitle: Text('${withDate ? '${_date(context, request.start)} · ' : ''}$time · ${context.tr('People: ${request.participants}', 'عدد الأشخاص: ${request.participants}')}'),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}

Widget _runsBadge(BuildContext context, GroupTrip t) {
  final booked = t.bookedSeats;
  if (t.reviewStatus == TripReview.pending) return JsBadge(context.tr('Waiting for approval', 'بانتظار الموافقة'), tone: JsTone.warning);
  if (t.reviewStatus == TripReview.rejected) return JsBadge(context.tr('Not approved', 'لم تتم الموافقة'), tone: JsTone.danger);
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
              if (t.reviewStatus == TripReview.rejected && t.reviewNote != null)
                JsLabel('JordanSide: ${bidi(t.reviewNote!)}', role: JsText.bodyS, color: context.js.danger),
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
    if (support != null) {
      return Column(children: [
        const TravellerRequestsRow(padding: EdgeInsets.fromLTRB(20, 16, 20, 0)),
        Expanded(child: GuideRequestList(support: support)),
      ]);
    }
    return ListView(padding: const EdgeInsets.all(20), children: [
        const TravellerRequestsRow(padding: EdgeInsets.only(bottom: 16)),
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
  const _Calendar({required this.trips, required this.requests, required this.onRequests, required this.onOpen});
  final TripList trips;
  final List<GuideRequest> requests;
  final VoidCallback onRequests;
  final ValueChanged<GroupTrip> onOpen;
  @override
  Widget build(BuildContext context) {
    final byDay = <DateTime, List<GroupTrip>>{};
    for (final t in trips.trips) {
      byDay.putIfAbsent(DateUtils.dateOnly(t.start), () => []).add(t);
    }
    final private = <DateTime, List<GuideRequest>>{};
    for (final r in requests.where((r) => r.status == BookingStatus.confirmed || r.status == BookingStatus.completed)) {
      private.putIfAbsent(DateUtils.dateOnly(r.start), () => []).add(r);
    }
    final days = {...byDay.keys, ...private.keys}.toList()..sort();
    return ListView(padding: const EdgeInsets.all(20), children: [
      if (days.isEmpty) JsLabel(context.tr('No sessions scheduled.', 'لا جلسات مجدولة.'), role: JsText.bodyM, color: context.js.textSecondary),
      for (final d in days) ...[
        JsLabel(_date(context, d), role: JsText.caps, color: context.js.textTertiary),
        for (final r in private[d] ?? const <GuideRequest>[]) _PrivateRow(request: r, onTap: onRequests),
        for (final t in byDay[d] ?? const <GroupTrip>[])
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
      JsLabel(context.tr('You can’t block days off yet. Decline a request when you are not free.', 'لا يمكنك حجب أيام العطل بعد. ارفض الطلب عندما لا تكون متاحًا.'),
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
            context.tr('Only the meeting point name is saved with the trip. The map pin is not saved yet.',
                'يُحفظ اسم نقطة اللقاء فقط مع الرحلة. دبوس الخريطة لا يُحفظ بعد.'),
            role: JsText.bodyS,
            color: context.js.textTertiary,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () async {
              // Wait for the form, so the workspace reloads after publishing.
              final nav = Navigator.of(context);
              await nav.push(MaterialPageRoute<void>(builder: (_) => CreateGroupTripScreen(store: widget.store, meetingPoint: _point.publicName.trim())));
              if (mounted) nav.pop();
            },
            child: Text(context.tr('Continue', 'متابعة')),
          ),
        ]),
      ),
    );
  }
}
