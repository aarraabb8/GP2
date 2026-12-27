import 'package:flutter/foundation.dart';

import '../../../core/data/live_service.dart';
import '../../../core/demo/demo_box.dart';
import '../../../core/demo/demo_clock.dart';
import '../../../core/demo/demo_mode.dart';
import '../../bookings/data/booking_store.dart';
import '../../bookings/models/money.dart';
import '../../food/data/restaurant_catalog.dart' show JordanTown;
import '../models/cook.dart';

enum FoodIssue { unavailable, tooLate, dayOff, tooMany, noDelivery, nothingChosen }

/// Home cooks and food orders. With the server ([live]) everything is real:
/// the server decides prices, limits and who may do what, and a refused step
/// throws a BackendFailure. In the demo it all stays on the device. Without
/// the server functions there are only samples to look at.
class CookStore extends ChangeNotifier with LiveService {
  CookStore._();
  static final CookStore instance = CookStore._();
  static const _box = 'cooks_v1';

  List<Cook> _cooks = const [];
  List<FoodOrder> _orders = const [];
  Set<String> _daysOff = const {};
  bool _loaded = false;
  int _counter = 0;

  // From the server.
  List<Cook> _liveCooks = const [];
  List<FoodOrder> _myOrders = const [], _kitchenOrders = const [];
  Cook? _kitchen;
  bool _kitchenLoaded = false;

  bool get available => DemoMode.isActive || live;
  DateTime now() => DemoClock.now();

  List<Cook> get cooks => live ? _liveCooks : (available ? _cooks : const []);
  List<FoodOrder> get orders => live
      ? (isOwner ? [..._myOrders.reversed, ..._kitchenOrders] : const [])
      : available
          ? _orders
          : const [];

  /// What the screens show. The samples appear only when nothing is real yet.
  List<Cook> get shown => available ? cooks : (phase == ServicePhase.preview ? sampleCooks : const []);

  Cook? cook(String? id) =>
      shown.where((c) => c.id == id).firstOrNull ?? (live && _kitchen?.id == id ? _kitchen : null);
  FoodOrder? order(String id) => orders.where((o) => o.id == id).firstOrNull;

  /// The cook the visitor plays, and what was ordered from her.
  Cook? get mine => live ? (isOwner ? _kitchen : null) : cooks.where((c) => c.id == Cook.mineId).firstOrNull;
  List<FoodOrder> get mineOrders =>
      live ? (isOwner ? _kitchenOrders : const []) : [for (final o in orders) if (o.cookId == Cook.mineId) o];

  /// The kitchen of the signed-in cook was asked for and answered.
  bool get kitchenLoaded => _kitchenLoaded && isOwner;

  /// Deliveries the visitor ordered as a tourist, newest first.
  List<FoodOrder> get visitorOrders => [for (final o in orders.reversed) if (o.byVisitor && !o.forTrip) o];

  /// The latest food order of a trip.
  FoodOrder? orderOfTrip(String tripId) => orders.reversed.where((o) => o.tripId == tripId).firstOrNull;

  static String _day(DateTime d) => '${d.year}-${d.month}-${d.day}';
  bool isDayOff(Cook c, DateTime d) => live ? c.daysOff.contains(jsonDay(d)) : c.mine && _daysOff.contains(_day(d));

  Future<void> ensureLoaded() async {
    if (ServerCalls.source != null) return loadLive(_read);
    if (!available || _loaded) return;
    final j = await DemoBox.read(_box);
    if (_loaded) return;
    try {
      _cooks = j == null ? sampleCooks : [for (final c in j['cooks']! as List) Cook.fromJson(Map<String, Object?>.from(c as Map))];
      _orders = [for (final o in (j?['orders'] as List? ?? const [])) FoodOrder.fromJson(Map<String, Object?>.from(o as Map))];
      _daysOff = {...(j?['days_off'] as List? ?? const []).cast<String>()};
    } on Object {
      _cooks = sampleCooks;
      _orders = const [];
      _daysOff = const {};
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> _changed() async {
    notifyListeners();
    await DemoBox.write(_box, {
      'cooks': [for (final c in _cooks) c.toJson()],
      'orders': [for (final o in _orders) o.toJson()],
      'days_off': [..._daysOff],
    });
  }

  Future<void> _again() => loadLive(_read, fresh: true);

  Future<void> _read() async {
    final cooks = [for (final r in jsonRows(await callServer('home_cooks'))) Cook.fromServer(r)];
    final orders = !signedIn ? const <FoodOrder>[] : [for (final r in jsonRows(await callServer('my_food_orders'))) FoodOrder.fromServer(r, mine: true)];
    if (!isOwner) _kitchenLoaded = false;
    _liveCooks = cooks;
    _myOrders = orders;
  }

  /// Loads the kitchen of the signed-in cook with its orders.
  Future<void> loadKitchen() => loadLive(fresh: true, () async {
        await _read();
        final k = await callServer('my_kitchen');
        _kitchenOrders = [for (final r in jsonRows(await callServer('cook_orders'))) FoodOrder.fromServer(r, mine: false)];
        _kitchen = k == null ? null : Cook.fromServer(Map<String, Object?>.from(k as Map));
        _kitchenLoaded = true;
      });

  Future<void> _asCook(String function, Map<String, Object?> params) async {
    await callServer(function, params);
    await loadKitchen();
  }

  /// Opens or changes the kitchen page of the signed-in cook.
  Future<void> saveKitchen({required JordanTown town, required String words, required bool delivers, required Jod fee, required int daysBefore}) =>
      _asCook('save_kitchen', {'p_town': town.name, 'p_words': words.trim(), 'p_delivers': delivers, 'p_fee_fils': fee.fils, 'p_days_before': daysBefore});

  // ── Ordering ───────────────────────────────────────────────────────────

  /// First day the cook can still take an order for.
  DateTime firstDay(Cook c) {
    final n = now();
    return DateTime(n.year, n.month, n.day + c.daysBefore);
  }

  /// Portions of a dish already promised on [day].
  int promised(String cookId, String dishId, DateTime day) => live ? (cook(cookId)?.promised['$dishId ${jsonDay(day)}'] ?? 0) : [
        for (final o in orders)
          if (o.cookId == cookId && _day(o.when) == _day(day) && (o.isWaiting(now()) || o.isActive || o.isDone))
            for (final l in o.lines)
              if (l.dishId == dishId) l.count,
      ].fold(0, (a, b) => a + b);

  /// Why this order cannot be made, or null.
  FoodIssue? check(Cook c, Map<String, int> counts, DateTime when, {bool delivery = false}) =>
      available ? problemWith(c, counts, when, delivery: delivery) : FoodIssue.unavailable;

  /// What is wrong with the order itself, also while ordering is not active.
  FoodIssue? problemWith(Cook c, Map<String, int> counts, DateTime when, {bool delivery = false}) {
    final chosen = counts.entries.where((e) => e.value > 0);
    if (chosen.isEmpty) return FoodIssue.nothingChosen;
    if (delivery && !c.delivers) return FoodIssue.noDelivery;
    if (DateTime(when.year, when.month, when.day).isBefore(firstDay(c)) || !when.isAfter(now())) return FoodIssue.tooLate;
    if (isDayOff(c, when)) return FoodIssue.dayOff;
    for (final MapEntry(key: id, value: n) in chosen) {
      final d = c.dish(id);
      if (d == null || !d.available || promised(c.id, id, when) + n > d.maxPerDay) return FoodIssue.tooMany;
    }
    return null;
  }

  /// Sends an order. The cook must still accept it.
  Future<(FoodIssue?, FoodOrder?)> placeOrder({
    required Cook cook,
    required Map<String, int> counts,
    required DateTime when,
    required String place,
    String notes = '',
    String phone = '',
    String? card,
    String? tripId,
    String? tripEn,
    String? tripAr,
  }) async {
    final delivery = tripId == null;
    final issue = check(cook, counts, when, delivery: delivery);
    if (issue != null) return (issue, null);
    if (live) {
      final id = await callServer('place_food_order', {
        'p_cook': cook.id,
        'p_items': {for (final MapEntry(:key, :value) in counts.entries) if (value > 0) key: value},
        'p_when': jordanTime(when, when.hour).toUtc().toIso8601String(),
        'p_place': place.trim(),
        'p_phone': phone.trim(),
        'p_notes': notes.trim(),
      });
      await _again();
      return (null, order('$id'));
    }
    final o = FoodOrder(
      id: 'f${now().microsecondsSinceEpoch}-${_counter++}',
      cookId: cook.id,
      lines: [for (final d in cook.dishes) if ((counts[d.id] ?? 0) > 0) FoodLine.of(d, counts[d.id]!)],
      when: when,
      createdAt: now(),
      delivery: delivery ? cook.deliveryFee : Jod.zero,
      byVisitor: true,
      place: place.trim(),
      notes: notes.trim(),
      card: card,
      tripId: tripId,
      tripEn: tripEn,
      tripAr: tripAr,
    );
    _orders = [..._orders, o];
    await _changed();
    return (null, o);
  }

  Future<void> _set(FoodOrder o) async {
    _orders = [for (final x in _orders) x.id == o.id ? o : x];
    await _changed();
  }

  /// The tourist cancels before the cook accepted.
  Future<bool> cancel(String id) async {
    final o = order(id);
    if (o == null || o.status != FoodStatus.waiting) return false;
    if (live) {
      await callServer('cancel_food_order', {'p_order': id});
      await _again();
      return true;
    }
    await _set(o.copyWith(status: FoodStatus.cancelled));
    return true;
  }

  Future<void> reportProblem(String id, String text) async {
    if (live) {
      await callServer('report_service_problem', {'p_kind': 'food', 'p_ref': id, 'p_body': text.trim()});
      return _again();
    }
    final o = order(id);
    if (o != null) await _set(o.copyWith(problem: text.trim()));
  }

  // ── The cook ───────────────────────────────────────────────────────────

  Future<bool> accept(String id) async {
    final o = order(id);
    if (o == null || !o.isWaiting(now())) return false;
    if (live) {
      await _asCook('answer_food_order', {'p_order': id, 'p_accept': true});
      return true;
    }
    await _set(o.copyWith(status: FoodStatus.accepted));
    // A trip with food opens for travellers once the cook has accepted.
    if (o.forTrip) await BookingStore.instance.demoFoodAnswered(o.tripId!, accepted: true);
    return true;
  }

  Future<bool> decline(String id, {required String reason}) async {
    final o = order(id);
    if (o == null || !(o.isWaiting(now()) || o.status == FoodStatus.accepted)) return false;
    if (live) {
      await _asCook('answer_food_order', {'p_order': id, 'p_accept': false, 'p_reason': reason});
      return true;
    }
    await _set(o.copyWith(status: FoodStatus.declined, reason: reason));
    if (o.forTrip) await BookingStore.instance.demoFoodAnswered(o.tripId!, accepted: false);
    return true;
  }

  /// The next step of an accepted order, or null when nothing is left.
  static FoodStatus? nextStep(FoodOrder o) => switch (o.status) {
        FoodStatus.accepted => FoodStatus.cooked,
        FoodStatus.cooked when !o.forTrip => FoodStatus.onWay,
        FoodStatus.onWay => FoodStatus.delivered,
        _ => null,
      };

  /// Cooking can be recorded from the day before the meal.
  bool canAdvance(FoodOrder o) => nextStep(o) != null && o.when.difference(now()).inHours < 24;

  Future<bool> advance(String id) async {
    final o = order(id);
    if (o == null || !canAdvance(o)) return false;
    if (live) {
      await _asCook('advance_food_order', {'p_order': id});
      return true;
    }
    await _set(o.copyWith(status: nextStep(o)));
    return true;
  }

  Future<void> _setMine(Cook c) async {
    if (!available) return;
    _cooks = [for (final x in _cooks) x.id == c.id ? c : x];
    await _changed();
  }

  Future<void> setDish(CookDish d) async {
    final c = mine;
    if (c == null) return;
    if (live) return _saveDish(d, id: d.id);
    await _setMine(c.copyWith(dishes: c.dish(d.id) == null ? [...c.dishes, d] : [for (final x in c.dishes) x.id == d.id ? d : x]));
  }

  Future<void> _saveDish(CookDish d, {String? id}) => _asCook('save_dish', {
        'p_id': id,
        'p_name': d.nameEn,
        'p_about': d.aboutEn,
        'p_price_fils': d.price.fils,
        'p_facts': [for (final f in d.facts) f.name],
        'p_max': d.maxPerDay,
        'p_available': d.available,
      });

  Future<void> addDish({required String name, required String about, required Jod price, required Set<DishFact> facts, required int maxPerDay}) =>
      (live ? _saveDish : setDish)(CookDish(
        id: 'd${now().microsecondsSinceEpoch}-${_counter++}',
        nameEn: name.trim(),
        nameAr: name.trim(),
        aboutEn: about.trim(),
        aboutAr: about.trim(),
        price: price,
        facts: facts,
        maxPerDay: maxPerDay,
      ));

  Future<void> setDelivery({bool? delivers, Jod? fee, int? daysBefore}) async {
    final c = mine;
    if (c != null && live) {
      return saveKitchen(town: c.town, words: c.wordsEn, delivers: delivers ?? c.delivers, fee: fee ?? c.deliveryFee, daysBefore: daysBefore ?? c.daysBefore);
    }
    if (c != null) await _setMine(c.copyWith(delivers: delivers, deliveryFee: fee, daysBefore: daysBefore));
  }

  /// Marks or clears a day off. Refused when an accepted order is on it.
  Future<bool> toggleDayOff(DateTime d) async {
    if (live) {
      final off = mine?.daysOff.contains(jsonDay(d)) ?? false;
      await _asCook('set_cook_day_off', {'p_day': jsonDay(d), 'p_off': !off});
      return true;
    }
    final key = _day(d);
    if (_daysOff.contains(key)) {
      _daysOff = {..._daysOff}..remove(key);
    } else {
      if (mineOrders.any((o) => o.isActive && _day(o.when) == key)) return false;
      _daysOff = {..._daysOff, key};
    }
    await _changed();
    return true;
  }

  // ── Demo data ──────────────────────────────────────────────────────────

  Future<void> demoSeed(List<FoodOrder> samples) async {
    if (!available) return;
    _cooks = sampleCooks;
    _orders = samples;
    _daysOff = const {};
    _loaded = true;
    await _changed();
  }

  void demoClockMoved() => notifyListeners();

  void clear() {
    forgetLive();
    _liveCooks = const [];
    _myOrders = const [];
    _kitchenOrders = const [];
    _kitchen = null;
    _kitchenLoaded = false;
    _cooks = const [];
    _orders = const [];
    _daysOff = const {};
    _loaded = false;
  }
}

/// SAMPLE cooks. No such person agreed to anything; every screen says so.
const List<Cook> sampleCooks = [
  Cook(
    id: 'umm-saeed',
    nameEn: 'Umm Saeed',
    nameAr: 'أم سعيد',
    town: JordanTown.wadiMusa,
    wordsEn: 'Dawali and maqluba, the way my mother made them.',
    wordsAr: 'دوالي ومقلوبة، مثل ما كانت تعملهم أمي.',
    dishes: [
      CookDish(id: 'dawali', nameEn: 'Dawali', nameAr: 'دوالي', aboutEn: 'Stuffed vine leaves with rice and meat', aboutAr: 'ورق عنب محشي رز ولحمة', price: Jod.dinars(5), facts: {DishFact.meat}),
      CookDish(id: 'maqluba', nameEn: 'Maqluba', nameAr: 'مقلوبة', aboutEn: 'Rice, chicken and eggplant', aboutAr: 'رز ودجاج وباذنجان', price: Jod.dinars(6), facts: {DishFact.meat}),
      CookDish(id: 'msakhan', nameEn: 'Msakhan', nameAr: 'مسخّن', aboutEn: 'Bread, onion, sumac and chicken', aboutAr: 'خبز وبصل وسماق ودجاج', price: Jod.dinars(5), facts: {DishFact.meat, DishFact.gluten}),
    ],
  ),
  Cook(
    id: 'umm-rami',
    nameEn: 'Umm Rami',
    nameAr: 'أم رامي',
    town: JordanTown.wadiMusa,
    wordsEn: 'Mansaf for a crowd, galayet bandora for a slow morning.',
    wordsAr: 'منسف للجمعة، وقلاية بندورة للصبح الرايق.',
    dishes: [
      CookDish(id: 'mansaf', nameEn: 'Mansaf', nameAr: 'منسف', aboutEn: 'Lamb with jameed and rice', aboutAr: 'لحمة مع جميد ورز', price: Jod.dinars(8), facts: {DishFact.meat, DishFact.dairy, DishFact.nuts}),
      CookDish(id: 'galaya', nameEn: 'Galayet bandora', nameAr: 'قلاية بندورة', aboutEn: 'Tomato pan with olive oil and bread', aboutAr: 'بندورة بزيت الزيتون مع خبز', price: Jod.dinars(4), facts: {DishFact.vegetarian, DishFact.gluten}),
    ],
  ),
  Cook(
    id: 'abu-laith',
    nameEn: 'Abu Laith',
    nameAr: 'أبو ليث',
    town: JordanTown.wadiRum,
    wordsEn: 'Zarb from the sand oven, with bread and salads.',
    wordsAr: 'زرب من فرن الرمل، مع خبز وسلطات.',
    delivers: false,
    dishes: [
      CookDish(id: 'zarb', nameEn: 'Zarb', nameAr: 'زرب', aboutEn: 'Meat and vegetables from the sand oven', aboutAr: 'لحمة وخضار من فرن الرمل', price: Jod.dinars(9), facts: {DishFact.meat}, maxPerDay: 40),
      CookDish(id: 'bread-salads', nameEn: 'Bread and salads', nameAr: 'خبز وسلطات', aboutEn: 'Shrak bread and three salads', aboutAr: 'خبز شراك وثلاث سلطات', price: Jod.dinars(3), facts: {DishFact.vegetarian, DishFact.gluten}, maxPerDay: 40),
    ],
  ),
];
