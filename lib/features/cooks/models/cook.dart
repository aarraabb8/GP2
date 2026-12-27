import 'package:flutter/foundation.dart';

import '../../../core/data/live_service.dart' show isSampleName;
import '../../bookings/models/money.dart';
import '../../food/data/restaurant_catalog.dart' show JordanTown;

/// What a cook declares about a dish.
enum DishFact {
  meat('Meat', 'لحم'),
  dairy('Dairy', 'ألبان'),
  nuts('Nuts', 'مكسرات'),
  gluten('Gluten', 'جلوتين'),
  vegetarian('Vegetarian', 'نباتي');

  const DishFact(this.nameEn, this.nameAr);
  final String nameEn, nameAr;
}

@immutable
class CookDish {
  const CookDish({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    this.aboutEn = '',
    this.aboutAr = '',
    required this.price,
    this.facts = const {},
    this.maxPerDay = 30,
    this.available = true,
  });

  final String id, nameEn, nameAr, aboutEn, aboutAr;

  /// For one portion.
  final Jod price;
  final Set<DishFact> facts;

  /// Most portions the cook makes of this dish in one day.
  final int maxPerDay;
  final bool available;

  CookDish copyWith({Jod? price, bool? available, int? maxPerDay}) => CookDish(
        id: id,
        nameEn: nameEn,
        nameAr: nameAr,
        aboutEn: aboutEn,
        aboutAr: aboutAr,
        price: price ?? this.price,
        facts: facts,
        maxPerDay: maxPerDay ?? this.maxPerDay,
        available: available ?? this.available,
      );

  factory CookDish.fromJson(Map<String, Object?> j) => CookDish(
        id: j['id']! as String,
        nameEn: j['en']! as String,
        nameAr: j['ar']! as String,
        aboutEn: j['about_en'] as String? ?? '',
        aboutAr: j['about_ar'] as String? ?? '',
        price: Jod.fils((j['price']! as num).toInt()),
        facts: {for (final f in (j['facts'] as List? ?? const [])) DishFact.values.byName(f as String)},
        maxPerDay: (j['max']! as num).toInt(),
        available: j['on'] as bool? ?? true,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'en': nameEn,
        'ar': nameAr,
        'about_en': aboutEn,
        'about_ar': aboutAr,
        'price': price.fils,
        'facts': [for (final f in facts) f.name],
        'max': maxPerDay,
        'on': available,
      };
}

/// A local person who cooks at home. Guests never eat at the cook's home:
/// food goes on a guide's trip or is delivered, and the cook's address is
/// never stored or shown. The cooks in this app are SAMPLES for the demo.
@immutable
class Cook {
  const Cook({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    required this.town,
    required this.wordsEn,
    required this.wordsAr,
    required this.dishes,
    this.delivers = true,
    this.deliveryFee = const Jod.dinars(2),
    this.daysBefore = 1,
    this.sample = true,
    this.daysOff = const {},
    this.promised = const {},
  });

  final String id, nameEn, nameAr, wordsEn, wordsAr;
  final JordanTown town;
  final List<CookDish> dishes;
  final bool delivers;
  final Jod deliveryFee;

  /// How many days before the meal an order must be made.
  final int daysBefore;

  /// False for a cook JordanSide approved, true for the invented ones.
  final bool sample;

  /// Days (yyyy-mm-dd) the cook does not work, from the server.
  final Set<String> daysOff;

  /// Portions the cook has promised: '<dish id> <yyyy-mm-dd>' to a count.
  final Map<String, int> promised;

  /// The cook the demo visitor plays.
  bool get mine => id == Cook.mineId;
  static const mineId = 'umm-saeed';

  CookDish? dish(String id) => dishes.where((d) => d.id == id).firstOrNull;
  List<CookDish> get menu => [for (final d in dishes) if (d.available) d];

  Cook copyWith({List<CookDish>? dishes, bool? delivers, Jod? deliveryFee, int? daysBefore}) => Cook(
        id: id,
        nameEn: nameEn,
        nameAr: nameAr,
        town: town,
        wordsEn: wordsEn,
        wordsAr: wordsAr,
        dishes: dishes ?? this.dishes,
        delivers: delivers ?? this.delivers,
        deliveryFee: deliveryFee ?? this.deliveryFee,
        daysBefore: daysBefore ?? this.daysBefore,
        sample: sample,
        daysOff: daysOff,
        promised: promised,
      );

  /// A kitchen as the server sends it. Names have one language there.
  factory Cook.fromServer(Map<String, Object?> j) => Cook(
        id: j['id']! as String,
        nameEn: j['name'] as String? ?? '',
        nameAr: j['name'] as String? ?? '',
        town: JordanTown.values.byName(j['town']! as String),
        wordsEn: j['words'] as String? ?? '',
        wordsAr: j['words'] as String? ?? '',
        delivers: j['delivers'] == true,
        deliveryFee: Jod.fils((j['fee']! as num).toInt()),
        daysBefore: (j['days_before']! as num).toInt(),
        sample: isSampleName(j['name']),
        daysOff: {for (final d in (j['days_off'] as List? ?? const [])) d as String},
        promised: {for (final p in (j['promised'] as List? ?? const [])) '${(p as Map)['dish']} ${p['day']}': (p['n'] as num).toInt()},
        dishes: [
          for (final d in (j['dishes'] as List? ?? const []).cast<Map<Object?, Object?>>())
            CookDish(
              id: d['id']! as String,
              nameEn: d['name']! as String,
              nameAr: d['name']! as String,
              aboutEn: d['about'] as String? ?? '',
              aboutAr: d['about'] as String? ?? '',
              price: Jod.fils((d['price']! as num).toInt()),
              facts: {for (final f in (d['facts'] as List? ?? const [])) DishFact.values.byName(f as String)},
              maxPerDay: (d['max']! as num).toInt(),
              available: d['on'] == true,
            ),
        ],
      );

  factory Cook.fromJson(Map<String, Object?> j) => Cook(
        id: j['id']! as String,
        nameEn: j['en']! as String,
        nameAr: j['ar']! as String,
        town: JordanTown.values.byName(j['town']! as String),
        wordsEn: j['words_en']! as String,
        wordsAr: j['words_ar']! as String,
        dishes: [for (final d in j['dishes']! as List) CookDish.fromJson(Map<String, Object?>.from(d as Map))],
        delivers: j['delivers']! as bool,
        deliveryFee: Jod.fils((j['fee']! as num).toInt()),
        daysBefore: (j['days_before']! as num).toInt(),
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'en': nameEn,
        'ar': nameAr,
        'town': town.name,
        'words_en': wordsEn,
        'words_ar': wordsAr,
        'dishes': [for (final d in dishes) d.toJson()],
        'delivers': delivers,
        'fee': deliveryFee.fils,
        'days_before': daysBefore,
      };
}

/// waiting → accepted → cooked → onWay → delivered. A guide's order ends at
/// cooked: the guide takes the food to the trip.
enum FoodStatus { waiting, accepted, cooked, onWay, delivered, declined, cancelled }

/// One dish of an order, with the name and price at the time of ordering.
@immutable
class FoodLine {
  const FoodLine({required this.dishId, required this.nameEn, required this.nameAr, required this.count, required this.price});
  final String dishId, nameEn, nameAr;
  final int count;
  final Jod price;

  Jod get total => price * count;

  factory FoodLine.of(CookDish d, int count) => FoodLine(dishId: d.id, nameEn: d.nameEn, nameAr: d.nameAr, count: count, price: d.price);

  factory FoodLine.fromJson(Map<String, Object?> j) => FoodLine(
        dishId: j['id']! as String,
        nameEn: j['en']! as String,
        nameAr: j['ar']! as String,
        count: (j['n']! as num).toInt(),
        price: Jod.fils((j['price']! as num).toInt()),
      );

  Map<String, Object?> toJson() => {'id': dishId, 'en': nameEn, 'ar': nameAr, 'n': count, 'price': price.fils};
}

@immutable
class FoodOrder {
  const FoodOrder({
    required this.id,
    required this.cookId,
    required this.lines,
    required this.when,
    required this.createdAt,
    this.status = FoodStatus.waiting,
    this.delivery = Jod.zero,
    this.person = '',
    this.byVisitor = false,
    this.tripId,
    this.tripEn,
    this.tripAr,
    this.place = '',
    this.notes = '',
    this.card,
    this.reason,
    this.problem,
    this.serverNumber,
    this.cookName = '',
    this.phone = '',
  });

  final String id, cookId;
  final List<FoodLine> lines;

  /// When the food must be ready (trip) or delivered (person).
  final DateTime when;
  final DateTime createdAt;
  final FoodStatus status;
  final Jod delivery;

  /// Sample person or guide. Empty when the demo visitor ordered it.
  final String person;
  final bool byVisitor;

  /// Set when a guide ordered the food for a trip.
  final String? tripId, tripEn, tripAr;

  /// Delivery address or the public place where the trip eats.
  final String place;
  final String notes;

  /// Last four digits of the test card, when it was "paid".
  final String? card;
  final String? reason, problem;

  /// Set by the server. [phone] is of the person who ordered, and the cook
  /// gets it only after accepting.
  final String? serverNumber;
  final String cookName, phone;

  static const answerHours = 24;

  bool get forTrip => tripId != null;
  Jod get food => lines.fold(Jod.zero, (sum, l) => sum + l.total);
  Jod get total => food + delivery;
  int get portions => lines.fold(0, (n, l) => n + l.count);
  String get number => serverNumber ?? 'F-${(id.hashCode.abs() % 900) + 100}';

  bool isWaiting(DateTime now) => status == FoodStatus.waiting && deadline.isAfter(now);
  bool isEnded(DateTime now) => status == FoodStatus.waiting && !deadline.isAfter(now);

  /// 24 hours to answer, but never later than the meal itself.
  DateTime get deadline {
    final d = createdAt.add(const Duration(hours: answerHours));
    return d.isBefore(when) ? d : when;
  }

  int hoursLeft(DateTime now) => (deadline.difference(now).inMinutes / 60).ceil().clamp(0, answerHours);
  bool get isActive => const {FoodStatus.accepted, FoodStatus.cooked, FoodStatus.onWay}.contains(status);

  /// Finished for the cook, so it counts as earned.
  bool get isDone => status == FoodStatus.delivered || (forTrip && status == FoodStatus.cooked);

  FoodOrder copyWith({FoodStatus? status, String? reason, String? problem}) => FoodOrder(
        id: id,
        cookId: cookId,
        lines: lines,
        when: when,
        createdAt: createdAt,
        status: status ?? this.status,
        delivery: delivery,
        person: person,
        byVisitor: byVisitor,
        tripId: tripId,
        tripEn: tripEn,
        tripAr: tripAr,
        place: place,
        notes: notes,
        card: card,
        reason: reason ?? this.reason,
        problem: problem ?? this.problem,
        serverNumber: serverNumber,
        cookName: cookName,
        phone: phone,
      );

  /// [mine] is true for the orders the signed-in user made.
  factory FoodOrder.fromServer(Map<String, Object?> j, {required bool mine}) => FoodOrder(
        id: j['id']! as String,
        cookId: j['cook_id']! as String,
        serverNumber: j['number'] as String?,
        cookName: j['cook_name'] as String? ?? '',
        lines: [
          for (final l in (j['lines']! as List).cast<Map<Object?, Object?>>())
            FoodLine(
              dishId: l['id']! as String,
              nameEn: l['name']! as String,
              nameAr: l['name']! as String,
              count: (l['n']! as num).toInt(),
              price: Jod.fils((l['price']! as num).toInt()),
            ),
        ],
        when: DateTime.parse(j['when']! as String).toLocal(),
        createdAt: DateTime.parse(j['created_at']! as String).toLocal(),
        status: FoodStatus.values.byName(j['status']! as String),
        delivery: Jod.fils((j['delivery']! as num).toInt()),
        person: j['person'] as String? ?? '',
        byVisitor: mine,
        place: j['place'] as String? ?? '',
        phone: j['phone'] as String? ?? '',
        notes: j['notes'] as String? ?? '',
        reason: j['reason'] as String?,
        problem: j['problem'] as String?,
      );

  factory FoodOrder.fromJson(Map<String, Object?> j) => FoodOrder(
        id: j['id']! as String,
        cookId: j['cook']! as String,
        lines: [for (final l in j['lines']! as List) FoodLine.fromJson(Map<String, Object?>.from(l as Map))],
        when: DateTime.parse(j['when']! as String).toLocal(),
        createdAt: DateTime.parse(j['created']! as String).toLocal(),
        status: FoodStatus.values.byName(j['status']! as String),
        delivery: Jod.fils((j['delivery']! as num).toInt()),
        person: j['person'] as String? ?? '',
        byVisitor: j['visitor'] as bool? ?? false,
        tripId: j['trip'] as String?,
        tripEn: j['trip_en'] as String?,
        tripAr: j['trip_ar'] as String?,
        place: j['place'] as String? ?? '',
        notes: j['notes'] as String? ?? '',
        card: j['card'] as String?,
        reason: j['reason'] as String?,
        problem: j['problem'] as String?,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'cook': cookId,
        'lines': [for (final l in lines) l.toJson()],
        'when': when.toUtc().toIso8601String(),
        'created': createdAt.toUtc().toIso8601String(),
        'status': status.name,
        'delivery': delivery.fils,
        'person': person,
        'visitor': byVisitor,
        'trip': tripId,
        'trip_en': tripEn,
        'trip_ar': tripAr,
        'place': place,
        'notes': notes,
        'card': card,
        'reason': reason,
        'problem': problem,
      };
}
