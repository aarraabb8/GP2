import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/core/demo/demo_clock.dart';
import 'package:jordan_side/core/demo/demo_data.dart';
import 'package:jordan_side/core/demo/demo_mode.dart';
import 'package:jordan_side/core/theme/app_theme.dart';
import 'package:jordan_side/features/bookings/booking_config.dart';
import 'package:jordan_side/features/bookings/data/booking_store.dart';
import 'package:jordan_side/features/bookings/data/demo_trips.dart';
import 'package:jordan_side/features/bookings/models/booking.dart';
import 'package:jordan_side/features/bookings/models/family_suitability.dart';
import 'package:jordan_side/features/bookings/models/group_trip.dart';
import 'package:jordan_side/features/bookings/models/money.dart';
import 'package:jordan_side/features/bookings/models/price_quote.dart';
import 'package:jordan_side/features/bookings/screens/group_trips_screen.dart';
import 'package:jordan_side/features/bookings/screens/guide_trips_screen.dart';
import 'package:jordan_side/features/bookings/screens/my_bookings_screen.dart';
import 'package:jordan_side/features/cooks/data/cook_store.dart';
import 'package:jordan_side/features/cooks/models/cook.dart';
import 'package:jordan_side/features/cooks/screens/cook_screens.dart';
import 'package:jordan_side/features/cooks/screens/cook_workspace_screen.dart';
import 'package:jordan_side/features/cooks/screens/guide_food.dart';
import 'package:jordan_side/features/discover/screens/home_screen.dart';
import 'package:jordan_side/features/food/data/restaurant_catalog.dart' show JordanTown;
import 'package:jordan_side/features/guides_providers/screens/locals_screen.dart';
import 'package:jordan_side/features/passport/data/experience_store.dart';
import 'package:jordan_side/features/passport/data/passport_repository.dart';
import 'package:jordan_side/features/payments/test_payment_screen.dart';
import 'package:jordan_side/features/planner/engine/planner_models.dart';
import 'package:jordan_side/features/planner/engine/trip_planner_engine.dart';
import 'package:jordan_side/features/planner/plan_change.dart';
import 'package:jordan_side/features/planner/screens/change_plan_screen.dart';
import 'package:jordan_side/features/planner/screens/plan_screen.dart';
import 'package:jordan_side/features/profile/screens/profile_screen.dart';
import 'package:jordan_side/features/rewards/data/rewards_store.dart';
import 'package:jordan_side/features/transport/data/ride_store.dart';
import 'package:jordan_side/features/transport/data/transport_estimator.dart';
import 'package:jordan_side/features/transport/screens/getting_there_screen.dart';
import 'package:jordan_side/features/trips/data/trip_plan_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> freshDemo() async {
  SharedPreferences.setMockInitialValues({});
  DemoMode.end();
  DemoMode.debugEnabledOverride = true;
  DemoClock.offset.value = Duration.zero;
  BookingStore.instance.debugReset();
  PassportStore.instance.debugReset();
  TripPlanStore.instance.debugReset();
  RideStore.instance.clear();
  CookStore.instance.clear();
  PlanAllowance.instance.clear();
  ExperienceStore.instance.clear();
  RewardsStore.instance.clear();
  DemoMode.start();
  await DemoData.prepare();
}

void main() {
  final cooks = CookStore.instance;
  final bookings = BookingStore.instance;
  late String? Function() originalRealUserId;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    for (final (family, file) in const [
      ('ReadexPro', 'ReadexPro-Regular'),
      ('ReadexPro', 'ReadexPro-Medium'),
      ('ReemKufi', 'ReemKufi-SemiBold'),
      ('CormorantGaramond', 'CormorantGaramond-SemiBold'),
    ]) {
      await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(File('assets/fonts/$file.ttf').readAsBytesSync())))).load();
    }
    await Supabase.initialize(
      url: 'https://placeholder-test-project.supabase.co',
      publishableKey: 'test-only-placeholder-key',
      authOptions: const FlutterAuthClientOptions(localStorage: EmptyLocalStorage(), detectSessionInUri: false, autoRefreshToken: false),
    );
  });

  setUp(() async {
    originalRealUserId = DemoMode.realUserId;
    DemoMode.realUserId = () => null;
    await freshDemo();
  });
  tearDown(() {
    DemoMode.end();
    DemoMode.debugEnabledOverride = null;
    DemoMode.realUserId = originalRealUserId;
    DemoClock.offset.value = Duration.zero;
  });

  DateTime inDays(int d, [int h = 13]) {
    final n = cooks.now();
    return DateTime(n.year, n.month, n.day + d, h);
  }

  Future<FoodOrder> order({int days = 4, String cookId = 'umm-saeed', Map<String, int> counts = const {'dawali': 2}}) async {
    final (issue, o) = await cooks.placeOrder(cook: cooks.cook(cookId)!, counts: counts, when: inDays(days), place: 'A hotel', card: '4242');
    expect(issue, isNull);
    return o!;
  }

  Future<GroupTrip> guideTrip({String cookId = 'umm-saeed', String dish = 'dawali', int capacity = 10}) async {
    final choice = FoodChoice(cooks.cook(cookId)!, {dish});
    final start = inDays(9, 8);
    final (trip, server) = await bookings.publishTrip(GroupTrip(
      id: 'draft', titleEn: 'Long walk', titleAr: 'مسير', destinationEn: 'Petra', destinationAr: 'البترا', guideName: 'Hamza Al-Zawahra',
      start: start, end: start.add(const Duration(hours: 5)), meetingPointEn: 'Gate', meetingPointAr: 'البوابة',
      capacity: capacity, bookedSeats: 0, pricePerSeat: const Jod.dinars(20) + choice.perPerson,
      family: const FamilySuitability(childrenAllowed: true, familyFriendly: true),
      cookId: choice.cook.id, foodEn: choice.en, foodAr: choice.ar, food: TripFood.waiting,
    ));
    expect(server, isFalse);
    expect(await askCook(trip, choice, 'Little Petra'), isNull);
    return trip;
  }

  Future<bool> visible(String id) async => (await bookings.groupTrips()).trips.any((t) => t.id == id);

  group('test cards', () {
    test('only the test cards are accepted, and the date must be ahead', () {
      expect(TestCards.isTest('4242 4242 4242 4242'), isTrue);
      expect(TestCards.isTest('5555 5555 5555 4444'), isFalse);
      expect(TestCards.isTest(''), isFalse);
      final now = DateTime(2026, 12, 24);
      expect(TestCards.expiryOk('12/26', now), isTrue);
      expect(TestCards.expiryOk('11/26', now), isFalse);
      expect(TestCards.expiryOk('13/30', now), isFalse);
      expect(TestCards.expiryOk('1230', now), isFalse);
    });
  });

  group('food orders', () {
    test('paid, accepted, cooked, on its way, delivered', () async {
      final o = await order(days: 1);
      expect(o.total, const Jod.dinars(12));
      expect(o.isWaiting(cooks.now()), isTrue);
      expect(await cooks.advance(o.id), isFalse, reason: 'not accepted yet');
      expect(await cooks.accept(o.id), isTrue);
      expect(await cooks.accept(o.id), isFalse, reason: 'only once');
      await DemoClock.jumpTo(inDays(1, 9));
      for (final s in [FoodStatus.cooked, FoodStatus.onWay, FoodStatus.delivered]) {
        expect(await cooks.advance(o.id), isTrue);
        expect(cooks.order(o.id)!.status, s);
      }
      expect(await cooks.advance(o.id), isFalse);
    });

    test('refused: today, a day off, too many, a cook who does not deliver', () async {
      final um = cooks.cook('umm-saeed')!;
      expect(cooks.check(um, {'dawali': 1}, inDays(0, 23), delivery: true), FoodIssue.tooLate);
      expect(cooks.check(um, const {}, inDays(3), delivery: true), FoodIssue.nothingChosen);
      expect(await cooks.toggleDayOff(inDays(6)), isTrue);
      expect(cooks.check(um, {'dawali': 1}, inDays(6), delivery: true), FoodIssue.dayOff);
      expect(await cooks.toggleDayOff(inDays(5)), isFalse, reason: 'an accepted order is on it');
      // 16 of 30 dawali are already promised in five days.
      expect(cooks.check(um, {'dawali': 14}, inDays(5), delivery: true), isNull);
      expect(cooks.check(um, {'dawali': 15}, inDays(5), delivery: true), FoodIssue.tooMany);
      expect(cooks.check(cooks.cook('abu-laith')!, {'zarb': 1}, inDays(3), delivery: true), FoodIssue.noDelivery);
      expect(cooks.check(cooks.cook('abu-laith')!, {'zarb': 1}, inDays(3)), isNull);
    });

    test('an order with no answer ends after 24 hours', () async {
      final o = await order();
      await DemoClock.jumpTo(cooks.now().add(const Duration(hours: 25)));
      expect(cooks.order(o.id)!.isEnded(cooks.now()), isTrue);
      expect(await cooks.accept(o.id), isFalse);
    });

    test('orders and dishes survive a restart, the card number is never kept', () async {
      final o = await order();
      await cooks.addDish(name: 'Kofta', about: '', price: const Jod.fils(4500), facts: {DishFact.meat}, maxPerDay: 10);
      cooks.clear();
      await cooks.ensureLoaded();
      expect(cooks.order(o.id)!.card, '4242');
      expect(cooks.mine!.dishes.last.price, const Jod.fils(4500));
      final prefs = await SharedPreferences.getInstance();
      for (final k in prefs.getKeys()) {
        expect('${prefs.get(k)}'.contains(TestCards.works), isFalse);
      }
    });

    test('outside the demo there are no cooks and nothing can be ordered', () async {
      final um = cooks.cook('umm-saeed')!;
      DemoMode.end();
      expect(cooks.cooks, isEmpty);
      expect((await cooks.placeOrder(cook: um, counts: {'dawali': 1}, when: inDays(3), place: 'x')).$1, FoodIssue.unavailable);
    });

    test('a demo from before the cooks existed gets them without losing anything', () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('demo_seeded_cooks_${DemoMode.demoUserId}');
      final lifetime = RewardsStore.instance.lifetime;
      cooks.clear();
      await DemoData.prepare();
      expect(cooks.mineOrders, isNotEmpty);
      expect(RewardsStore.instance.lifetime, lifetime);
    });
  });

  group('food on a trip', () {
    test('travellers see the trip only after the cook accepts', () async {
      final t = await guideTrip();
      expect(await visible(t.id), isFalse);
      final o = cooks.orderOfTrip(t.id)!;
      expect(o.total, const Jod.dinars(50));
      expect(await cooks.accept(o.id), isTrue);
      expect(await visible(t.id), isTrue);
      expect(bookings.demoGuideTrip(t.id)!.pricePerSeat, const Jod.dinars(25));
    });

    test('declined: another cook at a new price, or no food', () async {
      final t = await guideTrip();
      await cooks.decline(cooks.orderOfTrip(t.id)!.id, reason: 'x');
      expect(bookings.demoGuideTrip(t.id)!.food, TripFood.declined);
      final other = FoodChoice(cooks.cook('umm-rami')!, {'mansaf'});
      expect(await askCook(bookings.demoGuideTrip(t.id)!, other, 'Little Petra'), isNull);
      await bookings.demoChangeFood(t.id, cookId: other.cook.id, en: other.en, ar: other.ar, pricePerSeat: const Jod.dinars(20) + other.perPerson);
      await cooks.accept(cooks.orderOfTrip(t.id)!.id);
      final now = bookings.demoGuideTrip(t.id)!;
      expect((now.cookId, now.food, now.published, now.pricePerSeat), ('umm-rami', TripFood.accepted, true, const Jod.dinars(28)));

      await bookings.demoDropFood(t.id, pricePerSeat: const Jod.dinars(20));
      final plain = bookings.demoGuideTrip(t.id)!;
      expect((plain.cookId, plain.foodEn, plain.food, plain.published), (null, null, TripFood.none, true));
    });

    test('a booked traveller gets everything back when the food falls through', () async {
      final t = await guideTrip();
      final o = cooks.orderOfTrip(t.id)!;
      await cooks.accept(o.id);
      final b = await bookings.bookGroupTrip(trip: bookings.demoGuideTrip(t.id)!, seats: 2, services: const [], testCard: '4242');
      await DemoClock.jumpTo(b.start.subtract(const Duration(hours: 5)));
      expect(bookings.refundFor(b).refund, Jod.zero);
      await cooks.decline(o.id, reason: 'x');
      expect(bookings.demoFoodChanged(b), isTrue);
      expect(bookings.refundFor(b).refund, const Jod.dinars(50));
    });

    test('the server never gets the demo food fields', () {
      final t = GroupTrip(
        id: 'x', titleEn: 'x', titleAr: 'x', destinationEn: 'x', destinationAr: 'x', guideName: 'x', start: DateTime(2027), end: DateTime(2027, 1, 2),
        meetingPointEn: 'x', meetingPointAr: 'x', capacity: 5, bookedSeats: 0, pricePerSeat: const Jod.dinars(20),
        family: const FamilySuitability(childrenAllowed: true, familyFriendly: true),
      );
      expect(t.toJson().keys.where((k) => k.startsWith('demo_')), isEmpty);
    });
  });

  group('paying for a trip', () {
    test('paid is confirmed at once; 48 h all back, 24 h half, then nothing', () async {
      final trip = (await bookings.groupTrips()).trips.firstWhere((t) => t.id == 'sample-petra-night');
      final b = await bookings.bookGroupTrip(trip: trip, seats: 2, services: const [], testCard: '4242');
      expect((b.status, b.payment, b.testCard), (BookingStatus.confirmed, PaymentStatus.paid, '4242'));
      expect(bookings.refundFor(b).refund, const Jod.dinars(50));
      await DemoClock.jumpTo(b.start.subtract(const Duration(hours: 30)));
      expect(bookings.refundFor(b).refund, const Jod.dinars(25));
      await DemoClock.jumpTo(b.start.subtract(const Duration(hours: 2)));
      expect(bookings.refundFor(b).refund, Jod.zero);
    });

    test('a private guide accepts first, then it is paid', () async {
      final b = await bookings.requestPrivateGuide(
        guideKey: 'Hamza Al-Zawahra', guideName: 'Hamza Al-Zawahra', destinationEn: 'Petra', destinationAr: 'البترا',
        start: inDays(6), participants: 2, services: const [],
        quote: PriceQuote.privateGuide(guideFee: const Jod.dinars(20), participants: 2, selected: const [], config: bookings.config),
      );
      expect(b.status, BookingStatus.awaitingGuide);
      expect(b.amountComplete, isTrue);
      expect(await bookings.demoPay(b.id, '4242'), isFalse, reason: 'not accepted yet');
      await bookings.demoRespond(b.id, accept: true);
      expect(bookings.byId(b.id)!.awaitsPayment, isTrue);
      expect(await bookings.demoPay(b.id, '4242'), isTrue);
      expect(bookings.byId(b.id)!.status, BookingStatus.confirmed);
      expect(await bookings.demoPay(b.id, '4242'), isFalse, reason: 'only once');
    });

    test('a card given outside the demo never confirms or pays anything', () async {
      DemoMode.end();
      expect(bookings.config, same(BookingConfig.current));
      final trip = demoGroupTrips(DateTime.now()).first;
      final b = await bookings.bookGroupTrip(trip: trip, seats: 1, services: const [], testCard: '4242');
      expect((b.status, b.payment, b.testCard), (BookingStatus.pending, PaymentStatus.notCollected, null));
    });
  });

  group('changing a plan', () {
    Plan build(TripRequest r) => TripPlannerEngine(listings: []).plan(r);
    final request = TripRequest(startDate: DateTime(2027, 3, 1), days: 4, arrival: JordanTown.amman, adults: 2, interests: const {Interest.history, Interest.food});

    test('reads the choices and the text, in both languages', () {
      expect(readPlanChange('something cheaper please').wishes, {PlanWish.cheaper});
      expect(readPlanChange('بدي طبيعة أكثر').wishes, {PlanWish.moreNature});
      expect(readPlanChange('add Ajloun').towns, {JordanTown.ajloun});
      expect(readPlanChange('ضيف عجلون').towns, {JordanTown.ajloun});
      expect(readPlanChange('without Petra').towns, isEmpty);
      final none = readPlanChange('blue car');
      expect(none.wishes.isEmpty && none.towns.isEmpty, isTrue);
    });

    test('nothing understood gives nothing, a town gives a different plan', () {
      final plan = build(request);
      expect(changePlan(request, plan, readPlanChange('blue car'), build), isNull);
      final next = changePlan(request, plan, readPlanChange('add Ajloun'), build);
      expect(next!.$2.days.map((d) => d.town), contains(JordanTown.ajloun));
    });

    test('removing a stop takes only that stop and its cost', () {
      final plan = build(request);
      final item = plan.days.first.items.firstWhere((i) => i.kind != ItemKind.leg);
      final next = withoutItem(plan, 0, item);
      expect(next.items.length, plan.items.length - 1);
      expect(next.knownCostMin, plan.knownCostMin - (item.cost.minJod ?? 0));
    });

    test('one free plan and one free change a day, only in the demo', () async {
      final a = PlanAllowance.instance;
      expect(a.planIsFree && a.changeIsFree, isTrue);
      await a.usePlan();
      expect((a.planIsFree, a.changeIsFree), (false, true));
      await a.useChange();
      a.clear();
      await a.load();
      expect((a.planIsFree, a.changeIsFree), (false, false));
      await DemoClock.jumpTo(DemoClock.now().add(const Duration(days: 1)));
      expect(a.planIsFree && a.changeIsFree, isTrue);
      DemoMode.end();
      await a.usePlan();
      expect(a.planIsFree, isTrue);
    });
  });

  group('screens', () {
    Future<void> pump(WidgetTester tester, Widget child, {bool ar = false, bool dark = false, double height = 3200, double scale = 1}) async {
      tester.view.physicalSize = Size(360, height);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        key: UniqueKey(),
        theme: dark ? AppTheme.dark : AppTheme.light,
        builder: (context, c) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: Directionality(textDirection: ar ? TextDirection.rtl : TextDirection.ltr, child: c!),
        ),
        home: child,
      ));
      await tester.pump(const Duration(milliseconds: 400));
    }

    // Names, addresses and notes a person typed keep their own spelling.
    bool known(String s) => RegExp(r'Uber|Careem|Petra Development|Lina H\.|Marc D\.|Hamza Al-Zawahra$|Sample Hotel|No nuts|Beidha|Little Petra').hasMatch(s);
    List<String> latin(WidgetTester tester) => [
          for (final t in tester.widgetList<Text>(find.byType(Text, skipOffstage: false)))
            if ((t.data ?? '').trim() case final s when RegExp(r'[A-Za-z]{2,}').hasMatch(s.replaceAll(RegExp('JordanSide|DEMO|English|CVC'), '')) && !known(s)) s,
        ];

    final trip = demoGroupTrips(DateTime.now()).first;
    final request = TripRequest(startDate: DateTime(2027, 3, 1), days: 3, arrival: JordanTown.amman);
    final screens = <String, Widget Function()>{
      'home': () => const HomeScreen(),
      'account': () => const ProfileScreen(),
      'locals': () => const LocalsScreen(),
      'cook': () => const CookScreen(cookId: 'umm-saeed'),
      'cook, trips only': () => const CookScreen(cookId: 'abu-laith'),
      'order food': () => const FoodOrderScreen(cookId: 'umm-saeed', counts: {'dawali': 2}),
      'food order': () => const FoodOrderStatusScreen(orderId: 'demo-food-5'),
      'payment': () => const TestPaymentScreen(title: '–', lines: [('–', Jod.dinars(5))]),
      'cook request': () => const CookOrderScreen(orderId: 'demo-food-4'),
      'add dish': () => const AddDishScreen(),
      'trip with food': () => GroupTripDetailScreen(trip: trip, store: BookingStore.instance),
      'book a trip': () => GroupBookingScreen(trip: trip, store: BookingStore.instance),
      'choose a cook': () => ChooseCookScreen(trip: trip, store: BookingStore.instance, guiding: const Jod.dinars(20)),
      'change plan': () => ChangePlanScreen(request: request, plan: TripPlannerEngine(listings: []).plan(request), build: TripPlannerEngine(listings: []).plan),
      'ride app': () => RouteStepsScreen(
            from: JordanTown.amman,
            to: JordanTown.wadiMusa,
            estimate: TransportEstimator.estimate(JordanTown.amman, JordanTown.wadiMusa).firstWhere((e) => e.mode == TransportMode.rideHailing),
          ),
    };
    for (final MapEntry(key: name, value: build) in screens.entries) {
      testWidgets('$name: no overflow, no English in Arabic, light and dark', (tester) async {
        await tester.runAsync(freshDemo);
        await pump(tester, build());
        expect(tester.takeException(), isNull, reason: 'English');
        await pump(tester, build(), ar: true, dark: true);
        expect(tester.takeException(), isNull, reason: 'Arabic, dark');
        expect(latin(tester), isEmpty);
        await pump(tester, build(), ar: true, height: 640, scale: 1.3);
        expect(tester.takeException(), isNull, reason: 'Arabic, short screen, larger text');
      });
    }

    testWidgets('a finished plan has no English in Arabic', (tester) async {
      await tester.runAsync(freshDemo);
      await pump(tester, const TripPlannerScreen(), ar: true, height: 9000);
      await tester.tap(find.text('التالي: تفاصيل اختيارية'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ابنِ خطتي'));
      await tester.pumpAndSettle();
      expect(find.textContaining('رسوم الدخول'), findsWidgets);
      expect(latin(tester).where((s) => !RegExp('OpenStreetMap|OpenFreeMap|OpenMapTiles|flutter_map|^غداء · ').hasMatch(s)), isEmpty);
    });

    testWidgets('all five cook tabs, both languages', (tester) async {
      await tester.runAsync(freshDemo);
      for (final ar in [false, true]) {
        await pump(tester, const CookWorkspaceScreen(), ar: ar);
        for (final icon in [Icons.inbox_outlined, Icons.restaurant_menu, Icons.calendar_month_outlined, Icons.account_balance_wallet_outlined]) {
          await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.byIcon(icon)));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          if (ar) expect(latin(tester), isEmpty);
        }
      }
    });

    testWidgets('order food: pay with the test card, then follow the order', (tester) async {
      await tester.runAsync(freshDemo);
      await pump(tester, const CookScreen(cookId: 'umm-saeed'), height: 2000);
      await tester.tap(find.byTooltip('More: Dawali'));
      await tester.pump();
      await tester.tap(find.text('Order for delivery'));
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(find.byType(FilledButton).last).onPressed, isNull, reason: 'no address yet');
      await tester.enterText(find.byKey(const ValueKey('food-place')), 'My hotel');
      await tester.pump();
      await tester.tap(find.textContaining('Continue ·'));
      await tester.pumpAndSettle();
      expect(find.text('Test mode, no real money'), findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('card-number')), '5555 5555 5555 4444');
      await tester.tap(find.textContaining('Pay '));
      await tester.pump();
      expect(find.text('Use a test card. Real cards are not accepted.'), findsOneWidget);
      await tester.tap(find.text('Fill in the test card'));
      await tester.pump();
      await tester.tap(find.textContaining('Pay '));
      await tester.pumpAndSettle();
      expect(find.byType(FoodOrderStatusScreen), findsOneWidget);
      expect(cooks.visitorOrders.single.card, '4242');
      expect(tester.takeException(), isNull);
    });

    testWidgets('a declined card books nothing', (tester) async {
      await tester.runAsync(freshDemo);
      await pump(tester, GroupBookingScreen(trip: trip, store: bookings), height: 2000);
      final before = bookings.demoBookings.length;
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pump();
      await tester.tap(find.textContaining('Continue to payment'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fill in the test card'));
      await tester.enterText(find.byKey(const ValueKey('card-number')), TestCards.declined);
      await tester.tap(find.textContaining('Pay '));
      await tester.pumpAndSettle();
      expect(find.text('The card was declined'), findsOneWidget);
      await tester.tap(find.text('Go back'));
      await tester.pumpAndSettle();
      expect(find.byType(GroupBookingScreen), findsOneWidget);
      expect(bookings.demoBookings.length, before);
    });

    testWidgets('an accepted private request shows the payment button', (tester) async {
      await tester.runAsync(freshDemo);
      late Booking b;
      await tester.runAsync(() async {
        b = await bookings.requestPrivateGuide(
          guideKey: 'Hamza', guideName: 'Hamza Al-Zawahra', destinationEn: 'Petra', destinationAr: 'البترا', start: inDays(6), participants: 2, services: const [],
          quote: PriceQuote.privateGuide(guideFee: const Jod.dinars(20), participants: 2, selected: const [], config: bookings.config),
        );
        await bookings.demoRespond(b.id, accept: true);
      });
      await pump(tester, BookingDetailScreen(bookingId: b.id, store: bookings));
      expect(find.text('Accepted, pay to confirm'), findsWidgets);
      expect(find.textContaining(RegExp(r'^Pay .*20')), findsOneWidget);
      await pump(tester, BookingDetailScreen(bookingId: b.id, store: bookings), ar: true, height: 640, scale: 1.3);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a guide makes a trip with Umm Saeed, she accepts, it opens', (tester) async {
      await tester.runAsync(freshDemo);
      await pump(tester, CreateGroupTripScreen(store: bookings), height: 1500);
      Future<void> next([String button = 'Continue']) async {
        await tester.tap(find.text(button));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      await tester.enterText(find.widgetWithText(TextField, 'Trip title'), 'Hike to Beidha');
      await tester.enterText(find.widgetWithText(TextField, 'Destination'), 'Petra');
      await tester.pump();
      await next();
      await tester.tap(find.text('Choose a date'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Meeting point'), 'Visitor centre');
      await tester.pump();
      await next();
      await next();
      await next();
      await tester.tap(find.text('Umm Saeed'));
      await tester.pumpAndSettle();
      expect(find.text('Food for 25'), findsOneWidget);
      expect(tester.widget<FilledButton>(find.byType(FilledButton).last).onPressed, isNull, reason: 'where the trip eats is missing');
      await tester.enterText(find.byKey(const ValueKey('eating-place')), 'Little Petra');
      await tester.pump();
      await next();
      expect(find.text('Dawali by Umm Saeed'), findsOneWidget);
      await next('Publish trip');
      final o = cooks.mineOrders.singleWhere((o) => o.byVisitor);
      expect((o.total, o.place), (const Jod.dinars(125), 'Little Petra'));
      await tester.runAsync(() async {
        expect(await visible(o.tripId!), isFalse);
        expect(await cooks.accept(o.id), isTrue);
        expect(await visible(o.tripId!), isTrue);
      });
      expect(bookings.demoGuideTrip(o.tripId!)!.pricePerSeat, const Jod.dinars(25));
    });

    testWidgets('the guide sees what to do when the cook cannot make it', (tester) async {
      await tester.runAsync(freshDemo);
      late GroupTrip t;
      await tester.runAsync(() async {
        t = await guideTrip();
        await cooks.decline(cooks.orderOfTrip(t.id)!.id, reason: 'x');
      });
      await pump(tester, ManageTripScreen(trip: t, store: bookings));
      expect(find.text('Umm Saeed can’t make it'), findsOneWidget);
      await tester.tap(find.textContaining('Run the trip without food'));
      await tester.pumpAndSettle();
      expect(bookings.demoGuideTrip(t.id)!.published, isTrue);
      expect(find.text('Umm Saeed can’t make it'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a change nobody understands is not counted; a real one is', (tester) async {
      await tester.runAsync(freshDemo);
      await pump(tester, const TripPlannerScreen(), height: 1600);
      await tester.tap(find.text('Next: optional details'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Build my plan'));
      await tester.pumpAndSettle();
      expect(PlanAllowance.instance.planIsFree, isFalse);
      Future<void> ask(String text) async {
        await tester.scrollUntilVisible(find.text('Change something'), 400, scrollable: find.byType(Scrollable).first);
        await tester.tap(find.text('Change something'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const ValueKey('plan-change')), text);
        await tester.pump();
        await tester.tap(find.widgetWithText(FilledButton, 'Change my plan'));
        await tester.pumpAndSettle();
      }

      await ask('blue car');
      expect(find.text('We could not make this change'), findsOneWidget);
      expect(PlanAllowance.instance.changeIsFree, isTrue);
      await tester.tap(find.text('Edit by hand'));
      await tester.pumpAndSettle();
      await ask('add Ajloun');
      expect(find.byType(ChangePlanScreen), findsNothing);
      expect(PlanAllowance.instance.changeIsFree, isFalse);
      expect(tester.takeException(), isNull);
    });
  });
}
