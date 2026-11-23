import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/core/demo/demo_mode.dart';
import 'package:jordan_side/core/theme/app_theme.dart';
import 'package:jordan_side/features/bookings/booking_config.dart';
import 'package:jordan_side/features/bookings/data/booking_remote.dart';
import 'package:jordan_side/features/bookings/data/booking_store.dart';
import 'package:jordan_side/features/bookings/data/sample_trips.dart';
import 'package:jordan_side/features/bookings/models/booking.dart';
import 'package:jordan_side/features/bookings/models/cancellation_policy.dart';
import 'package:jordan_side/features/bookings/models/family_suitability.dart';
import 'package:jordan_side/features/bookings/models/group_trip.dart';
import 'package:jordan_side/features/bookings/models/money.dart';
import 'package:jordan_side/features/bookings/models/price_quote.dart';
import 'package:jordan_side/features/bookings/screens/group_trips_screen.dart';
import 'package:jordan_side/features/emergency/emergency_screen.dart';
import 'package:jordan_side/features/hidden_gems/audio/story_player.dart';
import 'package:jordan_side/features/missions/services/geo.dart';
import 'package:jordan_side/features/profile/screens/profile_settings_screens.dart';
import 'package:jordan_side/features/suggest_place/place_suggestion.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Backend that is "not deployed": every call says so.
class _NoBackend implements BookingRemote {
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<Never>.error(const BookingBackendUnavailable('not_deployed'));
}

class _FakeVoice implements StoryVoice {
  final spoken = <String>[];
  @override
  Future<void> speak(String text, {required String languageCode, required double rate}) async => spoken.add(text);
  @override
  Future<void> stop() async {}
  @override
  Future<bool?> hasLanguage(String languageCode) async => true;
}

void main() {
  final now = DateTime(2026, 12, 1, 10);
  // No Supabase in tests: nobody is signed in.
  setUpAll(() => DemoMode.realUserId = () => null);

  group('Jod', () {
    test('formats without float errors', () {
      expect(const Jod.dinars(20).label(), 'JOD 20');
      expect(const Jod.fils(20500).label(), 'JOD 20.50');
      expect(const Jod.fils(20125).label(), 'JOD 20.125');
      expect(const Jod.dinars(20).label(arabic: true), '20 د.أ');
      expect(const Jod.fils(10000).percent(25), const Jod.fils(2500));
      expect(const Jod.fils(333).percent(50), const Jod.fils(167)); // half-up
    });
  });

  group('CancellationPolicy', () {
    const policy = CancellationPolicy([
      CancellationTier(minHoursBefore: 72, feePercent: 0),
      CancellationTier(minHoursBefore: 24, feePercent: 50),
    ]);

    test('not configured → to be confirmed, never invented', () {
      final e = CancellationPolicy.notConfigured
          .estimate(bookingAmount: const Jod.dinars(40), tripStart: now.add(const Duration(days: 5)), now: now);
      expect(e.isKnown, isFalse);
      expect(e.reason, RefundReason.policyNotConfigured);
    });

    test('picks the earliest tier that is still met', () {
      final early = policy.estimate(bookingAmount: const Jod.dinars(40), tripStart: now.add(const Duration(days: 4)), now: now);
      expect(early.fee, Jod.zero);
      expect(early.refund, const Jod.dinars(40));
      final mid = policy.estimate(bookingAmount: const Jod.dinars(40), tripStart: now.add(const Duration(hours: 30)), now: now);
      expect(mid.fee, const Jod.dinars(20));
      expect(mid.refund, const Jod.dinars(20));
    });

    test('later than every tier → whole amount is the fee; refund never negative', () {
      final late = policy.estimate(bookingAmount: const Jod.dinars(40), tripStart: now.add(const Duration(hours: 3)), now: now);
      expect(late.fee, const Jod.dinars(40));
      expect(late.refund, Jod.zero);
      const fixed = CancellationPolicy([CancellationTier(minHoursBefore: 0, feePercent: 90, fixedFee: Jod.dinars(10))]);
      final capped = fixed.estimate(bookingAmount: const Jod.dinars(20), tripStart: now.add(const Duration(hours: 5)), now: now);
      expect(capped.fee, const Jod.dinars(20));
      expect(capped.refund, Jod.zero);
    });

    test('round-trips JSON', () {
      expect(CancellationPolicy.fromJson(policy.toJson()).tiers.length, 2);
      expect(CancellationPolicy.fromJson(null).isConfigured, isFalse);
    });
  });

  group('PriceQuote', () {
    const transport = OptionalService(id: 't', kind: ServiceKind.transport, titleEn: 'Transport', titleAr: 'مواصلات');
    const food = OptionalService(id: 'f', kind: ServiceKind.food, titleEn: 'Food', titleAr: 'طعام', price: Jod.dinars(5), perPerson: true);

    test('group trip: seats × price; optional services only when selected', () {
      final none = PriceQuote.groupTrip(pricePerSeat: const Jod.dinars(20), seats: 3, selected: const []);
      expect(none.total, const Jod.dinars(60));
      expect(none.isComplete, isTrue);
      final withFood = PriceQuote.groupTrip(pricePerSeat: const Jod.dinars(20), seats: 3, selected: const [food]);
      expect(withFood.total, const Jod.dinars(75));
    });

    test('unpriced provider service → incomplete, not guessed', () {
      final q = PriceQuote.groupTrip(pricePerSeat: const Jod.dinars(20), seats: 1, selected: const [transport]);
      expect(q.total, const Jod.dinars(20));
      expect(q.isComplete, isFalse);
      expect(q.lines.last.amount, isNull);
    });

    test('private guide fee never below JOD 20; unit undecided → incomplete', () {
      const cfg = BookingConfig();
      final q = PriceQuote.privateGuide(guideFee: const Jod.dinars(10), participants: 4, selected: const [], config: cfg);
      expect(q.total, const Jod.dinars(20));
      expect(q.isComplete, isFalse);
      final perPerson = PriceQuote.privateGuide(
          guideFee: const Jod.dinars(20), participants: 4, selected: const [], config: const BookingConfig(guideFeeUnit: GuideFeeUnit.perPerson));
      expect(perPerson.total, const Jod.dinars(80));
      expect(perPerson.isComplete, isTrue);
      final perGroup = PriceQuote.privateGuide(
          guideFee: const Jod.dinars(20), participants: 4, selected: const [food], config: const BookingConfig(guideFeeUnit: GuideFeeUnit.perGroup));
      expect(perGroup.total, const Jod.dinars(40));
    });
  });

  group('Family suitability & seats', () {
    final trips = sampleGroupTrips(now);

    test('filters by family, children and age', () {
      expect(trips.where((t) => const FamilyFilter(familyFriendlyOnly: true).matches(t.family)).length, 2);
      expect(trips.where((t) => const FamilyFilter(childAge: 7).matches(t.family)).map((t) => t.id), ['sample-rum-camp']);
      expect(FamilyFilter.none.matches(trips.last.family), isTrue);
    });

    test('capacity states', () {
      expect(trips[0].availability, SeatAvailability.available);
      expect(trips[1].availability, SeatAvailability.fewLeft);
      expect(trips[2].availability, SeatAvailability.full);
      expect(trips[2].canBook(1), isFalse);
      expect(trips[1].canBook(3), isFalse);
      expect(trips[1].canBook(2), isTrue);
    });

    test('trip JSON round-trip', () {
      final t = GroupTrip.fromJson(trips[0].toJson());
      expect(t.capacity, 25);
      expect(t.family.minimumAge, 8);
      expect(t.itinerary.length, 6);
      expect(t.services.first.price, isNull);
    });
  });

  group('BookingStore without a deployed backend', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('uses labelled sample trips and saves bookings on the device only', () async {
      final store = BookingStore(remote: _NoBackend(), clock: () => now);
      final list = await store.groupTrips();
      expect(list.fromServer, isFalse);
      expect(list.trips.every((t) => t.isSample), isTrue);
      final trip = list.trips.firstWhere((t) => t.id == 'sample-petra-night');

      final b = await store.bookGroupTrip(trip: trip, seats: 2, services: const []);
      expect(b.source, BookingSource.device);
      expect(b.status, BookingStatus.pending); // never "confirmed" locally
      expect(b.amount, const Jod.dinars(40));
      expect(b.payment, PaymentStatus.notCollected);

      final again = await store.groupTrips();
      expect(again.trips.firstWhere((t) => t.id == trip.id).bookedSeats, trip.bookedSeats + 2);
    });

    test('rejects more seats than are left', () async {
      final store = BookingStore(remote: _NoBackend(), clock: () => now);
      final full = sampleGroupTrips(now).last;
      expect(() => store.bookGroupTrip(trip: full, seats: 1, services: const []), throwsA(isA<BookingRejected>()));
    });

    test('cancellation request records the estimate and frees the seats', () async {
      BookingConfig.current = const BookingConfig(
        cancellationPolicy: CancellationPolicy([CancellationTier(minHoursBefore: 48, feePercent: 10)]),
      );
      addTearDown(() => BookingConfig.current = const BookingConfig());
      final store = BookingStore(remote: _NoBackend(), clock: () => now);
      final trip = sampleGroupTrips(now).first;
      final b = await store.bookGroupTrip(trip: trip, seats: 1, services: const []);
      final c = await store.requestCancellation(b, reason: 'Weather');
      expect(c.cancellation!.status, CancellationStatus.requested);
      expect(c.cancellation!.fee, const Jod.dinars(2));
      expect(c.cancellation!.refund, const Jod.dinars(18));
      expect(c.canRequestCancellation(now), isFalse);
      final again = await store.groupTrips();
      expect(again.trips.firstWhere((t) => t.id == trip.id).bookedSeats, trip.bookedSeats);
    });

    test('private request waits for the guide; availability is unknown', () async {
      final store = BookingStore(remote: _NoBackend(), clock: () => now);
      expect(await store.guideAvailability('Hamza', now.add(const Duration(days: 2)), 4), GuideAvailability.unknown);
      final q = PriceQuote.privateGuide(guideFee: const Jod.dinars(20), participants: 2, selected: const [], config: const BookingConfig());
      final b = await store.requestPrivateGuide(
        guideKey: 'Hamza',
        guideName: 'Hamza',
        destinationEn: 'Petra',
        destinationAr: 'البترا',
        start: now.add(const Duration(days: 2)),
        participants: 2,
        services: const [],
        quote: q,
      );
      expect(b.status, BookingStatus.awaitingGuide);
      expect(b.amountComplete, isFalse);
      expect(Booking.fromJson(b.toJson()).status, BookingStatus.awaitingGuide);
    });
  });

  test('StoryPlayer plays chapters in order and finishes', () async {
    final voice = _FakeVoice();
    final p = StoryPlayer(chapters: const ['a', 'b'], languageCode: 'en-US', voice: voice);
    await p.play();
    expect(voice.spoken, ['a', 'b']);
    expect(p.state, PlayerState.finished);
    expect(p.progress, 1);
    p.dispose();
  });

  test('Emergency links use the official numbers', () {
    expect(EmergencyLinks.call(EmergencyNumbers.unified).toString(), 'tel:911');
    expect(EmergencyLinks.call(EmergencyNumbers.touristPolice).toString(), 'tel:117777');
    final fix = LocationFix(latitude: 31.95, longitude: 35.91, accuracyMeters: 10, timestamp: now);
    expect(EmergencyLinks.nearby(NearbyKind.hospital, fix).toString(), contains('31.95,35.91'));
    expect(EmergencyLinks.directions(NearbyKind.police, fix).queryParameters['destination'], 'police station');
  });

  test('form rules', () {
    expect(SuggestionValidator.email('a@b.co'), isNull);
    expect(SuggestionValidator.email('nope'), isNotNull);
    expect(SuggestionValidator.description('short'), isNotNull);
    expect(PasswordRules.valid('abcdefg1'), isTrue);
    expect(PasswordRules.valid('abcdefgh'), isFalse);
  });

  testWidgets('Group trips list renders sample trips with labels in Arabic RTL', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = BookingStore(remote: _NoBackend(), clock: () => now);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
      home: GroupTripsScreen(store: store),
    ));
    await tester.pumpAndSettle();
    expect(find.text('الرحلات الجماعية'), findsOneWidget);
    expect(find.text('تجريبية'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
