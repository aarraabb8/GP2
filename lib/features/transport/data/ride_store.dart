import 'package:flutter/foundation.dart';

import '../../../core/demo/demo_box.dart';
import '../../../core/demo/demo_clock.dart';
import '../../../core/demo/demo_mode.dart';
import '../../bookings/models/money.dart';
import '../../food/data/restaurant_catalog.dart' show JordanTown;
import '../models/ride.dart';

/// Why a ride step was refused.
enum RideIssue { notEnoughSeats, dateNotAvailable, conflict, tooEarly, unavailable }

/// Ride offers and ride requests, shared by the tourist and the transport
/// provider.
///
/// DEMO ONLY today: the server has no transport tables. For real accounts and
/// guests [available] is false and the screens show fare estimates only.
class RideStore extends ChangeNotifier {
  RideStore._();
  static final RideStore instance = RideStore._();
  static const _box = 'rides_v2';

  List<RideOffer> _offers = const [];
  List<Ride> _rides = const [];

  /// Dates (yyyy-mm-dd) on which the demo provider does not drive.
  Set<String> _daysOff = const {};
  bool _loaded = false;
  int _counter = 0;

  bool get available => DemoMode.isActive;
  DateTime now() => DemoClock.now();

  List<RideOffer> get offers => available ? _offers : const [];
  List<RideOffer> get myOffers => [for (final o in offers) if (o.mine) o];

  /// Soonest first.
  List<Ride> get rides => available ? ([..._rides]..sort((a, b) => a.start.compareTo(b.start))) : const [];

  /// Rides the person using the demo asked for.
  List<Ride> get visitorRides => [for (final r in rides) if (r.byVisitor) r];
  Ride? byId(String id) => rides.where((r) => r.id == id).firstOrNull;
  RideOffer? offer(String id) => offers.where((o) => o.id == id).firstOrNull;

  static String _day(DateTime d) => '${d.year}-${d.month}-${d.day}';
  bool isDayOff(DateTime d) => _daysOff.contains(_day(d));

  Future<void> ensureLoaded() async {
    if (!available || _loaded) return;
    final j = await DemoBox.read(_box);
    if (_loaded) return;
    try {
      _offers = j == null
          ? sampleRideOffers
          : [for (final o in j['offers']! as List) RideOffer.fromJson(Map<String, Object?>.from(o as Map))];
      _rides = [for (final r in (j?['rides'] as List? ?? const [])) Ride.fromJson(Map<String, Object?>.from(r as Map))];
      _daysOff = {...(j?['days_off'] as List? ?? const []).cast<String>()};
    } on Object {
      _offers = sampleRideOffers;
      _rides = const [];
      _daysOff = const {};
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> _changed() async {
    notifyListeners();
    await DemoBox.write(_box, {
      'offers': [for (final o in _offers) o.toJson()],
      'rides': [for (final r in _rides) r.toJson()],
      'days_off': [..._daysOff],
    });
  }

  // ── Tourist ────────────────────────────────────────────────────────────

  /// Offers tourists can see between two towns.
  List<RideOffer> offersBetween(JordanTown from, JordanTown to) =>
      [for (final o in offers) if (o.state == OfferState.on && o.from == from && o.to == to) o];

  /// Free seats on [date]. A private vehicle is full once it is booked.
  int seatsLeft(RideOffer o, DateTime date) {
    if (!o.days.contains(date.weekday) || (o.mine && isDayOff(date))) return 0;
    final sameDay = _rides.where((r) => r.offerId == o.id && _day(r.start) == _day(date));
    if (!o.perPerson) return sameDay.any((r) => r.isActive) ? 0 : (o.seats - o.takenSeats).clamp(0, o.seats);
    final booked = sameDay.where((r) => r.isActive || r.isWaiting(now())).fold(0, (n, r) => n + r.people);
    return (o.seats - o.takenSeats - booked).clamp(0, o.seats);
  }

  /// Sends a request. It is never confirmed until the provider accepts.
  Future<(RideIssue?, Ride?)> request({
    required RideOffer offer,
    required DateTime date,
    required int people,
    required String pickup,
    String? notes,
  }) async {
    if (!available) return (RideIssue.unavailable, null);
    final start = DateTime(date.year, date.month, date.day, offer.hour);
    if (!start.isAfter(now())) return (RideIssue.dateNotAvailable, null);
    if (seatsLeft(offer, start) < people) return (RideIssue.notEnoughSeats, null);
    final n = notes?.trim() ?? '';
    final r = Ride(
      id: 'r${now().microsecondsSinceEpoch}-${_counter++}',
      offerId: offer.id,
      providerEn: offer.providerEn,
      providerAr: offer.providerAr,
      from: offer.from,
      to: offer.to,
      start: start,
      people: people,
      seats: offer.seats,
      pickup: pickup.trim(),
      price: offer.totalFor(people),
      perPerson: offer.perPerson,
      status: RideStatus.waiting,
      createdAt: now(),
      notes: n.isEmpty ? null : n,
    );
    _rides = [..._rides, r];
    await _changed();
    return (null, r);
  }

  Future<void> _set(Ride r) async {
    _rides = [for (final x in _rides) x.id == r.id ? r : x];
    await _changed();
  }

  Future<bool> cancel(String id) async {
    final r = byId(id);
    if (r == null || !(r.isWaiting(now()) || (r.status == RideStatus.confirmed && r.start.isAfter(now())))) return false;
    await _set(r.copyWith(status: RideStatus.cancelled));
    return true;
  }

  /// The tourist confirms a ride the provider marked as done.
  Future<bool> confirmDone(String id) async {
    final r = byId(id);
    if (r == null || r.status != RideStatus.marked) return false;
    await _set(r.copyWith(status: RideStatus.completed));
    return true;
  }

  /// The tourist says something went wrong. The ride stays unconfirmed.
  Future<void> reportProblem(String id, String text) async {
    final r = byId(id);
    if (r != null) await _set(r.copyWith(problem: text.trim()));
  }

  // ── Provider ───────────────────────────────────────────────────────────

  /// Another accepted ride of the same provider within four hours.
  Ride? conflictOf(Ride r) => _rides
      .where((x) =>
          x.id != r.id && x.isActive && x.providerEn == r.providerEn && x.start.difference(r.start).inMinutes.abs() < 240)
      .firstOrNull;

  Future<RideIssue?> accept(String id) async {
    final r = byId(id);
    if (r == null || !r.isWaiting(now())) return RideIssue.unavailable;
    // Shared vehicles take several bookings of the same departure.
    final other = conflictOf(r);
    if (other != null && !(r.perPerson && other.offerId == r.offerId && other.start == r.start)) return RideIssue.conflict;
    await _set(r.copyWith(status: RideStatus.confirmed));
    return null;
  }

  Future<bool> decline(String id, {String? reason}) async {
    final r = byId(id);
    if (r == null || !r.isWaiting(now())) return false;
    final t = reason?.trim() ?? '';
    await _set(r.copyWith(status: RideStatus.declined, declineReason: t.isEmpty ? null : t));
    return true;
  }

  bool canFinish(Ride r) => r.status == RideStatus.confirmed && !now().isBefore(r.start);

  /// The provider records what happened, only after the ride time. A sample
  /// tourist has nobody behind it, so its ride completes at once.
  Future<RideIssue?> finish(String id, RideOutcome outcome) async {
    final r = byId(id);
    if (r == null || r.status != RideStatus.confirmed) return RideIssue.unavailable;
    if (!canFinish(r)) return RideIssue.tooEarly;
    await _set(r.copyWith(
      status: switch (outcome) {
        RideOutcome.done => r.byVisitor ? RideStatus.marked : RideStatus.completed,
        RideOutcome.noShow => RideStatus.noShow,
        RideOutcome.couldNot => RideStatus.notDone,
      },
    ));
    return null;
  }

  Future<void> setOfferOn(String id, bool on) async {
    if (offer(id) case final o? when o.mine && o.state != OfferState.review) {
      _offers = [for (final x in _offers) x.id == id ? x.withState(on ? OfferState.on : OfferState.paused) : x];
      await _changed();
    }
  }

  Future<void> addOffer({
    required JordanTown from,
    required JordanTown to,
    required VehicleKind vehicle,
    required int seats,
    required Jod price,
    required Set<int> days,
    String includes = '',
  }) async {
    if (!available) return;
    _offers = [
      ..._offers,
      RideOffer(
        id: 'o${now().microsecondsSinceEpoch}-${_counter++}',
        providerEn: 'Rose Road Rides',
        providerAr: 'روز رود',
        from: from,
        to: to,
        vehicle: vehicle,
        seats: seats,
        price: price,
        hour: 8,
        pickupEn: 'pickup at your address',
        pickupAr: 'بياخذك من عنوانك',
        includesEn: includes.trim(),
        includesAr: includes.trim(),
        days: days,
        state: OfferState.review,
        mine: true,
      ),
    ];
    await _changed();
  }

  /// DEMO: plays the JordanSide check of a new offer.
  Future<void> demoApproveOffer(String id) async {
    if (offer(id)?.state != OfferState.review) return;
    _offers = [for (final x in _offers) x.id == id ? x.withState(OfferState.on) : x];
    await _changed();
  }

  Future<void> toggleDayOff(DateTime d) async {
    final k = _day(d);
    _daysOff = _daysOff.contains(k) ? ({..._daysOff}..remove(k)) : {..._daysOff, k};
    await _changed();
  }

  // ── Demo data ──────────────────────────────────────────────────────────

  Future<void> demoSeed(List<Ride> samples) async {
    if (!available) return;
    _offers = sampleRideOffers;
    _rides = [...samples];
    _daysOff = const {};
    _loaded = true;
    await _changed();
  }

  void demoClockMoved() => notifyListeners();

  void clear() {
    _offers = const [];
    _rides = const [];
    _daysOff = const {};
    _loaded = false;
  }
}

/// SAMPLE offers for the demo. Providers, prices and times are invented for
/// the demo and labelled so on every screen.
const List<RideOffer> sampleRideOffers = [
  RideOffer(
    id: 'pr-amman-petra', mine: true,
    providerEn: 'Rose Road Rides', providerAr: 'روز رود',
    from: JordanTown.amman, to: JordanTown.wadiMusa,
    vehicle: VehicleKind.saloon, seats: 4, price: Jod.dinars(60), hour: 7,
    pickupEn: 'pickup at your address', pickupAr: 'بياخذك من عنوانك',
    includesEn: 'Water, one stop', includesAr: 'ماء ووقفة واحدة',
  ),
  RideOffer(
    id: 'rl-amman-petra',
    providerEn: 'Rum Line', providerAr: 'رم لاين',
    from: JordanTown.amman, to: JordanTown.wadiMusa,
    vehicle: VehicleKind.minibus, seats: 14, takenSeats: 5, price: Jod.dinars(18), perPerson: true, hour: 8,
    pickupEn: 'pickup at 7th Circle', pickupAr: 'الانطلاق من الدوار السابع',
    includesEn: 'One stop', includesAr: 'وقفة واحدة',
  ),
  RideOffer(
    id: 'pr-amman-petra-early', mine: true,
    providerEn: 'Rose Road Rides', providerAr: 'روز رود',
    from: JordanTown.amman, to: JordanTown.wadiMusa,
    vehicle: VehicleKind.saloon, seats: 4, takenSeats: 4, price: Jod.dinars(55), hour: 6,
    pickupEn: 'pickup at your address', pickupAr: 'بياخذك من عنوانك',
  ),
  RideOffer(
    id: 'pr-petra-rum', mine: true,
    providerEn: 'Rose Road Rides', providerAr: 'روز رود',
    from: JordanTown.wadiMusa, to: JordanTown.wadiRum,
    vehicle: VehicleKind.saloon, seats: 4, price: Jod.dinars(45), hour: 13,
    pickupEn: 'pickup at your address', pickupAr: 'بياخذك من عنوانك',
    includesEn: 'Water', includesAr: 'ماء',
  ),
  RideOffer(
    id: 'rl-rum-aqaba',
    providerEn: 'Rum Line', providerAr: 'رم لاين',
    from: JordanTown.wadiRum, to: JordanTown.aqaba,
    vehicle: VehicleKind.minibus, seats: 14, takenSeats: 3, price: Jod.dinars(10), perPerson: true, hour: 10,
    pickupEn: 'pickup at the Rum visitor centre', pickupAr: 'الانطلاق من مركز زوار رم',
  ),
  RideOffer(
    id: 'pr-amman-deadsea', mine: true, state: OfferState.paused,
    providerEn: 'Rose Road Rides', providerAr: 'روز رود',
    from: JordanTown.amman, to: JordanTown.deadSea,
    vehicle: VehicleKind.saloon, seats: 4, price: Jod.dinars(25), hour: 9,
    pickupEn: 'pickup at your address', pickupAr: 'بياخذك من عنوانك',
  ),
];
