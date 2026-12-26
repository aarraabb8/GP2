import 'package:flutter/material.dart';

import '../../../core/demo/demo_mode.dart';
import '../../../core/navigation/root_shell.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_back_button.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../discover/models/place_data.dart';
import '../../planner/demo_listing_text.dart';
import '../../planner/screens/plan_screen.dart';
import '../data/booking_store.dart';
import '../data/place_match.dart';
import '../models/group_trip.dart';
import '../screens/group_trips_screen.dart';
import '../screens/private_guide_screen.dart';
import 'booking_widgets.dart';

enum _Load { loading, ready, failed }

/// Loads the guides' trips to [place] once for the page below it, so that
/// [PlaceTripsSection] and [PlaceTripsButton] always agree.
class PlaceTripsScope extends StatefulWidget {
  const PlaceTripsScope({super.key, required this.place, required this.child});
  final PlaceData place;
  final Widget child;


  @override
  State<PlaceTripsScope> createState() => _PlaceTripsScopeState();
}

class _PlaceTripsScopeState extends State<PlaceTripsScope> {
  final BookingStore store = BookingStore.instance;
  _Load load = _Load.loading;
  List<GroupTrip> trips = const [];

  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read() async {
    var result = _Load.failed;
    var found = const <GroupTrip>[];
    try {
      final list = await store.groupTrips();
      // Without the server the store answers with its samples. They must not
      // pass for this place's trips outside the sample app.
      if (list.fromServer || DemoMode.isActive) {
        found = [for (final t in list.trips) if (tripVisits(t, widget.place)) t];
        result = _Load.ready;
      }
    } on Object {
      result = _Load.failed;
    }
    if (mounted) {
      setState(() {
        trips = found;
        load = result;
      });
    }
  }

  void retry() {
    setState(() => load = _Load.loading);
    _read();
  }

  Future<void> openTrip(GroupTrip t) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => GroupTripDetailScreen(trip: t, store: store)));
    if (mounted) _read(); // seats may have changed
  }

  Future<void> openAll() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => GroupTripsScreen(store: store, place: widget.place)));
    if (mounted) _read();
  }

  void askGuide() => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => PrivateGuideScreen(initialDestination: widget.place, store: store)));

  void suggestPlan() {
    PlannerSeed.town.value = PlannerSeed.townOf(widget.place);
    final shell = RootShellScope.maybeOf(context);
    if (shell != null) {
      shell.select(RootTab.plan.index);
    } else {
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const TripPlannerScreen()));
    }
  }

  @override
  Widget build(BuildContext context) => _Trips(state: this, load: load, trips: trips, child: widget.child);
}

class _Trips extends InheritedWidget {
  const _Trips({required this.state, required this.load, required this.trips, required super.child});
  final _PlaceTripsScopeState state;
  final _Load load;
  final List<GroupTrip> trips;

  static _Trips of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_Trips>()!;

  @override
  bool updateShouldNotify(_Trips old) => old.load != load || old.trips != trips;
}

/// Near the top of a place: the guides' trips there, or, when there are
/// none, the way to arrange one with a guide of your choice.
class PlaceTripsSection extends StatelessWidget {
  const PlaceTripsSection({super.key});
  static const _shown = 3;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final data = _Trips.of(context);
    final s = data.state;
    final suggest = TextButton.icon(
      onPressed: s.suggestPlan,
      icon: const Icon(Icons.auto_awesome_outlined, size: 18),
      label: Text(context.tr('Suggest a plan for me', 'اقترح لي خطة')),
    );
    final withGuide = context.tr('Plan with a guide', 'رتّب رحلة مع مرشد');

    if (data.load == _Load.loading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
          const SizedBox(width: 10),
          Expanded(child: JsLabel(context.tr('Looking for trips here', 'عم ندوّر على رحلات لهون'), role: JsText.bodyM, color: c.textSecondary)),
        ]),
      );
    }
    if (data.load == _Load.failed) {
      return JsNotice(
        tone: JsTone.warning,
        icon: Icons.cloud_off_outlined,
        title: context.tr('Could not load the trips here', 'ما قدرنا نحمّل الرحلات لهون'),
        action: context.tr('Try again', 'حاول مجددًا'),
        onAction: s.retry,
      );
    }
    if (data.trips.isEmpty) {
      return JsCard(
        color: c.oliveTint,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.person_pin_circle_outlined, color: c.textBrand),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                JsLabel(context.tr('No trips here yet', 'ما في رحلات لهون حاليًا'), role: JsText.h3),
                const SizedBox(height: 4),
                JsLabel(
                  context.tr('You can plan your trip with a specific guide. Choose the day and how many you are, then pick the guide.',
                      'بتقدر ترتّب رحلتك مع مرشد معيّن. اختار اليوم وعدد الأشخاص، وبعدها المرشد.'),
                  role: JsText.bodyM,
                  color: c.textSecondary,
                ),
              ]),
            ),
          ]),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: s.askGuide, child: Text(withGuide)),
          suggest,
        ]),
      );
    }
    final more = data.trips.length > _shown;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      JsSectionHeader(
        title: context.tr('Trips here with a guide', 'رحلات لهون مع مرشد'),
        action: more ? context.tr('See all', 'عرض الكل') : null,
        onAction: more ? s.openAll : null,
      ),
      const SizedBox(height: 8),
      for (final t in data.trips.take(_shown))
        Padding(padding: const EdgeInsets.only(bottom: 10), child: _TripRow(trip: t, onTap: () => s.openTrip(t))),
      Wrap(children: [
        TextButton.icon(onPressed: s.askGuide, icon: const Icon(Icons.person_pin_circle_outlined, size: 18), label: Text(withGuide)),
        suggest,
      ]),
    ]);
  }
}

class _TripRow extends StatelessWidget {
  const _TripRow({required this.trip, required this.onTap});
  final GroupTrip trip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final full = trip.availability == SeatAvailability.full;
    return JsCard(
      onTap: onTap,
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            JsLabel(context.tr(trip.titleEn, trip.titleAr), role: JsText.labelL, maxLines: 2),
            const SizedBox(height: 4),
            JsIconLine(Icons.calendar_today_outlined, tripDate(context, trip.start)),
            const SizedBox(height: 2),
            JsIconLine(Icons.person_outline,
                context.tr('with ${trip.guideName}', 'مع ${bidi(listingText(context, trip.guideName))}')),
            if (full || trip.isSample) ...[
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 4, children: [
                if (full) StatusPill(context.tr('Fully booked', 'مكتملة'), tone: PillTone.danger),
                if (trip.isSample) StatusPill(context.tr('Sample', 'تجريبية'), tone: PillTone.warning),
              ]),
            ],
          ]),
        ),
        const SizedBox(width: 12),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          JsLabel(jod(context, trip.pricePerSeat), role: JsText.labelL),
          JsLabel(context.tr('per seat', 'للمقعد'), role: JsText.bodyS, color: c.textSecondary),
        ]),
        const SizedBox(width: 4),
        JsForwardIcon(color: c.textTertiary),
      ]),
    );
  }
}

/// Main button of a place page: the trips when there is one to book,
/// otherwise arranging one with a guide.
class PlaceTripsButton extends StatelessWidget {
  const PlaceTripsButton({super.key});

  @override
  Widget build(BuildContext context) {
    final data = _Trips.of(context);
    final open = [for (final t in data.trips) if (t.availability != SeatAvailability.full) t];
    if (open.isEmpty) {
      return FilledButton(onPressed: data.state.askGuide, child: Text(context.tr('Plan with a guide', 'رتّب رحلة مع مرشد')));
    }
    return FilledButton(
      onPressed: open.length == 1 ? () => data.state.openTrip(open.first) : data.state.openAll,
      child: Text(open.length == 1 ? context.tr('See the trip', 'شوف الرحلة') : context.tr('See the trips', 'شوف الرحلات')),
    );
  }
}
