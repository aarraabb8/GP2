import 'package:flutter/foundation.dart';

import '../../../core/data/live_service.dart' show isSampleName;
import '../../bookings/models/money.dart';
import '../../food/data/restaurant_catalog.dart' show JordanTown;

enum VehicleKind {
  saloon('Saloon', 'صالون'),
  van('Van', 'فان'),
  minibus('Minibus', 'ميني باص');

  const VehicleKind(this.nameEn, this.nameAr);
  final String nameEn, nameAr;
}

/// [review]: a new offer that JordanSide has not checked yet.
/// [rejected]: JordanSide did not approve it.
enum OfferState { on, paused, review, rejected }

/// A ride a transport provider offers between two towns. The offers in this
/// app are SAMPLES used by the demo; no provider has agreed to them.
@immutable
class RideOffer {
  const RideOffer({
    required this.id,
    required this.providerEn,
    required this.providerAr,
    required this.from,
    required this.to,
    required this.vehicle,
    required this.seats,
    required this.price,
    required this.hour,
    required this.pickupEn,
    required this.pickupAr,
    this.perPerson = false,
    this.includesEn = '',
    this.includesAr = '',
    this.takenSeats = 0,
    this.days = const {1, 2, 3, 4, 5, 6, 7},
    this.state = OfferState.on,
    this.mine = false,
    this.sample = true,
    this.daysOff = const {},
    this.takenOn = const {},
    this.reviewNote,
  });

  final String id, providerEn, providerAr, pickupEn, pickupAr, includesEn, includesAr;
  final JordanTown from, to;
  final VehicleKind vehicle;
  final int seats;

  /// Seats already taken on every date (sample).
  final int takenSeats;
  final Jod price;

  /// Priced per person (shared) or for the whole vehicle.
  final bool perPerson;

  /// Departure hour, 0–23.
  final int hour;

  /// Days the provider drives ([DateTime.monday] is 1).
  final Set<int> days;
  final OfferState state;

  /// Belongs to the provider the demo visitor plays, or to the signed-in one.
  final bool mine;

  /// False for an offer of a provider JordanSide approved.
  final bool sample;

  /// Days (yyyy-mm-dd) without a ride and seats taken per day, from the server.
  final Set<String> daysOff;
  final Map<String, int> takenOn;

  /// Why JordanSide did not approve it.
  final String? reviewNote;

  Jod totalFor(int people) => perPerson ? Jod.fils(price.fils * people) : price;

  RideOffer withState(OfferState s) => RideOffer(
        id: id, providerEn: providerEn, providerAr: providerAr, from: from, to: to, vehicle: vehicle, seats: seats,
        price: price, hour: hour, pickupEn: pickupEn, pickupAr: pickupAr, perPerson: perPerson, includesEn: includesEn,
        includesAr: includesAr, takenSeats: takenSeats, days: days, state: s, mine: mine,
        sample: sample, daysOff: daysOff, takenOn: takenOn, reviewNote: reviewNote,
      );

  /// An offer as the server sends it. Texts have one language there.
  factory RideOffer.fromServer(Map<String, Object?> j, {bool mine = false}) {
    final pickup = j['pickup'] as String? ?? '';
    return RideOffer(
      id: j['id']! as String,
      providerEn: j['provider'] as String? ?? '',
      providerAr: j['provider'] as String? ?? '',
      from: JordanTown.values.byName(j['from']! as String),
      to: JordanTown.values.byName(j['to']! as String),
      vehicle: VehicleKind.values.byName(j['vehicle']! as String),
      seats: (j['seats']! as num).toInt(),
      price: Jod.fils((j['price_fils']! as num).toInt()),
      perPerson: j['per_person'] == true,
      hour: (j['hour']! as num).toInt(),
      pickupEn: pickup.isEmpty ? 'At your address' : pickup,
      pickupAr: pickup.isEmpty ? 'بياخذك من عنوانك' : pickup,
      includesEn: j['includes'] as String? ?? '',
      includesAr: j['includes'] as String? ?? '',
      days: {for (final d in j['days']! as List) (d as num).toInt()},
      state: j['review_status'] == 'rejected' ? OfferState.rejected : OfferState.values.byName(j['state']! as String),
      mine: mine,
      sample: isSampleName(j['provider']),
      daysOff: {for (final d in (j['days_off'] as List? ?? const [])) d as String},
      takenOn: {for (final t in (j['taken'] as List? ?? const [])) (t as Map)['day'] as String: (t['n'] as num).toInt()},
      reviewNote: j['review_note'] as String?,
    );
  }

  Map<String, Object?> toJson() => {
        'id': id, 'provider_en': providerEn, 'provider_ar': providerAr, 'from': from.name, 'to': to.name,
        'vehicle': vehicle.name, 'seats': seats, 'taken': takenSeats, 'price_fils': price.fils, 'per_person': perPerson,
        'hour': hour, 'pickup_en': pickupEn, 'pickup_ar': pickupAr, 'includes_en': includesEn, 'includes_ar': includesAr,
        'days': [...days], 'state': state.name, 'mine': mine,
      };

  static RideOffer fromJson(Map<String, Object?> j) => RideOffer(
        id: j['id']! as String,
        providerEn: j['provider_en']! as String,
        providerAr: j['provider_ar']! as String,
        from: JordanTown.values.byName(j['from']! as String),
        to: JordanTown.values.byName(j['to']! as String),
        vehicle: VehicleKind.values.byName(j['vehicle']! as String),
        seats: (j['seats']! as num).toInt(),
        takenSeats: (j['taken']! as num).toInt(),
        price: Jod.fils((j['price_fils']! as num).toInt()),
        perPerson: j['per_person']! as bool,
        hour: (j['hour']! as num).toInt(),
        pickupEn: j['pickup_en']! as String,
        pickupAr: j['pickup_ar']! as String,
        includesEn: j['includes_en']! as String,
        includesAr: j['includes_ar']! as String,
        days: {for (final d in j['days']! as List) (d as num).toInt()},
        state: OfferState.values.byName(j['state']! as String),
        mine: j['mine']! as bool,
      );
}

/// waiting → confirmed → marked → completed. A ride is completed only after
/// the provider marked it and the tourist confirmed; the time passing alone
/// never completes it.
enum RideStatus { waiting, confirmed, marked, completed, declined, cancelled, noShow, notDone }

/// What the provider says happened.
enum RideOutcome { done, noShow, couldNot }

@immutable
class Ride {
  const Ride({
    required this.id,
    required this.offerId,
    required this.providerEn,
    required this.providerAr,
    required this.from,
    required this.to,
    required this.start,
    required this.people,
    required this.seats,
    required this.pickup,
    required this.price,
    required this.perPerson,
    required this.status,
    required this.createdAt,
    this.passenger = '',
    this.byVisitor = true,
    this.notes,
    this.declineReason,
    this.problem,
    this.driver,
    this.phone,
  });

  final String id, offerId, providerEn, providerAr, pickup;
  final JordanTown from, to;
  final DateTime start, createdAt;
  final int people, seats;
  final Jod price;
  final bool perPerson;
  final RideStatus status;

  /// Name of a sample tourist; empty for the visitor's own rides.
  final String passenger;

  /// Requested by the person using the demo, not by a sample tourist.
  final bool byVisitor;
  final String? notes, declineReason, problem;

  /// From the server: the driver and plate the provider gave when accepting,
  /// and the phone number of the traveller.
  final String? driver, phone;

  static const answerWithin = Duration(hours: 24);

  /// An unanswered request ends after 24 hours, or when the ride time comes.
  bool isExpired(DateTime now) => status == RideStatus.waiting && !deadline.isAfter(now);
  bool isWaiting(DateTime now) => status == RideStatus.waiting && !isExpired(now);
  bool get isActive => status == RideStatus.confirmed || status == RideStatus.marked;

  /// The same rule as the server: 24 hours, but never later than the ride.
  DateTime get deadline {
    final d = createdAt.add(answerWithin);
    return d.isBefore(start) ? d : start;
  }

  /// Whole hours, rounded down: 0 reads "less than an hour".
  int hoursLeft(DateTime now) => deadline.difference(now).inHours.clamp(0, 24);

  Ride copyWith({RideStatus? status, String? declineReason, String? problem}) => Ride(
        id: id, offerId: offerId, providerEn: providerEn, providerAr: providerAr, from: from, to: to, start: start,
        people: people, seats: seats, pickup: pickup, price: price, perPerson: perPerson, status: status ?? this.status,
        createdAt: createdAt, passenger: passenger, byVisitor: byVisitor, notes: notes,
        declineReason: declineReason ?? this.declineReason, problem: problem ?? this.problem, driver: driver, phone: phone,
      );

  /// [mine] is true for the rides the signed-in user asked for.
  factory Ride.fromServer(Map<String, Object?> j, {required bool mine}) => Ride(
        id: j['id']! as String,
        offerId: j['offer']! as String,
        providerEn: j['provider'] as String? ?? '',
        providerAr: j['provider'] as String? ?? '',
        from: JordanTown.values.byName(j['from']! as String),
        to: JordanTown.values.byName(j['to']! as String),
        start: DateTime.parse(j['start']! as String).toLocal(),
        people: (j['people']! as num).toInt(),
        seats: (j['seats']! as num).toInt(),
        pickup: j['pickup'] as String? ?? '',
        price: Jod.fils((j['price_fils']! as num).toInt()),
        perPerson: j['per_person'] == true,
        status: RideStatus.values.byName(j['status']! as String),
        createdAt: DateTime.parse(j['created_at']! as String).toLocal(),
        passenger: j['passenger'] as String? ?? '',
        byVisitor: mine,
        notes: j['notes'] as String?,
        declineReason: j['decline_reason'] as String?,
        problem: j['problem'] as String?,
        driver: j['driver'] as String?,
        phone: j['phone'] as String?,
      );

  Map<String, Object?> toJson() => {
        'id': id, 'offer': offerId, 'provider_en': providerEn, 'provider_ar': providerAr, 'from': from.name, 'to': to.name,
        'start': start.toUtc().toIso8601String(), 'people': people, 'seats': seats, 'pickup': pickup,
        'price_fils': price.fils, 'per_person': perPerson, 'status': status.name,
        'created_at': createdAt.toUtc().toIso8601String(), 'passenger': passenger, 'by_visitor': byVisitor,
        'notes': notes, 'decline_reason': declineReason, 'problem': problem,
      };

  static Ride fromJson(Map<String, Object?> j) => Ride(
        id: j['id']! as String,
        offerId: j['offer']! as String,
        providerEn: j['provider_en']! as String,
        providerAr: j['provider_ar']! as String,
        from: JordanTown.values.byName(j['from']! as String),
        to: JordanTown.values.byName(j['to']! as String),
        start: DateTime.parse(j['start']! as String).toLocal(),
        people: (j['people']! as num).toInt(),
        seats: (j['seats']! as num).toInt(),
        pickup: j['pickup']! as String,
        price: Jod.fils((j['price_fils']! as num).toInt()),
        perPerson: j['per_person']! as bool,
        status: RideStatus.values.byName(j['status']! as String),
        createdAt: DateTime.parse(j['created_at']! as String).toLocal(),
        passenger: j['passenger']! as String,
        byVisitor: j['by_visitor']! as bool,
        notes: j['notes'] as String?,
        declineReason: j['decline_reason'] as String?,
        problem: j['problem'] as String?,
      );
}
