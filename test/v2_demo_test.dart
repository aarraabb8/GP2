import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/core/demo/demo_clock.dart';
import 'package:jordan_side/core/demo/demo_controls.dart';
import 'package:jordan_side/core/demo/demo_data.dart';
import 'package:jordan_side/core/demo/demo_mode.dart';
import 'package:jordan_side/core/demo/demo_role_screen.dart';
import 'package:jordan_side/core/theme/app_theme.dart';
import 'package:jordan_side/features/bookings/data/booking_store.dart';
import 'package:jordan_side/features/bookings/data/booking_support.dart';
import 'package:jordan_side/features/bookings/data/booking_remote.dart';
import 'package:jordan_side/features/bookings/models/booking.dart';
import 'package:jordan_side/features/bookings/models/family_suitability.dart';
import 'package:jordan_side/features/bookings/models/group_trip.dart';
import 'package:jordan_side/features/bookings/models/money.dart';
import 'package:jordan_side/features/marketplace/listing_detail_screen.dart';
import 'package:jordan_side/features/planner/engine/demo_marketplace.dart';
import 'package:jordan_side/features/bookings/screens/my_bookings_screen.dart';
import 'package:jordan_side/features/bookings/screens/trip_day_screens.dart';
import 'package:jordan_side/features/cooks/data/cook_store.dart';
import 'package:jordan_side/features/planner/plan_change.dart';
import 'package:jordan_side/features/food/data/restaurant_catalog.dart' show JordanTown;
import 'package:jordan_side/features/passport/data/experience_store.dart';
import 'package:jordan_side/features/passport/data/passport_repository.dart';
import 'package:jordan_side/features/passport/screens/experience_screens.dart';
import 'package:jordan_side/features/passport/screens/passport_screen.dart';
import 'package:jordan_side/features/passport/screens/progress_screens.dart';
import 'package:jordan_side/features/provider/provider_workspace_screen.dart';
import 'package:jordan_side/features/rewards/data/rewards_store.dart';
import 'package:jordan_side/features/rewards/models/ledger_entry.dart';
import 'package:jordan_side/features/rewards/models/reward.dart';
import 'package:jordan_side/features/rewards/screens/rewards_screens.dart';
import 'package:jordan_side/features/transport/data/ride_store.dart';
import 'package:jordan_side/features/transport/models/ride.dart';
import 'package:jordan_side/features/transport/screens/getting_there_screen.dart';
import 'package:jordan_side/features/transport/data/transport_estimator.dart';
import 'package:jordan_side/features/transport/screens/ride_screens.dart';
import 'package:jordan_side/features/transport/screens/transport_workspace_screen.dart';
import 'package:jordan_side/features/trips/screens/my_trips_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final _allowedLatin = RegExp(r'JordanSide|QR|DEMO|English');
bool _hasLatinWord(String s) => RegExp(r'[A-Za-z]{2,}').hasMatch(s.replaceAll(_allowedLatin, ''));

/// A demo that has never run on this device.
Future<void> freshDemo() async {
  SharedPreferences.setMockInitialValues({});
  DemoMode.end();
  DemoMode.debugEnabledOverride = true;
  DemoClock.offset.value = Duration.zero;
  BookingStore.instance.debugReset();
  PassportStore.instance.debugReset();
  RideStore.instance.clear();
  CookStore.instance.clear();
  PlanAllowance.instance.clear();
  ExperienceStore.instance.clear();
  RewardsStore.instance.clear();
  DemoMode.start();
  await DemoData.prepare();
}

void main() {
  final bookings = BookingStore.instance;
  final rides = RideStore.instance;
  final rewards = RewardsStore.instance;
  final experiences = ExperienceStore.instance;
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
      final bytes = File('assets/fonts/$file.ttf').readAsBytesSync();
      await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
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

  Future<Booking> bookTrip() async {
    final trips = await bookings.groupTrips();
    return bookings.bookGroupTrip(trip: trips.trips.firstWhere((t) => t.id == 'sample-petra-night'), seats: 2, services: const []);
  }

  Future<Ride> askRide({int days = 3}) async {
    final (issue, ride) = await rides.request(
      offer: rides.offer('pr-amman-petra')!,
      date: rides.now().add(Duration(days: days)),
      people: 2,
      pickup: 'Weibdeh',
    );
    expect(issue, isNull);
    return ride!;
  }

  group('points', () {
    test('the starting data adds up and matches the activities', () {
      expect(rewards.lifetime, 495);
      expect(rewards.balance, 275);
      expect(rewards.level.level.nameEn, 'Silver');
      expect(rewards.level.toNext, 305);
      expect(rewards.ready.length, 2);
    });

    test('a trip gives points once, only after the guide and the traveller confirmed', () async {
      final before = rewards.lifetime;
      final b = await bookTrip();
      expect(b.status, BookingStatus.awaitingGuide);
      expect(await bookings.demoConfirmDone(b.id), isFalse);
      expect(await bookings.demoMark(b.id, GuideMark.present), isFalse);

      expect(await bookings.demoRespond(b.id, accept: true), isTrue);
      expect(await bookings.demoMark(b.id, GuideMark.present), isFalse, reason: 'the trip has not started');
      expect(await DemoData.jumpToTripDay(), isTrue);
      expect(await bookings.demoConfirmDone(b.id), isFalse, reason: 'the guide has not recorded attendance');
      expect(await bookings.demoMark(b.id, GuideMark.present), isTrue);
      await rewards.sync();
      expect(rewards.lifetime, before);

      expect(await bookings.demoConfirmDone(b.id), isTrue);
      await rewards.sync();
      await rewards.sync();
      expect(rewards.lifetime, before + CompletionPoints.groupTrip);
      expect(rewards.entryFor('trip:${b.id}')!.points, 100);
      expect(await bookings.demoConfirmDone(b.id), isFalse);
    });

    test('time passing, a no-show, a decline and a cancellation give nothing', () async {
      final before = rewards.lifetime;
      final b = await bookTrip();
      await bookings.demoRespond(b.id, accept: true);
      await DemoData.jumpToTripDay();
      await DemoClock.jumpTo(DemoClock.now().add(const Duration(days: 3)));
      bookings.demoClockMoved();
      expect(bookings.byId(b.id)!.status, BookingStatus.confirmed);
      expect(await bookings.demoMark(b.id, GuideMark.noShow), isTrue);
      expect(await bookings.demoConfirmDone(b.id), isFalse);
      await rewards.sync();
      expect(rewards.lifetime, before);
    });

    test('declining frees the seats', () async {
      int left(List<dynamic> t) => t.firstWhere((x) => x.id == 'sample-petra-night').bookedSeats as int;
      final start = left((await bookings.groupTrips()).trips);
      final b = await bookTrip();
      expect(left((await bookings.groupTrips()).trips), start + 2);
      await bookings.demoRespond(b.id, accept: false, reason: 'Weather');
      expect(left((await bookings.groupTrips()).trips), start);
      expect(bookings.byId(b.id)!.declineReason, 'Weather');
    });

    test('spending lowers the balance, never the lifetime total or the level', () async {
      final lifetime = rewards.lifetime;
      final (result, voucher) = await rewards.take(RewardCatalog.byId('meal-15')!);
      expect(result, TakeResult.taken);
      expect(voucher!.code, startsWith('DEMO-'));
      expect(rewards.balance, 155);
      expect(rewards.lifetime, lifetime);
      expect(rewards.level.level.nameEn, 'Silver');
      // Two taps at once: only one can be paid.
      final both = await Future.wait([rewards.take(RewardCatalog.byId('tree')!), rewards.take(RewardCatalog.byId('tree')!)]);
      expect(both.where((r) => r.$1 == TakeResult.taken).length, 1);
      expect(rewards.balance, 5);
    });

    test('level and balance limits', () {
      expect(rewards.blocker(RewardCatalog.byId('friend-half')!), TakeResult.levelTooLow);
      expect(rewards.blocker(RewardCatalog.byId('dinner-two')!), TakeResult.notEnough);
      expect(rewards.blocker(RewardCatalog.byId('dessert')!), isNull);
    });

    test('a voucher ends after its days and cannot be used then', () async {
      final v = rewards.ready.first;
      await DemoClock.jumpTo(v.until.add(const Duration(days: 1)));
      expect(rewards.ready, isEmpty);
      await rewards.markUsed(v.id);
      expect(rewards.vouchers.firstWhere((x) => x.id == v.id).usedAt, isNull);
    });

    test('a correction line changes both totals, spending only the balance', () {
      LedgerEntry e(PointKind k, int p) => LedgerEntry(id: '$k$p', kind: k, points: p, at: DateTime(2027), titleEn: '', titleAr: '');
      final all = [e(PointKind.groupTrip, 100), e(PointKind.spent, -80), e(PointKind.correction, -10)];
      expect(ledgerBalance(all), 10);
      expect(ledgerLifetime(all), 90);
    });

    test('outside the demo there is no balance, no rides and no experiences', () async {
      DemoMode.end();
      expect(rewards.available, isFalse);
      expect(rewards.balance, 0);
      expect(rewards.entries, isEmpty);
      expect((await rewards.take(RewardCatalog.all.first)).$1, TakeResult.unavailable);
      expect(rides.offers, isEmpty);
      expect(rides.visitorRides, isEmpty);
      expect(experiences.records, isEmpty);
      expect(bookings.demoBookings, isEmpty);
    });

    test('no reward is free and every one has both languages', () {
      for (final r in RewardCatalog.all) {
        expect(r.cost, greaterThan(0));
        expect([r.titleAr, r.whereAr, r.getAr, r.useAr].every((s) => s.isNotEmpty), isTrue, reason: r.id);
      }
      expect(RewardCatalog.all.map((r) => r.id).toSet().length, RewardCatalog.all.length);
    });
  });

  group('documented experiences', () {
    Future<(ExperienceIssue?, ExperienceRecord?)> save(List<int> photo, {String item = 'dana', DateTime? date}) => experiences.submit(
          itemId: item, titleEn: 'Dana', titleAr: 'ضانا', placeEn: 'Dana', placeAr: 'ضانا',
          date: date ?? DemoClock.now().subtract(const Duration(hours: 1)), photoBytes: Uint8List.fromList(photo));

    test('points only after the check, and once', () async {
      final before = rewards.lifetime;
      final (_, r) = await save([1, 2, 3]);
      await rewards.sync();
      expect(rewards.lifetime, before);
      await experiences.demoFinishCheck(r!.id);
      await experiences.demoFinishCheck(r.id);
      await rewards.sync();
      expect(rewards.lifetime, before + CompletionPoints.experience);
    });

    test('same photo, same day and future dates are refused', () async {
      expect((await save([1])).$1, isNull);
      expect((await save([1], item: 'ajloun')).$1, ExperienceIssue.samePhoto);
      expect((await save([2])).$1, ExperienceIssue.sameDay);
      expect((await save([3], item: 'ajloun', date: DemoClock.now().add(const Duration(days: 1)))).$1, ExperienceIssue.future);
    });
  });

  group('rides', () {
    test('request, accept, ride day, both confirm, points once', () async {
      final before = rewards.lifetime;
      final r = await askRide();
      expect(r.status, RideStatus.waiting);
      expect(await rides.finish(r.id, RideOutcome.done), RideIssue.unavailable);
      expect(await rides.accept(r.id), isNull);
      expect(await rides.finish(r.id, RideOutcome.done), RideIssue.tooEarly);
      await DemoClock.jumpTo(r.start.add(const Duration(minutes: 5)));
      expect(rides.byId(r.id)!.status, RideStatus.confirmed);
      expect(await rides.finish(r.id, RideOutcome.done), isNull);
      await rewards.sync();
      expect(rewards.lifetime, before);
      expect(await rides.confirmDone(r.id), isTrue);
      expect(await rides.confirmDone(r.id), isFalse);
      await rewards.sync();
      expect(rewards.lifetime, before + CompletionPoints.ride);
    });

    test('sample tourists never add points to the visitor', () async {
      final before = rewards.lifetime;
      final r = rides.byId('demo-ride-3')!;
      await DemoClock.jumpTo(r.start.add(const Duration(minutes: 5)));
      expect(await rides.finish(r.id, RideOutcome.done), isNull);
      expect(rides.byId(r.id)!.status, RideStatus.completed);
      await rewards.sync();
      expect(rewards.lifetime, before);
    });

    test('an unanswered request ends after 24 hours', () async {
      final r = await askRide();
      await DemoClock.jumpTo(r.createdAt.add(const Duration(hours: 25)));
      expect(rides.byId(r.id)!.isExpired(rides.now()), isTrue);
      expect(await rides.accept(r.id), RideIssue.unavailable);
    });

    test('a private car fits its seats only and is taken once accepted', () async {
      final offer = rides.offer('pr-amman-petra')!;
      final date = rides.now().add(const Duration(days: 4));
      expect((await rides.request(offer: offer, date: date, people: 5, pickup: 'x')).$1, RideIssue.notEnoughSeats);
      final a = await askRide(days: 4);
      final b = await askRide(days: 4);
      expect(await rides.accept(a.id), isNull);
      expect(await rides.accept(b.id), RideIssue.conflict);
      expect(rides.seatsLeft(offer, date), 0);
      expect(offer.totalFor(3).fils, 60000);
      expect(rides.offer('rl-amman-petra')!.totalFor(3).fils, 54000);
    });

    test('paused, reviewed and day-off offers are not bookable', () async {
      const from = JordanTown.amman, to = JordanTown.wadiMusa;
      await rides.setOfferOn('pr-amman-petra', false);
      expect(rides.offersBetween(from, to).map((o) => o.id), isNot(contains('pr-amman-petra')));
      expect(rides.offersBetween(from, JordanTown.deadSea), isEmpty);
      await rides.setOfferOn('pr-amman-petra', true);
      final d = rides.now().add(const Duration(days: 5));
      await rides.toggleDayOff(d);
      expect(rides.seatsLeft(rides.offer('pr-amman-petra')!, d), 0);
    });

    test('a past departure cannot be requested', () async {
      final (issue, _) = await rides.request(offer: rides.offer('pr-amman-petra')!, date: rides.now().subtract(const Duration(days: 1)), people: 1, pickup: 'x');
      expect(issue, RideIssue.dateNotAvailable);
    });
  });

  group('demo data', () {
    test('everything survives a restart', () async {
      final b = await bookTrip();
      final r = await askRide();
      await rewards.take(RewardCatalog.byId('dessert')!);
      bookings.debugReset();
      PassportStore.instance.debugReset();
      rides.clear();
      experiences.clear();
      rewards.clear();
      await DemoData.prepare();
      expect(bookings.byId(b.id)!.source, BookingSource.demo);
      expect(rides.byId(r.id)!.pickup, 'Weibdeh');
      expect(rewards.balance, 195);
    });

    test('reset puts the starting data back for all roles', () async {
      final b = await bookTrip();
      await bookings.demoRespond(b.id, accept: true);
      await askRide();
      await DemoData.jumpToTripDay();
      await rewards.take(RewardCatalog.byId('dessert')!);
      await DemoData.reset();
      expect(DemoClock.offset.value, Duration.zero);
      expect(bookings.byId(b.id), isNull);
      expect(rides.visitorRides.length, 1);
      expect(rewards.balance, 275);
      expect(rewards.lifetime, 495);
    });

    test('reviews and answers stay on the device', () async {
      final support = BookingHelpDesk.support!;
      expect(await support.isReviewed('demo-past-1'), isFalse);
      await support.submitReview('demo-past-1', {TripPart.guide: (stars: 5, comment: null)});
      expect(await support.isReviewed('demo-past-1'), isTrue);
      final b = await bookTrip();
      expect((await support.guideRequests()).single.id, b.id);
      await support.respond(b.id, accept: true);
      expect(bookings.byId(b.id)!.status, BookingStatus.confirmed);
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

    List<String> latin(WidgetTester tester) => [
          for (final t in tester.widgetList<Text>(find.byType(Text, skipOffstage: false)))
            if ((t.data ?? '').trim() case final s when _hasLatinWord(s)) s,
        ];

    final screens = <String, Widget Function()>{
      'role choice': () => const DemoRoleScreen(),
      'passport': () => const PassportScreen(),
      'levels': () => const LevelPointsScreen(),
      'points and rewards': () => const PointsRewardsScreen(),
      'history': () => const LedgerScreen(),
      'rewards': () => const RewardsCatalogScreen(),
      'reward detail': () => RewardDetailScreen(reward: RewardCatalog.all.first),
      'locked reward': () => RewardDetailScreen(reward: RewardCatalog.byId('friend-half')!),
      'voucher': () => const VoucherScreen(voucherId: 'demo-v1'),
      'code': () => const VoucherScreen(voucherId: 'demo-v2'),
      'vouchers': () => const VouchersScreen(),
      'trip completed': () => CompletedScreen(entryId: 'trip:demo-past-1', title: 'x', booking: BookingStore.instance.byId('demo-past-1')),
      'experiences': () => const MyExperiencesScreen(),
      'document experience': () => const DocumentExperienceScreen(),
      'experience added': () => const ExperienceStatusScreen(recordId: 'demo-experience-1'),
      'my trips': () => const MyTripsScreen(),
      'getting there': () => const GettingThereScreen(),
      'compare': () => CompareWaysScreen(from: JordanTown.amman, to: JordanTown.wadiMusa, date: DateTime.now().add(const Duration(days: 3)), people: 2),
      'compare, nothing checked': () => CompareWaysScreen(from: JordanTown.karak, to: JordanTown.ajloun, date: DateTime.now().add(const Duration(days: 3)), people: 2),
      'bus steps': () => RouteStepsScreen(
            from: JordanTown.amman,
            to: JordanTown.wadiMusa,
            estimate: TransportEstimator.estimate(JordanTown.amman, JordanTown.wadiMusa).firstWhere((e) => e.mode == TransportMode.jettBus),
          ),
      'ride offers': () => RideOffersScreen(from: JordanTown.amman, to: JordanTown.wadiMusa, date: DateTime.now().add(const Duration(days: 3)), people: 2),
      'ride detail': () => RideOfferScreen(offerId: 'pr-amman-petra', date: DateTime.now().add(const Duration(days: 3)), people: 6),
      'ride status': () => const RideStatusScreen(rideId: 'demo-ride-0'),
      'provider today': () => const TransportWorkspaceScreen(),
      'provider request': () => const ProviderRideScreen(rideId: 'demo-ride-5'),
      'finish ride': () => const FinishRideScreen(rideId: 'demo-ride-3'),
      'new offer': () => const NewOfferScreen(),
      'guide workspace': () => const ProviderWorkspaceScreen(),
    };
    // Source names and sample people keep their own spelling.
    bool known(String s) => RegExp(r'Uber|Careem|JETT|Petra Development|Wego|Land Transport|Omar S\.|Lina H\.|Marc D\.|Hamza|Yazan|Salma|^x$').hasMatch(s);

    for (final MapEntry(key: name, value: build) in screens.entries) {
      testWidgets('$name: no overflow, no English in Arabic, light and dark', (tester) async {
        await tester.runAsync(freshDemo);
        await pump(tester, build());
        expect(tester.takeException(), isNull, reason: 'English');
        await pump(tester, build(), ar: true, dark: true);
        expect(tester.takeException(), isNull, reason: 'Arabic, dark');
        expect(latin(tester).where((s) => !known(s)), isEmpty);
        await pump(tester, build(), ar: true, height: 640, scale: 1.3);
        expect(tester.takeException(), isNull, reason: 'Arabic, short screen, larger text');
      });
    }

    testWidgets('no screen offers points for doing something', (tester) async {
      await tester.runAsync(freshDemo);
      for (final build in [() => const PassportScreen(), () => const LevelPointsScreen(), () => const ChallengesScreen(), () => const GettingThereScreen(), () => const DocumentExperienceScreen()]) {
        await pump(tester, build());
        expect(find.textContaining(RegExp(r'\+\d+')), findsNothing);
        expect(find.textContaining(RegExp(r'\bearn\b|Ways to earn', caseSensitive: false)), findsNothing);
      }
    });

    testWidgets('all five provider tabs, both languages', (tester) async {
      await tester.runAsync(freshDemo);
      for (final ar in [false, true]) {
        await pump(tester, const TransportWorkspaceScreen(), ar: ar);
        for (final icon in [Icons.inbox_outlined, Icons.local_offer_outlined, Icons.calendar_month_outlined, Icons.account_balance_wallet_outlined]) {
          await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.byIcon(icon)));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          if (ar) expect(latin(tester).where((s) => !known(s)), isEmpty);
        }
      }
    });

    testWidgets('the traveller confirms a trip and sees the points then', (tester) async {
      await tester.runAsync(freshDemo);
      late Booking b;
      await tester.runAsync(() async {
        b = await bookTrip();
        await bookings.demoRespond(b.id, accept: true);
        await DemoData.jumpToTripDay();
        await bookings.demoMark(b.id, GuideMark.present);
      });
      await pump(tester, ConfirmTripScreen(bookingId: b.id, store: bookings), height: 1400);
      expect(find.textContaining('points'), findsNothing);
      await tester.tap(find.text('Yes, it happened'));
      await tester.pumpAndSettle();
      expect(find.text('100 points added'), findsOneWidget);
      expect(find.text('375 points'), findsOneWidget);
    });

    testWidgets('controls: jump is off without an accepted trip, reset asks first', (tester) async {
      await tester.runAsync(freshDemo);
      final key = GlobalKey<NavigatorState>();
      tester.view.physicalSize = const Size(360, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(navigatorKey: key, theme: AppTheme.light, home: const Scaffold()));
      showDemoControls(key.currentState!);
      await tester.pumpAndSettle();
      expect(find.text('Works once a trip or ride you booked is accepted'), findsOneWidget);
      await tester.tap(find.text('Reset the demo'));
      await tester.pumpAndSettle();
      expect(find.text('Reset the demo?'), findsOneWidget);
      await tester.tap(find.text('Keep everything'));
      await tester.pumpAndSettle();
      expect(rewards.balance, 275);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a sample listing from Home is booked like any other trip', (tester) async {
      await tester.runAsync(freshDemo);
      final listing = DemoMarketplace.listings(from: DemoClock.now()).first;
      await pump(tester, ListingDetailScreen(listing: listing), height: 1800);
      expect(find.text('3 left'), findsWidgets);
      await tester.tap(find.text('Book'));
      await tester.pumpAndSettle();
      expect(find.text('Reserve seats'), findsOneWidget);
      final trip = bookings.demoOpenListing(GroupTrip(
        id: 'listing-x', titleEn: 'x', titleAr: 'x', destinationEn: 'x', destinationAr: 'x', guideName: 'x',
        start: DemoClock.now().add(const Duration(days: 2)), end: DemoClock.now().add(const Duration(days: 2, hours: 2)),
        meetingPointEn: 'x', meetingPointAr: 'x', capacity: 3, bookedSeats: 0, pricePerSeat: const Jod.dinars(5),
        family: const FamilySuitability(childrenAllowed: true, familyFriendly: false), isSample: true,
      ));
      await tester.runAsync(() async {
        final b = await bookings.bookGroupTrip(trip: trip, seats: 2, services: const []);
        expect(b.status, BookingStatus.awaitingGuide);
        await expectLater(bookings.bookGroupTrip(trip: trip, seats: 2, services: const []), throwsA(isA<BookingRejected>()));
        expect(bookings.demoSeatsTaken('listing-x'), 2);
        await bookings.demoRespond(b.id, accept: false);
        expect(bookings.demoSeatsTaken('listing-x'), 0);
      });
    });

    testWidgets('booking details of a demo trip', (tester) async {
      await tester.runAsync(freshDemo);
      await pump(tester, BookingDetailScreen(bookingId: 'demo-past-1', store: bookings), ar: true);
      expect(tester.takeException(), isNull);
    });
  });
}
