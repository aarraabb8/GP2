import 'package:flutter/material.dart';
import '../trip_actions.dart' show planTitle;
import '../../bookings/data/booking_store.dart';
import '../../../core/data/live_service.dart';
import '../../activities/data/activity_store.dart';
import '../../activities/screens/activity_screens.dart' show ActivityTile;
import '../../cooks/data/cook_store.dart';
import '../../cooks/models/cook.dart';
import '../../cooks/screens/cook_screens.dart' show FoodOrderTile;
import '../../experience_requests/data/experience_store.dart';
import '../../experience_requests/models/experience_request.dart';
import '../../experience_requests/screens/traveller_screens.dart' show ExperienceRequestTile;
import '../../bookings/models/booking.dart' show BookingSource;
import '../../bookings/screens/my_bookings_screen.dart';
import '../../bookings/screens/trip_day_screens.dart';
import '../../impact/data/impact_store.dart';
import '../../impact/screens/impact_screen.dart';
import '../../transport/data/ride_store.dart';
import '../../transport/models/ride.dart';
import '../../transport/screens/ride_screens.dart';
import '../../bookings/widgets/booking_widgets.dart';
import '../../../core/navigation/root_shell.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../plan_trip_sheet.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/js_image.dart';
import '../../../core/widgets/v5_kit.dart';

import '../../discover/widgets/discover_widgets.dart';
import '../../guides_providers/widgets/guides_widgets.dart';
import '../../missions/screens/offline_maps_screen.dart';
import '../../missions/screens/trip_history_screen.dart';
import '../data/trip_plan_store.dart';
import '../models/trip_plan.dart';
import 'trip_details_screen.dart';
import '../../../core/theme/js_palette.dart';

/// "Trips" tab — Trips hub (Figma page 12 · PROPOSED T1): one place for
/// Upcoming bookings, Plans saved on this device, Past trips, and everything
/// Cancelled (Figma V5, page 56, B1). Replaces the
/// separate V1 "My trips" (D17–D19) and V3 "My bookings" lists as the entry;
/// the full bookings screen stays one tap away.
class MyTripsScreen extends StatefulWidget {
  const MyTripsScreen({super.key});

  @override
  State<MyTripsScreen> createState() => _MyTripsScreenState();
}

class _MyTripsScreenState extends State<MyTripsScreen> {
  final store = TripPlanStore.instance;
  final bookings = BookingStore.instance;

  final rides = RideStore.instance;
  final cooks = CookStore.instance;
  final activities = ActivityStore.instance;
  final experiences = ExperienceStore.instance;
  final impact = ImpactStore.instance;
  int tab = 0;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  int? _shellTab;

  /// The tab stays alive in the shell: read the bookings again when it is shown.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tab = RootShellScope.maybeOf(context)?.index;
    if (_shellTab != null && _shellTab != tab && tab == RootTab.trips.index) _reload();
    _shellTab = tab;
  }

  /// Reads everything on this page again: on opening the tab, on pulling the
  /// list down, and from the "could not load" line.
  Future<void> _reload() => Future.wait([
        store.ensureLoaded(),
        bookings.reload(),
        rides.ensureLoaded(),
        cooks.ensureLoaded(),
        activities.ensureLoaded(),
        experiences.ensureLoaded(),
        impact.ensureLoaded(),
      ]);

  /// Whether something on this page could not be read.
  bool get _incomplete =>
      bookings.loadFailed || [rides.failure, cooks.failure, activities.failure, experiences.failure].any((f) => f != null);

  Future<void> _load() async {
    // The list does not wait for the extras: they show when they come.
    final extras = [rides.ensureLoaded(), cooks.ensureLoaded(), activities.ensureLoaded(), experiences.ensureLoaded(), impact.ensureLoaded()];
    await Future.wait([store.ensureLoaded(), bookings.ensureLoaded(), if (ServerCalls.source == null) ...extras]);
    if (mounted) setState(() => loading = false);
  }

  void _openBooking(String id) => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => BookingDetailScreen(bookingId: id, store: bookings)),
      );

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Scaffold(
      backgroundColor: c.canvas,
      bottomNavigationBar: DiscoverNav(selected: 3, onTap: (_) {}),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([store, bookings, rides, cooks, activities, experiences, impact]),
          builder: (context, _) {
            final now = bookings.now();
            final all = bookings.bookings;
            final upcoming = all.where((b) {
              final k = bookingBucket(b, now);
              return k == BookingBucket.upcoming || k == BookingBucket.pending;
            }).toList()
              ..sort((a, b) => a.start.compareTo(b.start));
            final past = all.where((b) {
              final k = bookingBucket(b, now);
              return k == BookingBucket.completed;
            }).toList()
              ..sort((a, b) => b.start.compareTo(a.start));
            final cancelled = [for (final b in all) if (bookingBucket(b, now) == BookingBucket.cancelled) b];
            // Called off, refused, or never answered in time.
            bool rideOff(Ride r) => r.status == RideStatus.cancelled || r.status == RideStatus.declined || r.status == RideStatus.waiting;
            bool foodOff(FoodOrder o) => o.status == FoodStatus.cancelled || o.status == FoodStatus.declined || o.status == FoodStatus.waiting;
            final rideSoon = [
              for (final r in rides.visitorRides)
                if (r.isWaiting(now) || r.isActive) r,
            ];
            final ridePast = [
              for (final r in rides.visitorRides.reversed)
                if (!r.isWaiting(now) && !r.isActive) r,
            ];
            final rideGone = [for (final r in ridePast) if (rideOff(r)) r];
            ridePast.removeWhere(rideOff);
            bool foodOpen(FoodOrder o) => o.isWaiting(now) || o.isActive;
            final foodSoon = [for (final o in cooks.visitorOrders) if (foodOpen(o)) o];
            final foodPast = [for (final o in cooks.visitorOrders) if (!foodOpen(o) && !foodOff(o)) o];
            final foodGone = [for (final o in cooks.visitorOrders) if (!foodOpen(o) && foodOff(o)) o];
            final joinedSoon = [for (final a in activities.joined) if (!a.isCancelled && a.ends.isAfter(now)) a]..sort((a, b) => a.starts.compareTo(b.starts));
            final joinedPast = [for (final a in activities.joined) if (!a.isCancelled && !a.ends.isAfter(now)) a];
            final joinedGone = [for (final a in activities.joined) if (a.isCancelled) a];
            // Samples stay out of the person's own trips.
            final asked = experiences.live ? experiences.requests : const <ExperienceRequest>[];
            final askedSoon = [for (final r in asked) if (r.isActive) r];
            final askedPast = [for (final r in asked) if (r.status == RequestStatus.completed) r];
            final askedGone = [for (final r in asked) if (!r.isActive && r.status != RequestStatus.completed) r];
            final gone = cancelled.length + rideGone.length + foodGone.length + joinedGone.length + activities.left.length + askedGone.length + store.deletedPlans.length;
            final labels = [
              '${context.tr('Upcoming', 'القادمة')} · ${upcoming.length + rideSoon.length + foodSoon.length + joinedSoon.length + askedSoon.length}',
              '${context.tr('Plans', 'الخطط')} · ${store.plans.length}',
              '${context.tr('Past', 'السابقة')} · ${past.length + ridePast.length + foodPast.length + joinedPast.length + askedPast.length}',
              '${context.tr('Cancelled', 'الملغاة')} · $gone',
            ];
            return RefreshIndicator(
              onRefresh: _reload,
              child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              children: [
                Row(children: [
                  Expanded(child: JsLabel(context.tr('My bookings', 'حجوزاتي'), role: JsText.h2)),
                  IconButton.filledTonal(
                    tooltip: context.tr('Plan a trip', 'خطّط رحلة'),
                    onPressed: () => showPlanTripSheet(context),
                    icon: const Icon(Icons.add),
                  ),
                ]),
                const SizedBox(height: 12),
                _Tabs(selected: tab, labels: labels, onChanged: (i) => setState(() => tab = i)),
                const SizedBox(height: 16),
                if (!loading && _incomplete) ...[
                  _LinkTile(
                    icon: Icons.cloud_off_outlined,
                    title: context.tr('The list may not be complete', 'ممكن القائمة مش كاملة'),
                    subtitle: context.tr('JordanSide could not be reached. Tap to try again.', 'ما قدرنا نوصل لـ JordanSide. اضغط وجرّب مرة ثانية.'),
                    trailing: Icons.refresh,
                    onTap: _reload,
                  ),
                  const SizedBox(height: 12),
                ],
                if (tab < 2) ...[
                  _LinkTile(
                    icon: Icons.download_for_offline_outlined,
                    title: context.tr('Trip maps without internet', 'خرائط رحلاتك بدون نت'),
                    subtitle: context.tr('Download the road and the stamp places', 'نزّل الطريق وأماكن الأختام'),
                    trailing: Icons.chevron_right,
                    onTap: () => gpOpen(context, const OfflineMapsScreen()),
                  ),
                  const SizedBox(height: 12),
                ],
                // A trip that has begun counts as past, so its code needs its own way in.
                for (final b in all)
                  if (b.source == BookingSource.server && b.isOn && now.isAfter(b.start.subtract(const Duration(hours: 24))) && now.isBefore(b.start.add(const Duration(hours: 12))))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _LinkTile(
                        icon: Icons.confirmation_number_outlined,
                        title: context.tr(b.titleEn, b.titleAr),
                        subtitle: context.tr('Around now · open it for your trip day', 'موعدها قريب · افتحها ليوم الرحلة'),
                        trailing: Icons.chevron_right,
                        onTap: () => _openBooking(b.id),
                      ),
                    ),
                // Trips and rides that wait for the traveller come first.
                for (final b in all)
                  if (bookings.awaitsTraveller(b)) TripDayNotice(booking: b, store: bookings),
                for (final r in rides.visitorRides)
                  if (r.status == RideStatus.marked) RideDoneNotice(ride: r),
                if (loading)
                  const Padding(padding: EdgeInsets.only(top: 60), child: Center(child: CircularProgressIndicator()))
                else if (tab == 0) ...[
                  if (upcoming.isEmpty && rideSoon.isEmpty && foodSoon.isEmpty && joinedSoon.isEmpty && askedSoon.isEmpty)
                    StateMessage(
                      icon: Icons.luggage_outlined,
                      title: bookings.loadFailed
                          ? context.tr('Your trips could not be read', 'ما قدرنا نقرأ رحلاتك')
                          : context.tr('No upcoming trips', 'لا رحلات قادمة'),
                      body: context.tr('Join a group trip, request a private guide or build your own plan.',
                          'انضم إلى رحلة جماعية أو اطلب مرشدًا خاصًا أو خطّط رحلتك بنفسك.'),
                      action: context.tr('Plan a trip', 'خطّط رحلة'),
                      onAction: () => showPlanTripSheet(context),
                    ),
                  for (final b in upcoming)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: BookingTile(booking: b, onTap: () => _openBooking(b.id)),
                    ),
                  for (final a in joinedSoon) Padding(padding: const EdgeInsets.only(bottom: 12), child: ActivityTile(activity: a, badge: JsBadge(context.tr('You joined', 'أنت مشترك'), tone: JsTone.success))),
                  for (final r in rideSoon) Padding(padding: const EdgeInsets.only(bottom: 12), child: RideTile(ride: r)),
                  for (final o in foodSoon) Padding(padding: const EdgeInsets.only(bottom: 12), child: FoodOrderTile(order: o)),
                  for (final r in askedSoon) Padding(padding: const EdgeInsets.only(bottom: 12), child: ExperienceRequestTile(request: r)),
                ] else if (tab == 1) ...[
                  if (store.plans.isEmpty)
                    StateMessage(
                      icon: Icons.map_outlined,
                      title: context.tr('No trip plans yet', 'لا خطط رحلات بعد'),
                      body: context.tr('Plans are saved on this device. Nothing is booked until you book it.',
                          'تُحفظ الخطط على هذا الجهاز. لا شيء يُحجز حتى تحجزه.'),
                      action: context.tr('Plan a trip', 'خطّط رحلة'),
                      onAction: () => showPlanTripSheet(context),
                    ),
                  ...store.plans.map((plan) => _TripCard(plan: plan)),
                ] else if (tab == 3) ...[
                  if (gone == 0)
                    StateMessage(
                      icon: Icons.event_busy_outlined,
                      title: context.tr('Nothing cancelled', 'ما في إشي ملغي'),
                      body: context.tr('What you cancel, leave or delete shows here.', 'اللي بتلغيه أو بتطلع منه أو بتحذفه بيظهر هون.'),
                    ),
                  for (final b in cancelled..sort((a, b) => b.start.compareTo(a.start)))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: BookingTile(booking: b, onTap: () => _openBooking(b.id)),
                    ),
                  for (final a in joinedGone)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: ActivityTile(activity: a, badge: JsBadge(context.tr('Cancelled by the group', 'لغاها القروب'), tone: JsTone.danger)),
                    ),
                  for (final a in activities.left)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: ActivityTile(activity: a, badge: JsBadge(context.tr('You left', 'طلعت منه'))),
                    ),
                  for (final r in rideGone) Padding(padding: const EdgeInsets.only(bottom: 12), child: RideTile(ride: r)),
                  for (final o in foodGone) Padding(padding: const EdgeInsets.only(bottom: 12), child: FoodOrderTile(order: o)),
                  for (final r in askedGone) Padding(padding: const EdgeInsets.only(bottom: 12), child: ExperienceRequestTile(request: r)),
                  for (final p in store.deletedPlans) _DeletedPlanCard(plan: p, onRestored: () => setState(() => tab = 1)),
                ] else ...[
                  if (impact.items.isNotEmpty) ...[
                    _LinkTile(
                      icon: Icons.volunteer_activism_outlined,
                      title: context.tr('Your local impact', 'أثر رحلتك'),
                      subtitle: localsText(context, impact.people.length),
                      trailing: Icons.chevron_right,
                      onTap: () => gpOpen(context, const ImpactScreen()),
                    ),
                    const SizedBox(height: 12),
                  ],
                  _LinkTile(
                    icon: Icons.photo_library_outlined,
                    title: context.tr('Trip history', 'سجل الرحلات'),
                    subtitle: context.tr('Your private mission photos', 'صور مهماتك الخاصة'),
                    trailing: Icons.lock_outline,
                    onTap: () => gpOpen(context, const TripHistoryScreen()),
                  ),
                  const SizedBox(height: 12),
                  if (past.isEmpty && ridePast.isEmpty && foodPast.isEmpty && joinedPast.isEmpty && askedPast.isEmpty)
                    StateMessage(
                      icon: Icons.verified_outlined,
                      title: context.tr('No past trips yet', 'لا رحلات سابقة بعد'),
                      body: context.tr('Finished bookings appear here.', 'الحجوزات اللي خلصت بتظهر هون.'),
                    ),
                  for (final b in past)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: BookingTile(booking: b, onTap: () => _openBooking(b.id)),
                    ),
                  for (final a in joinedPast)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: ActivityTile(
                        activity: a,
                        badge: a.attended == true
                            ? JsBadge(context.tr('Attended', 'حضرتها'), tone: JsTone.success)
                            : JsBadge(context.tr('Finished', 'انتهت')),
                      ),
                    ),
                  for (final r in ridePast) Padding(padding: const EdgeInsets.only(bottom: 12), child: RideTile(ride: r)),
                  for (final o in foodPast) Padding(padding: const EdgeInsets.only(bottom: 12), child: FoodOrderTile(order: o)),
                  for (final r in askedPast) Padding(padding: const EdgeInsets.only(bottom: 12), child: ExperienceRequestTile(request: r)),
                ],
                const SizedBox(height: 8),
                Center(
                  child: TextButton.icon(
                    onPressed: () => gpOpen(context, const MyBookingsScreen()),
                    icon: const Icon(Icons.confirmation_number_outlined, size: 18),
                    label: Text(context.tr('All bookings, cancellations & refunds', 'كل الحجوزات والإلغاءات والمبالغ المستردة')),
                  ),
                ),
              ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _LinkTile extends StatelessWidget {
  const _LinkTile({required this.icon, required this.title, required this.subtitle, required this.onTap, this.trailing});
  final IconData icon;
  final String title, subtitle;
  final IconData? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(JsRadius.xl), side: BorderSide(color: c.border)),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(JsRadius.xl)),
        leading: Icon(icon, color: c.textBrand),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: trailing == null ? null : Icon(trailing, size: 18),
        onTap: onTap,
      ),
    );
  }
}

class _TripCard extends StatelessWidget {
  const _TripCard({required this.plan});

  final TripPlan plan;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final date = plan.date;
    final when = date == null ? context.tr('Date not set', 'التاريخ غير محدد') : jsDate(context, date);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: c.oliveTint,
        borderRadius: BorderRadius.circular(JsRadius.xl),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => gpOpen(context, TripDetailsScreen(planId: plan.id)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Icon(Icons.route_outlined, color: c.textBrand),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  JsLabel(context.tr('Your plan: ${plan.title}', 'خطتك: ${bidi(planTitle(context, plan.title))}'), role: JsText.labelL, maxLines: 2),
                  const SizedBox(height: 2),
                  JsLabel(
                    '$when · ${context.tr(plan.people == 1 ? '1 person' : '${plan.people} people', arCount(plan.people, one: 'شخص واحد', two: 'شخصان', few: 'أشخاص', many: 'شخصًا'))} · ${context.tr(plan.items.length == 1 ? '1 stop' : '${plan.items.length} stops', arCount(plan.items.length, one: 'محطة واحدة', two: 'محطتان', few: 'محطات', many: 'محطة'))}',
                    role: JsText.bodyS,
                    color: c.textSecondary,
                  ),
                  const SizedBox(height: 6),
                  const LocalPlanBadge(),
                ]),
              ),
              Icon(Icons.chevron_right, color: c.textBrand),
            ]),
          ),
        ),
      ),
    );
  }
}

/// A plan the user deleted: it can come back, or go for good.
class _DeletedPlanCard extends StatelessWidget {
  const _DeletedPlanCard({required this.plan, required this.onRestored});
  final TripPlan plan;
  final VoidCallback onRestored;

  @override
  Widget build(BuildContext context) {
    final store = TripPlanStore.instance;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: JsCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          JsLabel(context.tr('Your plan: ${plan.title}', 'خطتك: ${bidi(planTitle(context, plan.title))}'), role: JsText.labelL, maxLines: 2),
          const SizedBox(height: 6),
          JsBadge(context.tr('Plan deleted', 'خطة محذوفة')),
          Wrap(spacing: 4, children: [
            TextButton.icon(
              onPressed: () async {
                await store.restore(plan.id);
                onRestored();
              },
              icon: const Icon(Icons.undo, size: 18),
              label: Text(context.tr('Bring it back', 'رجّعها')),
            ),
            TextButton(
              onPressed: () => store.forget(plan.id),
              style: TextButton.styleFrom(foregroundColor: context.js.danger),
              child: Text(context.tr('Delete for good', 'احذفها نهائيًا')),
            ),
          ]),
        ]),
      ),
    );
  }
}

/// Small pill telling the user a plan is only saved locally.
class LocalPlanBadge extends StatelessWidget {
  const LocalPlanBadge({super.key});

  @override
  Widget build(BuildContext context) =>
      JsBadge(context.tr('Saved on device · not booked', 'محفوظة على الجهاز · غير محجوزة'), icon: Icons.phone_android);
}

/// Trip cover image, or a sand-toned placeholder when there is none.
Widget tripImage(String? path) {
  if (path == null) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [JsPalette.surfaceAlt, Color(0xFFD9B98F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Icon(Icons.landscape_outlined, color: Colors.white, size: 42),
      ),
    );
  }
  return Image(
    image: jsImageProvider(path),
    fit: BoxFit.cover,
    errorBuilder: (_, __, ___) => tripImage(null),
  );
}

class _Tabs extends StatelessWidget {
  const _Tabs({
    required this.selected,
    required this.labels,
    required this.onChanged,
  });

  final int selected;
  final List<String> labels;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: c.surfaceAlt, borderRadius: BorderRadius.circular(JsRadius.lg + 2)),
      // Four names do not always fit on a small phone or in big text: then the
      // row slides instead of cutting them.
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: box.maxWidth),
            child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var i = 0; i < labels.length; i++)
              Semantics(
                button: true,
                selected: i == selected,
                // A name that is half hidden slides into view when it is chosen.
                child: Builder(builder: (tab) => GestureDetector(
                  onTap: () {
                    onChanged(i);
                    Scrollable.ensureVisible(tab, alignment: .5, duration: const Duration(milliseconds: 180));
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    constraints: const BoxConstraints(minHeight: 40),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
                    decoration: BoxDecoration(
                      color: i == selected ? c.surface : Colors.transparent,
                      borderRadius: BorderRadius.circular(JsRadius.lg - 1),
                    ),
                    child: JsLabel(labels[i], role: JsText.labelM, color: i == selected ? c.textPrimary : c.textSecondary, maxLines: 1),
                  ),
                )),
              ),
        ],
            ),
          ),
        ),
      ),
    );
  }
}
