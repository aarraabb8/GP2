import 'package:flutter/foundation.dart';

import '../../../core/data/live_service.dart';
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
/// With the server ([live]) everything is real: the server decides prices,
/// free seats and who may do what, and a refused step throws a
/// BackendFailure. In the demo it all stays on the device. Without the server
/// functions there are only samples to look at.
class RideStore extends ChangeNotifier with LiveService {
  RideStore._();
  static final RideStore instance = RideStore._();
  static const _box = 'rides_v2';

  List<RideOffer> _offers = const [];
  List<Ride> _rides = const [];

  /// Dates (yyyy-mm-dd) on which the demo provider does not drive.
  Set<String> _daysOff = const {};
  bool _loaded = false;
  int _counter = 0;

  // From the server.
  List<RideOffer> _board = const [], _ownOffers = const [];
  List<Ride> _myRides = const [], _ownRides = const [];
  Set<String> _ownDaysOff = const {};
  bool _workLoaded = false;

  bool get available => DemoMode.isActive || live;
  DateTime now() => DemoClock.now();

  List<RideOffer> get offers => live ? _board : (available ? _offers : const []);
  List<RideOffer> get myOffers => live ? (isOwner ? _ownOffers : const []) : [for (final o in offers) if (o.mine) o];

  /// The offers and rides of the signed-in provider were asked for and came.
  bool get workLoaded => _workLoaded && isOwner;

  /// Rides people asked this provider for, soonest first.
  List<Ride> get providerRides => [
        for (final r in rides)
          if (live ? !r.byVisitor : (offer(r.offerId)?.mine ?? false)) r,
      ];

  /// What the screens show. The samples appear only when nothing is real yet.
  List<RideOffer> get shown => available ? offers : (phase == ServicePhase.preview ? sampleRideOffers : const []);

  /// Soonest first.
  List<Ride> get _all => live ? (isOwner ? [..._myRides, ..._ownRides] : const []) : _rides;
  List<Ride> get rides => available ? ([..._all]..sort((a, b) => a.start.compareTo(b.start))) : const [];

  /// Rides the person using the demo asked for.
  List<Ride> get visitorRides => [for (final r in rides) if (r.byVisitor) r];
  Ride? byId(String id) => rides.where((r) => r.id == id).firstOrNull;
  RideOffer? offer(String id) => (live ? [..._board, ..._ownOffers] : shown).where((o) => o.id == id).firstOrNull;

  static String _day(DateTime d) => '${d.year}-${d.month}-${d.day}';
  bool isDayOff(DateTime d) => live ? _ownDaysOff.contains(jsonDay(d)) : _daysOff.contains(_day(d));

  Future<void> ensureLoaded() async {
    if (ServerCalls.source != null) return loadLive(_read);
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

  Future<void> _again() => loadLive(_read, fresh: true);

  Future<void> _read() async {
    final board = [for (final r in jsonRows(await callServer('ride_board'))) RideOffer.fromServer(r)];
    final mine = !signedIn ? const <Ride>[] : [for (final r in jsonRows(await callServer('my_rides'))) Ride.fromServer(r, mine: true)];
    if (!isOwner) _workLoaded = false;
    _board = board;
    _myRides = mine;
  }

  /// Loads the offers, requests and days off of the signed-in provider.
  Future<void> loadWork() => loadLive(fresh: true, () async {
        await _read();
        final offers = [for (final r in jsonRows(await callServer('my_ride_offers'))) RideOffer.fromServer(r, mine: true)];
        final rides = [for (final r in jsonRows(await callServer('provider_rides'))) Ride.fromServer(r, mine: false)];
        _ownDaysOff = {for (final d in (await callServer('my_ride_days_off') as List? ?? const [])) d as String};
        _ownOffers = offers;
        _ownRides = rides;
        _workLoaded = true;
      });

  Future<void> _asProvider(String function, Map<String, Object?> params) async {
    await callServer(function, params);
    await loadWork();
  }

  Future<void> _asTourist(String function, Map<String, Object?> params) async {
    await callServer(function, params);
    await _again();
  }

  // ── Tourist ────────────────────────────────────────────────────────────

  /// Offers tourists can see between two towns.
  List<RideOffer> offersBetween(JordanTown from, JordanTown to) =>
      [for (final o in shown) if (o.state == OfferState.on && o.from == from && o.to == to) o];

  /// Free seats on [date]. A private vehicle is full once it is booked.
  int seatsLeft(RideOffer o, DateTime date) {
    if (live) {
      final day = jsonDay(date);
      return !o.days.contains(date.weekday) || o.daysOff.contains(day) ? 0 : (o.seats - (o.takenOn[day] ?? 0)).clamp(0, o.seats);
    }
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
    String phone = '',
    String? notes,
  }) async {
    if (!available) return (RideIssue.unavailable, null);
    final start = live ? jordanTime(date, offer.hour) : DateTime(date.year, date.month, date.day, offer.hour);
    if (!start.isAfter(now())) return (RideIssue.dateNotAvailable, null);
    if (seatsLeft(offer, date) < people) return (RideIssue.notEnoughSeats, null);
    final n = notes?.trim() ?? '';
    if (live) {
      final id = await callServer('request_ride', {
        'p_offer': offer.id,
        'p_day': jsonDay(date),
        'p_people': people,
        'p_phone': phone.trim(),
        'p_pickup': pickup.trim(),
        'p_notes': n,
      });
      await _again();
      return (null, byId('$id'));
    }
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
    if (live) {
      await _asTourist('cancel_ride', {'p_ride': id});
      return true;
    }
    await _set(r.copyWith(status: RideStatus.cancelled));
    return true;
  }

  /// The tourist confirms a ride the provider marked as done.
  Future<bool> confirmDone(String id) async {
    final r = byId(id);
    if (r == null || r.status != RideStatus.marked) return false;
    if (live) {
      await _asTourist('confirm_ride', {'p_ride': id});
      return true;
    }
    await _set(r.copyWith(status: RideStatus.completed));
    return true;
  }

  /// The tourist says something went wrong. The ride stays unconfirmed.
  Future<void> reportProblem(String id, String text) async {
    if (live) return _asTourist('report_service_problem', {'p_kind': 'ride', 'p_ref': id, 'p_body': text.trim()});
    final r = byId(id);
    if (r != null) await _set(r.copyWith(problem: text.trim()));
  }

  // ── Provider ───────────────────────────────────────────────────────────

  /// Another accepted ride of the same provider within four hours.
  Ride? conflictOf(Ride r) => (live ? providerRides : _rides)
      .where((x) =>
          x.id != r.id && x.isActive && x.providerEn == r.providerEn && x.start.difference(r.start).inMinutes.abs() < 240 &&
          !(live && r.perPerson && x.offerId == r.offerId && x.start == r.start))
      .firstOrNull;

  /// [driver] is the driver's name and plate, needed on the server.
  Future<RideIssue?> accept(String id, {String driver = ''}) async {
    final r = byId(id);
    if (r == null || !r.isWaiting(now())) return RideIssue.unavailable;
    if (live) {
      await _asProvider('answer_ride', {'p_ride': id, 'p_accept': true, 'p_driver': driver.trim()});
      return null;
    }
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
    if (live) {
      await _asProvider('answer_ride', {'p_ride': id, 'p_accept': false, 'p_reason': t});
      return true;
    }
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
    if (live) {
      await _asProvider('finish_ride', {'p_ride': id, 'p_outcome': outcome.name});
      return null;
    }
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
    if (live) return _asProvider('set_ride_offer_paused', {'p_offer': id, 'p_paused': !on});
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
    int hour = 8,
    bool perPerson = false,
    String pickup = '',
  }) async {
    if (!available) return;
    if (live) {
      return _asProvider('add_ride_offer', {
        'p_from': from.name,
        'p_to': to.name,
        'p_vehicle': vehicle.name,
        'p_seats': seats,
        'p_price_fils': price.fils,
        'p_per_person': perPerson,
        'p_hour': hour,
        'p_days': [...days]..sort(),
        'p_pickup': pickup.trim(),
        'p_includes': includes.trim(),
      });
    }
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
        hour: hour,
        perPerson: perPerson,
        pickupEn: perPerson ? pickup.trim() : 'At your address',
        pickupAr: perPerson ? pickup.trim() : 'بياخذك من عنوانك',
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
    if (live) return _asProvider('set_ride_day_off', {'p_day': jsonDay(d), 'p_off': !isDayOff(d)});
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
    forgetLive();
    _board = const [];
    _ownOffers = const [];
    _myRides = const [];
    _ownRides = const [];
    _ownDaysOff = const {};
    _workLoaded = false;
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
    pickupEn: 'At your address', pickupAr: 'بياخذك من عنوانك',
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
    pickupEn: 'At your address', pickupAr: 'بياخذك من عنوانك',
  ),
  RideOffer(
    id: 'pr-petra-rum', mine: true,
    providerEn: 'Rose Road Rides', providerAr: 'روز رود',
    from: JordanTown.wadiMusa, to: JordanTown.wadiRum,
    vehicle: VehicleKind.saloon, seats: 4, price: Jod.dinars(45), hour: 13,
    pickupEn: 'At your address', pickupAr: 'بياخذك من عنوانك',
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
    pickupEn: 'At your address', pickupAr: 'بياخذك من عنوانك',
  ),
];
