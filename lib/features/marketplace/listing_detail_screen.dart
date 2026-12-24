import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../core/theme/js_colors.dart';
import '../../core/theme/js_typography.dart';
import '../../core/widgets/js_back_button.dart';
import '../../core/widgets/js_components.dart';
import '../../core/widgets/v5_kit.dart';
import '../../core/demo/demo_mode.dart';
import '../bookings/data/booking_store.dart';
import '../bookings/models/family_suitability.dart';
import '../bookings/models/group_trip.dart';
import '../bookings/models/money.dart';
import '../bookings/screens/group_trips_screen.dart' show GroupBookingScreen;
import '../map/data/map_points.dart';
import '../map/widgets/js_map.dart';
import '../planner/demo_listing_text.dart';
import '../planner/engine/planner_models.dart';

/// Listing detail (Figma V5 · M2 / M5 / M12).
///
/// Shows a marketplace listing: photo, type, title, key facts, the
/// organizer, date choice by session with seats left, what's included,
/// cancellation policy and an approximate meeting area. In the demo a sample
/// listing is booked on the device like the other sample trips. Real requests
/// need the marketplace backend, so elsewhere the button says so.
class ListingDetailScreen extends StatefulWidget {
  const ListingDetailScreen({super.key, required this.listing, this.onSeeInPlan});
  final Listing listing;
  final VoidCallback? onSeeInPlan;

  @override
  State<ListingDetailScreen> createState() => _ListingDetailScreenState();
}

class _ListingDetailScreenState extends State<ListingDetailScreen> {
  int _session = 0;

  Listing get l => widget.listing;

  String _type(BuildContext context) => switch (l.type) {
        ListingType.groupTrip => context.tr('Group trip', 'رحلة جماعية'),
        ListingType.privateTour => context.tr('Private tour', 'جولة خاصة'),
        ListingType.experience => context.tr('Experience', 'تجربة'),
      };

  static String _tripId(Listing l, ListingSession s) =>
      'listing-${l.id}-${s.date.year}${s.date.month.toString().padLeft(2, '0')}${s.date.day.toString().padLeft(2, '0')}-${s.startMinute}';

  int _left(ListingSession s) => (s.seatsLeft - BookingStore.instance.demoSeatsTaken(_tripId(l, s))).clamp(0, s.seatsLeft);

  /// DEMO: the chosen date as a sample trip, so it goes through the same
  /// booking steps as every other sample trip.
  GroupTrip _asTrip(ListingSession s) {
    final start = DateTime(s.date.year, s.date.month, s.date.day, s.startMinute ~/ 60, s.startMinute % 60);
    return GroupTrip(
      id: _tripId(l, s),
      titleEn: l.titleEn,
      titleAr: demoListingAr(l.titleEn) ?? l.titleEn,
      destinationEn: l.town.nameEn,
      destinationAr: l.town.nameAr,
      guideName: l.providerName,
      start: start,
      end: start.add(Duration(minutes: l.durationMinutes)),
      meetingPointEn: l.town.nameEn,
      meetingPointAr: l.town.nameAr,
      capacity: s.seatsLeft,
      bookedSeats: 0,
      pricePerSeat: Jod.fils((l.pricePerPersonJod * 1000).round()),
      family: FamilySuitability(childrenAllowed: true, familyFriendly: false, minimumAge: l.minAge > 0 ? l.minAge : null),
      isSample: true,
    );
  }

  Future<void> _request() async {
    if (l.isDemo && DemoMode.isActive && l.sessions.isNotEmpty) {
      final store = BookingStore.instance;
      final navigator = Navigator.of(context);
      await store.ensureLoaded();
      final trip = store.demoOpenListing(_asTrip(l.sessions[_session]));
      await navigator.push(MaterialPageRoute<void>(builder: (_) => GroupBookingScreen(trip: trip, store: store)));
      if (mounted) setState(() {});
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('This is a demo listing', 'هذا عرض تجريبي')),
        content: Text(ctx.tr(
          'Booking requests go to guides and hosts approved by JordanSide. The marketplace backend is not connected yet, so no request was sent and nothing was booked.',
          'طلبات الحجز تذهب إلى مرشدين ومضيفين معتمدين من جوردن سايد. نظام السوق غير متصل بعد، لذلك لم يُرسل أي طلب ولم يُحجز شيء.',
        )),
        actions: [
          if (widget.onSeeInPlan != null)
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pop(context);
                widget.onSeeInPlan!();
              },
              child: Text(ctx.tr('See it in a plan', 'شاهدها ضمن خطة')),
            ),
          FilledButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('OK', 'حسنًا'))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final hours = (l.durationMinutes / 60);
    final sessions = l.sessions.take(6).toList();
    final centre = LatLng(l.town.lat, l.town.lng);
    return Scaffold(
      backgroundColor: c.canvas,
      body: Column(children: [
        Expanded(
          child: CustomScrollView(slivers: [
            SliverAppBar(
              expandedHeight: 280,
              pinned: true,
              backgroundColor: c.canvas,
              leading: const Padding(padding: EdgeInsets.all(6), child: JsBackButton(onDark: true)),
              flexibleSpace: FlexibleSpaceBar(
                background: Image.asset(JsImages.forPlace(l.town.nameEn), fit: BoxFit.cover, excludeFromSemantics: true),
              ),
            ),
            SliverToBoxAdapter(
              child: JsReadableWidth(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Wrap(spacing: 8, runSpacing: 6, children: [
                      JsBadge(_type(context), tone: JsTone.brand),
                      if (l.isDemo) JsBadge(context.tr('Sample content', 'محتوى تجريبي'), tone: JsTone.warning),
                    ]),
                    const SizedBox(height: 10),
                    JsLabel(listingText(context, l.titleEn), role: JsText.h1),
                    const SizedBox(height: 8),
                    JsIconLine(Icons.place_outlined, context.tr(l.town.nameEn, l.town.nameAr)),
                    const SizedBox(height: 16),
                    Row(children: [
                      _Fact(icon: Icons.schedule, value: context.tr('${hours.toStringAsFixed(hours % 1 == 0 ? 0 : 1)} hours', '${hours.toStringAsFixed(hours % 1 == 0 ? 0 : 1)} ساعات'), label: context.tr('Duration', 'المدة')),
                      const SizedBox(width: 8),
                      _Fact(icon: Icons.groups_2_outlined, value: l.minAge > 0 ? '${l.minAge}+' : context.tr('All ages', 'كل الأعمار'), label: context.tr('Age', 'العمر')),
                      const SizedBox(width: 8),
                      _Fact(icon: Icons.payments_outlined, value: jodText(context, l.pricePerPersonJod.toStringAsFixed(0)), label: context.tr('per person', 'للشخص')),
                    ]),
                    const SizedBox(height: 24),
                    JsLabel(context.tr('Your organizer', 'المنظّم'), role: JsText.h3),
                    const SizedBox(height: 8),
                    JsCard(
                      child: Row(children: [
                        JsAvatar(l.providerName, size: 48),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            JsLabel(listingText(context, l.providerName), role: JsText.labelL),
                            const SizedBox(height: 4),
                            // A sample organizer was never checked by anyone.
                            if (l.isDemo)
                              JsBadge(context.tr('Sample · documents not checked', 'عيّنة · لم يُتحقَّق من الوثائق'), tone: JsTone.neutral)
                            else
                              JsBadge(
                                l.providerApproved ? context.tr('Documents checked', 'تم التحقق من الوثائق') : context.tr('Not yet approved', 'لم يُعتمد بعد'),
                                tone: l.providerApproved ? JsTone.success : JsTone.warning,
                              ),
                          ]),
                        ),
                      ]),
                    ),
                    if (sessions.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      JsLabel(context.tr('Choose a date', 'اختر موعدًا'), role: JsText.h3),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 84,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: sessions.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (context, i) {
                            final s = sessions[i];
                            final sel = i == _session;
                            final left = _left(s);
                            final full = left <= 0;
                            return Semantics(
                              button: true,
                              selected: sel,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(JsRadius.lg),
                                onTap: full ? null : () => setState(() => _session = i),
                                child: Container(
                                  width: 96,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: sel ? c.primary : c.surface,
                                    borderRadius: BorderRadius.circular(JsRadius.lg),
                                    border: Border.all(color: sel ? c.primary : c.border),
                                  ),
                                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                                    JsLabel(jsShortDate(context, s.date), role: JsText.labelL, color: sel ? c.textOnBrand : (full ? c.textDisabled : c.textPrimary)),
                                    JsLabel(TimeOfDay(hour: s.startMinute ~/ 60, minute: s.startMinute % 60).format(context), role: JsText.bodyS, color: sel ? c.textOnBrand : c.textSecondary),
                                    JsLabel(full ? context.tr('Full', 'مكتمل') : context.tr('$left left', 'بقي $left'),
                                        role: JsText.labelM, color: sel ? c.textOnBrand : (full ? c.textDisabled : c.warning)),
                                  ]),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    JsLabel(context.tr('Good to know', 'معلومات مهمة'), role: JsText.h3),
                    JsKeyValue(context.tr('Allergies', 'الحساسية'),
                        l.cannotAccommodate == null
                            ? context.tr('Not declared — ask before booking', 'غير مصرّح — اسأل قبل الحجز')
                            : l.cannotAccommodate!.isEmpty
                                ? context.tr('Organizer can accommodate', 'المنظّم يستطيع التكيّف')
                                : context.tr('Cannot accommodate: ${l.cannotAccommodate!.map((a) => a.name).join(', ')}', 'لا يستطيع: ${l.cannotAccommodate!.map((a) => a.name).join(', ')}'),
                        icon: Icons.health_and_safety_outlined),
                    JsKeyValue(context.tr('Minimum age', 'الحد الأدنى للعمر'), l.minAge == 0 ? context.tr('None', 'لا يوجد') : '${l.minAge}', icon: Icons.child_care_outlined, divider: false),
                    const SizedBox(height: 16),
                    JsNotice(
                      tone: JsTone.neutral,
                      title: context.tr('Cancellation', 'الإلغاء'),
                      text: context.tr('Free cancellation up to 24 h before. If the organizer cancels, you are told at once.', 'إلغاء مجاني حتى 24 ساعة قبل الموعد. إذا ألغى المنظّم تُبلَّغ فورًا.'),
                    ),
                    const SizedBox(height: 24),
                    JsLabel(context.tr('Where you’ll meet', 'مكان اللقاء'), role: JsText.h3),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(JsRadius.xl),
                      child: SizedBox(
                        height: 200,
                        child: JsMap(
                          initialCenter: centre,
                          initialZoom: 13,
                          interactive: false,
                          areas: [(MeetingPoint.snapToGrid(centre), MeetingPoint.areaRadiusMeters)],
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    JsLabel(context.tr('Approximate area. The exact meeting point is shared after the organizer accepts your request.', 'منطقة تقريبية. يُشارك مكان اللقاء الدقيق بعد قبول المنظّم لطلبك.'),
                        role: JsText.bodyS, color: c.textTertiary),
                  ]),
                ),
              ),
            ),
          ]),
        ),
        // Bottom CTA bar (Figma ctaBar).
        Container(
          decoration: BoxDecoration(color: c.surface, border: Border(top: BorderSide(color: c.border))),
          padding: EdgeInsets.fromLTRB(20, 12, 20, 12 + MediaQuery.paddingOf(context).bottom),
          child: JsReadableWidth(
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  JsLabel(l.isDemo ? context.tr('per person · sample price', 'للشخص · سعر تجريبي') : context.tr('per person', 'للشخص'), role: JsText.bodyS, color: c.textTertiary),
                  JsLabel(jodText(context, l.pricePerPersonJod.toStringAsFixed(0)), role: JsText.h3),
                ]),
              ),
              FilledButton(onPressed: _request, child: Text(context.tr('Request to book', 'اطلب الحجز'))),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.value, required this.label});
  final IconData icon;
  final String value, label;
  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(color: c.surfaceAlt, borderRadius: BorderRadius.circular(JsRadius.lg)),
        child: Column(children: [
          Icon(icon, size: 20, color: c.textSecondary),
          const SizedBox(height: 4),
          JsLabel(value, role: JsText.labelL, align: TextAlign.center, maxLines: 1),
          JsLabel(label, role: JsText.bodyS, color: c.textTertiary, align: TextAlign.center, maxLines: 1),
        ]),
      ),
    );
  }
}
