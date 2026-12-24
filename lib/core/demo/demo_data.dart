import 'package:shared_preferences/shared_preferences.dart';

import '../../features/bookings/data/booking_store.dart';
import '../../features/bookings/models/booking.dart';
import '../../features/bookings/models/money.dart';
import '../../features/cooks/data/cook_store.dart';
import '../../features/cooks/models/cook.dart';
import '../../features/food/data/restaurant_catalog.dart' show JordanTown;
import '../../features/passport/data/experience_store.dart';
import '../../features/passport/data/passport_repository.dart';
import '../../features/passport/screens/progress_screens.dart' show ProgressCelebrations;
import '../../features/planner/plan_change.dart';
import '../../features/rewards/data/rewards_store.dart';
import '../../features/rewards/models/reward.dart';
import '../../features/transport/data/ride_store.dart';
import '../../features/transport/models/ride.dart';
import '../../features/trips/data/trip_plan_store.dart';
import '../../features/bookings/data/demo_booking_support.dart';
import 'demo_box.dart';
import 'demo_clock.dart';
import 'demo_mode.dart';

/// Starting data, reset and the date jump of the demo. All roles share
/// this data. Everything stays on the device and every person, provider and
/// price in it is invented and labelled as a sample.
abstract final class DemoData {
  static const _seeded = 'demo_seeded_v2';

  /// Loads the demo, putting the starting data in place the first time.
  static Future<void> prepare() async {
    if (!DemoMode.isActive) return;
    await DemoClock.load();
    if (await DemoBox.read(_seeded) == null) {
      await _seed();
      return;
    }
    // Demos that began before the home cooks existed get them now, without
    // losing anything.
    if (await DemoBox.read(_cooksSeeded) == null) await _seedCooks();
    await RewardsStore.instance.ensureLoaded();
  }

  static const _cooksSeeded = 'demo_seeded_cooks';

  static Future<void> _seedCooks() async {
    await CookStore.instance.demoSeed(_foodOrders());
    await DemoBox.write(_cooksSeeded, {'at': DemoClock.now().toUtc().toIso8601String()});
  }

  static List<FoodOrder> _foodOrders() {
    final now = DemoClock.now();
    DateTime day(int d, int h) => DateTime(now.year, now.month, now.day + d, h);
    final cook = sampleCooks.first;
    FoodLine line(String id, int n) => FoodLine.of(cook.dish(id)!, n);
    FoodOrder order(String id, List<FoodLine> lines, DateTime when, FoodStatus status, String person,
            {DateTime? createdAt, String place = '', String notes = '', String? tripId, String? tripEn, String? tripAr}) =>
        FoodOrder(
          id: id,
          cookId: cook.id,
          lines: lines,
          when: when,
          createdAt: createdAt ?? when.subtract(const Duration(days: 3)),
          status: status,
          delivery: tripId == null ? cook.deliveryFee : Jod.zero,
          person: person,
          place: place,
          notes: notes,
          tripId: tripId,
          tripEn: tripEn,
          tripAr: tripAr,
        );
    return [
      order('demo-food-1', [line('maqluba', 4)], day(-8, 13), FoodStatus.delivered, 'Marc D.', place: 'Sample Hotel, Wadi Musa'),
      order('demo-food-2', [line('dawali', 12)], day(-3, 12), FoodStatus.cooked, 'Hamza Al-Zawahra',
          place: 'Little Petra', tripId: 'demo-past-food', tripEn: 'Little Petra walk', tripAr: 'مشي البترا الصغيرة'),
      order('demo-food-3', [line('dawali', 16)], day(5, 9), FoodStatus.accepted, 'Hamza Al-Zawahra',
          createdAt: day(-2, 10), place: 'Little Petra', tripId: 'sample-petra-night', tripEn: 'Sunrise walk: the Siq & Little Petra', tripAr: 'مشي الشروق: السيق والبترا الصغيرة'),
      order('demo-food-4', [line('msakhan', 10)], day(8, 13), FoodStatus.waiting, 'Salma Odeh',
          createdAt: now.subtract(const Duration(hours: 18, minutes: 30)), place: 'Beidha picnic area', tripId: 'demo-guide-food', tripEn: 'Long walk to the Monastery', tripAr: 'مسير طويل للدير'),
      order('demo-food-5', [line('dawali', 2), line('maqluba', 1)], day(3, 19), FoodStatus.waiting, 'Lina H.',
          createdAt: now.subtract(const Duration(hours: 4, minutes: 30)), place: 'Sample Hotel, Wadi Musa', notes: 'No nuts, please'),
    ];
  }

  /// Removes everything done in the demo, for all roles, and puts the
  /// starting data back.
  static Future<void> reset() async {
    if (!DemoMode.isActive) return;
    await DemoClock.reset();
    await TripPlanStore.instance.resetDemo();
    await PlanAllowance.instance.reset();
    await DemoBookingSupport.clear();
    await _seed();
  }

  static Future<void> _seed() async {
    final now = DemoClock.now();
    DateTime day(int d, [int h = 8]) => DateTime(now.year, now.month, now.day + d, h);

    // Points follow the activities, so the ledger must not exist yet while
    // the activities change.
    RewardsStore.instance.clear();
    await PassportStore.instance.loadDemoSample();
    await BookingStore.instance.demoSeed([
      Booking(
        id: 'demo-past-1',
        model: BookingModel.groupTrip,
        source: BookingSource.demo,
        status: BookingStatus.completed,
        titleEn: 'Ajloun forest walk',
        titleAr: 'مشي في غابات عجلون',
        guideName: 'Salma Odeh',
        start: day(-9),
        participants: 2,
        amount: const Jod.dinars(40),
        amountComplete: true,
        createdAt: day(-16),
        destinationEn: 'Ajloun',
        destinationAr: 'عجلون',
        guideMark: GuideMark.present,
      ),
      Booking(
        id: 'demo-past-2',
        model: BookingModel.privateGuide,
        source: BookingSource.demo,
        status: BookingStatus.completed,
        titleEn: 'Private trip · Petra',
        titleAr: 'رحلة خاصة · البترا',
        guideName: 'Hamza Al-Zawahra',
        start: day(-6),
        participants: 2,
        amount: const Jod.dinars(60),
        amountComplete: true,
        createdAt: day(-13),
        destinationEn: 'Petra',
        destinationAr: 'البترا',
        guideMark: GuideMark.present,
      ),
    ]);
    await ExperienceStore.instance.demoSeed([
      ExperienceRecord(
        id: 'demo-experience-1',
        itemId: 'demo-cooking',
        titleEn: 'Cooking class, Amman',
        titleAr: 'درس طبخ، عمّان',
        placeEn: 'Amman',
        placeAr: 'عمّان',
        date: day(-4, 12),
        savedAt: day(-4, 15),
        status: ExperienceStatus.added,
      ),
    ]);
    await RideStore.instance.demoSeed(_rides(now, day));
    await _seedCooks();
    await RewardsStore.instance.demoSeed([
      Voucher(id: 'demo-v2', rewardId: 'ride-2', code: 'DEMO-4418', cost: 100, takenAt: day(-2, 12), until: day(28, 12)),
      Voucher(id: 'demo-v1', rewardId: 'meal-15', code: 'DEMO-4417', cost: 120, takenAt: day(-3, 12), until: day(27, 12)),
    ]);
    // The starting data is not news, so it is not celebrated.
    await ProgressCelebrations.reset();
    await DemoBox.write(_seeded, {'at': now.toUtc().toIso8601String()});
  }

  static List<Ride> _rides(DateTime now, DateTime Function(int, [int]) day) {
    Ride ride(String id, String offerId, int days, RideStatus status,
        {required String passenger, int people = 2, bool byVisitor = false, String? notes, DateTime? createdAt}) {
      final o = sampleRideOffers.firstWhere((x) => x.id == offerId);
      return Ride(
        id: id,
        offerId: o.id,
        providerEn: o.providerEn,
        providerAr: o.providerAr,
        from: o.from,
        to: o.to,
        start: day(days, o.hour),
        people: people,
        seats: o.seats,
        pickup: '',
        price: o.totalFor(people),
        perPerson: o.perPerson,
        status: status,
        createdAt: createdAt ?? day(days - 3, 12),
        passenger: passenger,
        byVisitor: byVisitor,
        notes: notes,
      );
    }

    return [
      ride('demo-ride-0', 'pr-amman-petra', -7, RideStatus.completed, passenger: '', byVisitor: true),
      ride('demo-ride-1', 'pr-amman-petra', -14, RideStatus.completed, passenger: 'Omar S.'),
      ride('demo-ride-2', 'pr-petra-rum', -10, RideStatus.completed, passenger: 'Lina H.', people: 3),
      ride('demo-ride-3', 'pr-amman-petra', 2, RideStatus.confirmed, passenger: 'Lina H.', createdAt: day(-1, 12)),
      ride('demo-ride-4', 'pr-amman-petra', 8, RideStatus.waiting,
          passenger: 'Omar S.', createdAt: now.subtract(const Duration(hours: 18, minutes: 30))),
      ride('demo-ride-5', 'pr-petra-rum', 10, RideStatus.waiting,
          passenger: 'Marc D.', people: 3, createdAt: now.subtract(const Duration(hours: 4, minutes: 30))),
    ];
  }

  /// The next accepted trip or ride of the visitor, or null.
  static DateTime? get nextTripDay {
    final now = DemoClock.now();
    final starts = [
      for (final b in BookingStore.instance.demoBookings)
        if (b.status == BookingStatus.confirmed && b.cancellation == null && b.start.isAfter(now)) b.start,
      for (final r in RideStore.instance.visitorRides)
        if (r.status == RideStatus.confirmed && r.start.isAfter(now)) r.start,
    ]..sort();
    return starts.firstOrNull;
  }

  /// Moves the demo to just after the start of [nextTripDay].
  static Future<bool> jumpToTripDay() async {
    final target = nextTripDay;
    if (target == null) return false;
    await DemoClock.jumpTo(target.add(const Duration(minutes: 5)));
    BookingStore.instance.demoClockMoved();
    RideStore.instance.demoClockMoved();
    CookStore.instance.demoClockMoved();
    return true;
  }

  // ── Last role, so a restart of the demo app returns to it ──────────────

  static const _roleKey = 'demo_role';

  static Future<DemoRole?> savedRole() async {
    final prefs = await SharedPreferences.getInstance();
    return DemoRole.values.where((r) => r.name == prefs.getString(_roleKey)).firstOrNull;
  }

  static Future<void> saveRole(DemoRole? role) async {
    final prefs = await SharedPreferences.getInstance();
    role == null ? await prefs.remove(_roleKey) : await prefs.setString(_roleKey, role.name);
  }

}

/// Names used when a demo ride has no written pickup address.
String demoPickup(Ride r, {required bool arabic}) => r.pickup.isNotEmpty
    ? r.pickup
    : switch (r.from) {
        JordanTown.amman => arabic ? 'الدوار السابع' : '7th Circle',
        _ => arabic ? r.from.nameAr : r.from.nameEn,
      };
