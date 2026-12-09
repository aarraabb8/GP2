import 'package:flutter/material.dart';
import '../../bookings/data/booking_store.dart';
import '../../bookings/screens/my_bookings_screen.dart';
import '../../bookings/widgets/booking_widgets.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../plan_trip_sheet.dart';
import '../../../core/widgets/js_components.dart';

import '../../discover/widgets/discover_widgets.dart';
import '../../guides_providers/widgets/guides_widgets.dart';
import '../../missions/screens/trip_history_screen.dart';
import '../data/trip_plan_store.dart';
import '../models/trip_plan.dart';
import 'trip_details_screen.dart';
import '../../../core/theme/js_palette.dart';

/// "Trips" tab — Trips hub (Figma page 12 · PROPOSED T1): one place for
/// Upcoming bookings, Plans saved on this device, and Past trips. Replaces the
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
  int tab = 0;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await Future.wait([store.ensureLoaded(), bookings.ensureLoaded()]);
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
          listenable: Listenable.merge([store, bookings]),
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
              return k == BookingBucket.completed || k == BookingBucket.cancelled;
            }).toList()
              ..sort((a, b) => b.start.compareTo(a.start));
            final labels = [
              '${context.tr('Upcoming', 'القادمة')} (${upcoming.length})',
              '${context.tr('Plans', 'الخطط')} (${store.plans.length})',
              context.tr('Past', 'السابقة'),
            ];
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              children: [
                JsLabel(context.tr('Trips', 'رحلاتي'), role: JsText.h1),
                const SizedBox(height: 4),
                JsLabel(
                  context.tr('What you are planning, have booked and have done.', 'ما تخطّط له وما حجزته وما أنجزته.'),
                  role: JsText.bodyS,
                  color: c.textSecondary,
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => showPlanTripSheet(context),
                    icon: const Icon(Icons.add),
                    label: Text(context.tr('Plan a trip', 'خطّط رحلة')),
                  ),
                ),
                const SizedBox(height: 16),
                _Tabs(selected: tab, labels: labels, onChanged: (i) => setState(() => tab = i)),
                const SizedBox(height: 16),
                if (loading)
                  const Padding(padding: EdgeInsets.only(top: 60), child: Center(child: CircularProgressIndicator()))
                else if (tab == 0) ...[
                  if (upcoming.isEmpty)
                    StateMessage(
                      icon: Icons.luggage_outlined,
                      title: context.tr('No upcoming trips', 'لا رحلات قادمة'),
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
                ] else ...[
                  _LinkTile(
                    icon: Icons.photo_library_outlined,
                    title: context.tr('Trip history', 'سجل الرحلات'),
                    subtitle: context.tr('Your private mission photos', 'صور مهماتك الخاصة'),
                    trailing: Icons.lock_outline,
                    onTap: () => gpOpen(context, const TripHistoryScreen()),
                  ),
                  const SizedBox(height: 12),
                  if (past.isEmpty)
                    StateMessage(
                      icon: Icons.verified_outlined,
                      title: context.tr('No past trips yet', 'لا رحلات سابقة بعد'),
                      body: context.tr('Completed and cancelled bookings appear here.', 'تظهر هنا الحجوزات المكتملة والملغاة.'),
                    ),
                  for (final b in past)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: BookingTile(booking: b, onTap: () => _openBooking(b.id)),
                    ),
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
    final date = plan.date;
    final when = date == null
        ? 'Date not set'
        : '${date.day} ${_month(date.month)} ${date.year}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: JsPalette.surface,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        elevation: 0,
        child: InkWell(
          onTap: () => gpOpen(context, TripDetailsScreen(planId: plan.id)),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: gpLine),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspectRatio(
                  aspectRatio: 16 / 7,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      tripImage(plan.image),
                      const Positioned(
                        top: 12,
                        left: 12,
                        child: LocalPlanBadge(),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      gpTitle(plan.title, size: 19),
                      const SizedBox(height: 6),
                      gpText(
                        '$when · ${plan.people} '
                        '${plan.people == 1 ? 'person' : 'people'} · '
                        '${plan.items.length} '
                        '${plan.items.length == 1 ? 'service' : 'services'}',
                        color: gpSoft,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          gpText('Estimated total', color: gpSoft),
                          const Spacer(),
                          gpText(
                            'JOD ${plan.total}',
                            size: 16,
                            weight: FontWeight.bold,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Small pill telling the user a plan is only saved locally.
class LocalPlanBadge extends StatelessWidget {
  const LocalPlanBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: JsPalette.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.phone_android, size: 12, color: gpInk),
          SizedBox(width: 4),
          Text(
            'Saved on device · not booked',
            style: TextStyle(
              fontSize: 10,
              color: gpInk,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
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
  return Image.asset(
    path,
    fit: BoxFit.cover,
    errorBuilder: (_, __, ___) => tripImage(null),
  );
}

String _month(int m) => const [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ][m - 1];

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
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: JsPalette.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == selected ? JsPalette.surface : Colors.transparent,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    labels[i],
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          i == selected ? FontWeight.w700 : FontWeight.w500,
                      color: i == selected ? gpInk : gpSoft,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
