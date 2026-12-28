import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/core/demo/demo_mode.dart';
import 'package:jordan_side/core/theme/app_theme.dart';
import 'package:jordan_side/features/bookings/data/booking_remote.dart';
import 'package:jordan_side/features/bookings/data/booking_store.dart';
import 'package:jordan_side/features/bookings/data/place_match.dart';
import 'package:jordan_side/features/bookings/models/family_suitability.dart';
import 'package:jordan_side/features/bookings/models/group_trip.dart';
import 'package:jordan_side/features/bookings/models/money.dart';
import 'package:jordan_side/features/bookings/screens/group_trips_screen.dart';
import 'package:jordan_side/features/bookings/screens/private_guide_screen.dart';
import 'package:jordan_side/features/discover/data/demo_discover_catalog.dart';
import 'package:jordan_side/features/discover/data/discover_store.dart';
import 'package:jordan_side/features/discover/models/discover_item.dart';
import 'package:jordan_side/features/discover/models/live_destination.dart';
import 'package:jordan_side/features/discover/models/place_data.dart';
import 'package:jordan_side/features/discover/screens/place_details_screen.dart';
import 'package:jordan_side/features/guides_providers/data/guide_directory.dart';
import 'package:jordan_side/features/guides_providers/models/guide_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A server that answers with [trips] and a calendar where [busy] is taken.
class _Server implements BookingRemote {
  _Server({this.trips = const [], this.busy = const {}, this.error});
  List<GroupTrip> trips;
  final Set<String> busy;
  Object? error;

  @override
  Future<List<GroupTrip>> publishedTrips() async => error == null ? trips : throw error!;
  @override
  Future<GuideAvailability> guideAvailability({required String guideKey, required DateTime start, required int hours}) async =>
      busy.contains(guideKey) ? GuideAvailability.unavailable : GuideAvailability.unknown;
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<Never>.error(const BookingBackendUnavailable('not_deployed'));
}

class _Places implements DestinationSource {
  @override
  Future<List<Map<String, Object?>>> load() async => [
        for (var i = 0; i < 11; i++) {'id': 'p$i', 'slug': 'place-$i', 'title': 'Place $i', 'title_ar': 'مكان $i', 'region': 'Karak', 'activity_type': 'sightseeing', 'description': ''},
        {'id': 'j', 'slug': 'jerash', 'title': 'Jerash', 'title_ar': 'جرش', 'region': 'Jerash', 'activity_type': 'sightseeing', 'description': ''},
      ];
}

class _Guides implements GuideSource {
  @override
  Future<List<GuideProfile>> guides() async => const [
        GuideProfile(id: 'north', name: 'Guide North', regions: ['Ajloun']),
        GuideProfile(id: 'petra-busy', name: 'Guide Busy', regions: ['Petra']),
        GuideProfile(id: 'petra-free', name: 'Guide South', regions: ['Petra', 'Wadi Rum']),
      ];
  @override
  Future<List<GuideReview>> reviews(String guideId) async => const [];
}

GroupTrip trip(String id, String destination, {String title = 'A day out', int booked = 0, int day = 5}) {
  final start = DateTime.now().add(Duration(days: day));
  return GroupTrip(
    id: id,
    titleEn: title,
    titleAr: 'رحلة يوم',
    destinationEn: destination,
    destinationAr: 'وجهة',
    guideName: 'Guide $id',
    start: start,
    end: start.add(const Duration(hours: 5)),
    meetingPointEn: 'Gate',
    meetingPointAr: 'البوابة',
    capacity: 10,
    bookedSeats: booked,
    pricePerSeat: const Jod.dinars(20),
    family: const FamilySuitability(childrenAllowed: true, familyFriendly: true),
  );
}

DiscoverItem place(String id) => demoDiscoverItems.firstWhere((p) => p.id == id);

const wadiRum = LiveDestination(
  id: 'wadi-rum', nameEn: 'Wadi Rum', nameAr: 'وادي رم', type: DiscoverCategory.adventure,
  areaEn: 'Aqaba', areaAr: 'العقبة', governorate: Governorate.aqaba, descriptionEn: 'Desert.', descriptionAr: 'صحراء.',
);

void main() {
  late BookingStore original;
  late String? Function() originalUser;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final (family, file) in const [('ReadexPro', 'ReadexPro-Regular'), ('ReemKufi', 'ReemKufi-SemiBold'), ('CormorantGaramond', 'CormorantGaramond-SemiBold')]) {
      await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(File('assets/fonts/$file.ttf').readAsBytesSync())))).load();
    }
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    original = BookingStore.instance;
    originalUser = DemoMode.realUserId;
    DemoMode.realUserId = () => null;
    GuideDirectory.debugSource = _Guides();
  });
  tearDown(() {
    BookingStore.instance = original;
    DemoMode.realUserId = originalUser;
    GuideDirectory.debugSource = null;
  });

  Future<void> open(WidgetTester tester, Widget screen, {bool ar = false, bool dark = false}) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      locale: Locale(ar ? 'ar' : 'en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: screen,
    ));
    await tester.pumpAndSettle();
  }

  group('matching a trip to a place', () {
    bool goes(String destination, PlaceData p) => tripVisits(trip('t', destination), p);

    test('by name, by town and by another name of the same place', () {
      expect(goes('Petra', place('petra')), isTrue);
      expect(goes('Wadi Musa', place('petra')), isTrue);
      expect(goes('Jerash', place('jerash')), isTrue);
      expect(goes('Jerash & Ajloun', place('ajloun-castle')), isTrue);
      expect(goes('Amman', place('roman-theatre')), isTrue);
      expect(goes('Wadi Rum', wadiRum), isTrue);
    });

    test('not by governorate, and Little Petra is not Petra', () {
      expect(goes('Aqaba', wadiRum), isFalse);
      expect(goes('Little Petra', place('petra')), isFalse);
      expect(goes('Petra', place('little-petra')), isFalse);
      expect(goes('Little Petra', place('little-petra')), isTrue);
      expect(goes('Jerash', place('petra')), isFalse);
      expect(goes('', place('petra')), isFalse);
    });

    test('every destination in the sample SQL names a place of the app', () {
      final sql = File('supabase/manual_setup/2026-12-24_sample_group_trips.sql').readAsStringSync();
      final rows = RegExp(r"\(\s*\d+,\s*\d+, time '[^']+', \d+, '(?:[^']|'')+', '(?:[^']|'')+', '([^']+)',").allMatches(sql);
      expect(rows.length, 14);
      for (final r in rows) {
        final d = r.group(1)!;
        expect(demoDiscoverItems.any((p) => goes(d, p)), isTrue, reason: d);
      }
    });
  });

  group('place page', () {
    for (final (ar, dark) in const [(false, false), (true, true), (true, false)]) {
      testWidgets('trips there come first (${ar ? 'Arabic' : 'English'}, ${dark ? 'dark' : 'light'})', (tester) async {
        BookingStore.instance = BookingStore(remote: _Server(trips: [trip('a', 'Petra'), trip('b', 'Jerash'), trip('c', 'Wadi Musa')]));
        await open(tester, PlaceDetailsScreen(place: place('petra')), ar: ar, dark: dark);
        expect(find.text(ar ? 'رحلات لهون مع مرشد' : 'Trips here with a guide'), findsOneWidget);
        expect(find.textContaining('Guide a'), findsOneWidget);
        expect(find.textContaining('Guide c'), findsOneWidget);
        expect(find.textContaining('Guide b'), findsNothing);
        expect(find.text('Plan your trip'), findsNothing);
        expect(find.text('خطّط رحلتك'), findsNothing);
        await tester.tap(find.text(ar ? 'شوف الرحلات' : 'See the trips'));
        await tester.pumpAndSettle();
        expect(find.byType(GroupTripsScreen), findsOneWidget);
        expect(find.byType(GroupTripCard), findsWidgets);
        expect(find.textContaining('Guide b'), findsNothing);
        expect(tester.takeException(), isNull);
      });

      testWidgets('no trips: plan with a guide (${ar ? 'Arabic' : 'English'}, ${dark ? 'dark' : 'light'})', (tester) async {
        BookingStore.instance = BookingStore(remote: _Server(trips: [trip('b', 'Jerash')]));
        await open(tester, PlaceDetailsScreen(place: place('petra')), ar: ar, dark: dark);
        expect(find.text(ar ? 'ما في رحلات لهون حاليًا' : 'No trips here yet'), findsOneWidget);
        expect(find.text(ar ? 'اقترح لي خطة' : 'Suggest a plan for me'), findsOneWidget);
        await tester.tap(find.text(ar ? 'رتّب رحلة مع مرشد' : 'Plan with a guide').last);
        await tester.pumpAndSettle();
        final screen = tester.widget<PrivateGuideScreen>(find.byType(PrivateGuideScreen));
        expect(screen.initialDestination?.id, 'petra');
        expect(find.text(ar ? 'المشاركون' : 'Participants'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('one trip opens it; a full trip leaves the guide as the way in', (tester) async {
      final server = _Server(trips: [trip('a', 'Petra')]);
      BookingStore.instance = BookingStore(remote: server);
      await open(tester, PlaceDetailsScreen(place: place('petra')));
      await tester.tap(find.text('See the trip'));
      await tester.pumpAndSettle();
      expect(find.byType(GroupTripDetailScreen), findsOneWidget);

      server.trips = [trip('a', 'Petra', booked: 10)];
      Navigator.of(tester.element(find.byType(GroupTripDetailScreen))).pop();
      await tester.pumpAndSettle();
      expect(find.text('Fully booked'), findsOneWidget);
      expect(find.text('See the trip'), findsNothing);
      expect(find.text('Plan with a guide'), findsNWidgets(2));
    });

    testWidgets('no connection says so, shows no sample trips, and can retry', (tester) async {
      final server = _Server(error: const BookingBackendUnavailable('offline'));
      BookingStore.instance = BookingStore(remote: server);
      await open(tester, PlaceDetailsScreen(place: place('petra')));
      expect(find.text('Could not load the trips here'), findsOneWidget);
      expect(find.text('No trips here yet'), findsNothing);
      expect(find.text('Sample'), findsNothing);
      server
        ..error = null
        ..trips = [trip('a', 'Petra')];
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Trips here with a guide'), findsOneWidget);
    });
  });

  for (final ar in const [false, true]) {
    testWidgets('day first, then guides: busy ones cannot be picked (${ar ? 'Arabic' : 'English'})', (tester) async {
      BookingStore.instance = BookingStore(remote: _Server(busy: {'petra-busy'}));
      await open(tester, PrivateGuideScreen(initialDestination: place('petra')), ar: ar, dark: ar);
      final next = find.widgetWithText(FilledButton, ar ? 'متابعة' : 'Continue');
      expect(tester.widget<FilledButton>(next).onPressed, isNull);

      final date = find.text(ar ? 'اختر تاريخًا' : 'Choose a date');
      await tester.ensureVisible(date);
      await tester.pumpAndSettle();
      await tester.tap(date);
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: find.byType(DatePickerDialog), matching: find.byType(TextButton)).last);
      await tester.pumpAndSettle();
      await tester.tap(next);
      await tester.pumpAndSettle();

      double top(String name) => tester.getTopLeft(find.text(name)).dy;
      expect(top('Guide South') < top('Guide North'), isTrue);
      expect(top('Guide North') < top('Guide Busy'), isTrue);
      expect(find.text(ar ? 'مشغول بهالوقت' : 'Busy at this time'), findsOneWidget);
      await tester.tap(find.text('Guide Busy'));
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(next).onPressed, isNull);
      await tester.tap(find.text('Guide South'));
      await tester.pumpAndSettle();
      await tester.tap(next);
      await tester.pumpAndSettle();
      await tester.tap(next);
      await tester.pumpAndSettle();
      expect(find.text('Guide South'), findsOneWidget);
      expect(find.textContaining(ar ? 'البترا: السيق والخزنة' : 'Petra: the Siq & Treasury'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('from a guide, the guide stays first and chosen', (tester) async {
    BookingStore.instance = BookingStore(remote: _Server());
    await open(tester, const PrivateGuideScreen(initialProfile: GuideProfile(id: 'north', name: 'Guide North')));
    expect(find.text('Guide & destination'), findsOneWidget);
    expect(find.text('Guide North'), findsWidgets);
  });

  testWidgets('a few places first, those of the guide on top, all when asked', (tester) async {
    final catalogue = DiscoverCatalogStore.instance..debugReset();
    DiscoverCatalogStore.debugDestinations = _Places();
    addTearDown(() {
      DiscoverCatalogStore.debugDestinations = null;
      catalogue.debugReset();
    });
    await catalogue.ensureLive();
    BookingStore.instance = BookingStore(remote: _Server());
    await open(tester, const PrivateGuideScreen(initialProfile: GuideProfile(id: 'north', name: 'Guide North', regions: ['Jerash'])));
    final chips = find.byType(ChoiceChip);
    expect(chips, findsNWidgets(8));
    expect(find.descendant(of: chips.first, matching: find.textContaining('Jerash')), findsOneWidget);
    final all = find.textContaining('Show all places');
    await tester.ensureVisible(all);
    await tester.pumpAndSettle();
    await tester.tap(all);
    await tester.pumpAndSettle();
    expect(chips, findsNWidgets(12));
    expect(all, findsNothing);
  });
}
