import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/core/data/backend.dart';
import 'package:jordan_side/core/data/live_service.dart';
import 'package:jordan_side/core/demo/demo_mode.dart';
import 'package:jordan_side/core/theme/app_theme.dart';
import 'package:jordan_side/core/widgets/day_picker.dart';
import 'package:jordan_side/features/activities/data/activity_store.dart';
import 'package:jordan_side/features/bookings/booking_config.dart';
import 'package:jordan_side/features/bookings/data/booking_remote.dart';
import 'package:jordan_side/features/bookings/data/booking_store.dart';
import 'package:jordan_side/features/bookings/data/place_match.dart';
import 'package:jordan_side/features/bookings/models/booking.dart';
import 'package:jordan_side/features/bookings/models/family_suitability.dart';
import 'package:jordan_side/features/bookings/models/group_trip.dart';
import 'package:jordan_side/features/bookings/models/money.dart';
import 'package:jordan_side/features/bookings/screens/group_trips_screen.dart';
import 'package:jordan_side/features/bookings/screens/guide_trips_screen.dart';
import 'package:jordan_side/features/cooks/data/cook_store.dart';
import 'package:jordan_side/features/experience_requests/data/experience_store.dart';
import 'package:jordan_side/features/experience_requests/screens/traveller_screens.dart';
import 'package:jordan_side/features/transport/data/ride_store.dart';
import 'package:jordan_side/features/trips/data/trip_plan_store.dart';
import 'package:jordan_side/features/trips/screens/my_trips_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

// What ayham reported on 1 Jan 2027: the day of a request, the seats, children
// on a trip, and bookings or cancelled things that did not show.

class _Remote implements BookingRemote {
  List<Booking> mine = [];
  GroupTrip? now;
  Object? configError, mineError;
  Completer<List<Booking>>? slow;
  int? bookedSeats;

  @override
  Future<BookingConfig> loadConfig() async {
    if (configError != null) throw configError!;
    return const BookingConfig();
  }

  @override
  Future<List<Booking>> myBookings() async {
    if (slow != null) return slow!.future;
    if (mineError != null) throw mineError!;
    return [...mine];
  }

  @override
  Future<GroupTrip?> trip(String id) async => now;

  @override
  Future<Booking> bookGroupTrip({required GroupTrip trip, required int seats, required List<String> serviceIds, String? notes}) async {
    bookedSeats = seats;
    return _booking('new');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<Never>.error(const BookingBackendUnavailable('not_deployed'));
}

class _Calls implements ServerCalls {
  @override
  String? userId = 'me';
  @override
  bool get signedIn => userId != null;
  final answers = <String, Object?>{};
  final missing = <String>{};
  @override
  Future<Object?> call(String function, [Map<String, Object?> params = const {}]) async {
    if (missing.contains(function)) throw const BackendFailure(BackendIssue.missing);
    return answers[function];
  }
}

Booking _booking(String id, {BookingStatus status = BookingStatus.confirmed, int inDays = 5}) => Booking(
      id: id, model: BookingModel.groupTrip, source: BookingSource.server, status: status, titleEn: 'Trip $id', titleAr: 'رحلة $id',
      guideName: 'Guide', start: DateTime.now().add(Duration(days: inDays)), participants: 2, amount: const Jod.dinars(20), amountComplete: true,
      createdAt: DateTime.now(),
    );

GroupTrip _trip({int capacity = 12, int booked = 1, FamilySuitability? family}) => GroupTrip(
      id: 't1', titleEn: 'High trail', titleAr: 'المسار العالي', destinationEn: 'Petra', destinationAr: 'البترا', guideName: 'Guide',
      start: DateTime.now().add(const Duration(days: 9)), end: DateTime.now().add(const Duration(days: 9, hours: 6)),
      meetingPointEn: 'Gate', meetingPointAr: 'البوابة', capacity: capacity, bookedSeats: booked, pricePerSeat: const Jod.dinars(20),
      descriptionEn: 'A day.', descriptionAr: 'يوم.', isSample: false,
      family: family ?? FamilySuitability.decided(adultsOnly: false, fromAge: 10, traits: const {TripTrait.highEdges, TripTrait.toilets}),
      itinerary: const [], services: const [],
    );

Map<String, Object?> _activity(String id) => {
      'id': id, 'kind': 'hike', 'title': 'Walk $id', 'about': 'Easy.', 'town': 'ajloun', 'meeting_point': 'Gate',
      'starts_at': DateTime.now().add(const Duration(days: 3)).toUtc().toIso8601String(),
      'ends_at': DateTime.now().add(const Duration(days: 3, hours: 2)).toUtc().toIso8601String(), 'capacity': 9, 'taken': 1, 'price_fils': 0,
      'difficulty': null, 'distance_km': null, 'min_age': null, 'bring': '', 'status': 'approved', 'cancel_reason': null,
      'group': {'id': 'g1', 'name': 'Walkers', 'about': 'We walk.', 'town': 'amman', 'link': null, 'done': 0},
    };

void main() {
  late _Remote remote;
  String? user;
  final plans = TripPlanStore.instance;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    user = 'u1';
    DemoMode.realUserId = () => user;
    remote = _Remote();
    plans.debugReset();
    ActivityStore.instance.clear();
    CookStore.instance.clear();
    RideStore.instance.clear();
    ExperienceStore.instance.clear();
  });
  tearDown(() {
    DemoMode.realUserId = () => null;
    ServerCalls.debugSource = null;
    BookingStore.instance = BookingStore();
  });

  Future<void> show(WidgetTester tester, Widget page, {bool arabic = false, bool dark = false, Size size = const Size(390, 844), double text = 1}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(MaterialApp(
      theme: dark ? AppTheme.dark : AppTheme.light,
      locale: Locale(arabic ? 'ar' : 'en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(text)), child: child!),
      home: page,
    ));
    await tester.pumpAndSettle();
  }

  group('The day of a request', () {
    testWidgets('comes from the calendar only, and a start day out of range still opens', (tester) async {
      final today = DateUtils.dateOnly(DateTime.now());
      await show(tester, Builder(
        builder: (context) => TextButton(
          onPressed: () => pickDay(context: context, initialDate: today.subtract(const Duration(days: 9)), firstDate: today, lastDate: today.add(const Duration(days: 30))),
          child: const Text('open'),
        ),
      ));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.byType(CalendarDatePicker), findsOneWidget);
      // No pencil: typing 5/1 used to become 1 May.
      expect(find.byIcon(Icons.edit_outlined), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the form says what is missing, and the chosen day is kept', (tester) async {
      ServerCalls.debugSource = _Calls()..answers['my_experience_requests'] = <Object?>[];
      await show(tester, const ExperienceFormScreen(), size: const Size(390, 1500));
      expect(find.text('Still missing: what you want (20 letters or more), the day, your budget'), findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('experience-body')), 'A calm day in Ajloun with my parents');
      await tester.enterText(find.byKey(const ValueKey('experience-budget')), '80');
      await tester.pumpAndSettle();
      expect(find.text('Still missing: the day'), findsOneWidget);
      await tester.tap(find.text('Choose a day'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Choose a day'), findsNothing);
      expect(find.textContaining('Still missing'), findsNothing);
      expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Send my request')).onPressed, isNotNull);
    });
  });

  group('Seats', () {
    FilledButton reserve(WidgetTester tester) => tester.widget(find.byType(FilledButton));

    testWidgets('every seat that is left can be chosen, and nothing else blocks the button', (tester) async {
      await show(tester, GroupBookingScreen(trip: _trip(), store: BookingStore(remote: remote)));
      expect(reserve(tester).onPressed, isNotNull);
      for (var i = 0; i < 10; i++) {
        await tester.tap(find.byTooltip('More'));
        await tester.pump();
      }
      expect(find.text('11'), findsOneWidget);
      expect(find.text('That is all that is left.'), findsOneWidget);
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(find.text('Reserve 11 seats?'), findsOneWidget);
      expect(find.textContaining('The guide takes children from 10 years.'), findsWidgets);
      await tester.tap(find.widgetWithText(FilledButton, 'Reserve'));
      await tester.pumpAndSettle();
      expect(remote.bookedSeats, 11);
    });

    testWidgets('the number is read again when the page opens', (tester) async {
      remote.now = _trip(booked: 10);
      await show(tester, GroupBookingScreen(trip: _trip(booked: 1), store: BookingStore(remote: remote)));
      expect(find.text('2 seats left'), findsOneWidget);
      remote.now = _trip(booked: 12);
      await show(tester, GroupBookingScreen(trip: _trip(booked: 1), store: BookingStore(remote: remote)));
      expect(find.text('This trip is fully booked.'), findsOneWidget);
      expect(reserve(tester).onPressed, isNull);
    });
  });

  group('Children', () {
    test('the decision of the guide survives saving, old trips still read', () {
      final f = FamilySuitability.decided(adultsOnly: false, fromAge: 10, traits: const {TripTrait.highEdges}, safetyNote: 'Hold hands');
      final back = FamilySuitability.fromJson(f.toJson());
      expect((back.minimumAge, back.childrenAllowed, back.safetyNote), (10, true, 'Hold hands'));
      expect(back.traits, {TripTrait.highEdges});
      expect(back.allowsAge(9), isFalse);
      expect(FamilySuitability.decided(adultsOnly: true).allowsAge(17), isFalse);
      expect(FamilySuitability.decided(adultsOnly: false).allowsAge(1), isTrue);
      final old = FamilySuitability.fromJson(const {'children_allowed': true, 'family_friendly': true, 'minimum_age': 8, 'traits': ['something_new']});
      expect((old.minimumAge, old.traits.isEmpty), (8, true));
    });

    test('the suggestion is the strictest of the trip and the place', () {
      expect(TripTrait.suggest({TripTrait.toilets}), (0, null));
      expect(TripTrait.suggest({TripTrait.stairs, TripTrait.water}), (12, TripTrait.water));
      expect(placeAge(['Wadi Mujib']).$1, 18);
      expect(placeAge(['Petra', 'Jerash']).$1, 0);
    });

    for (final arabic in [false, true]) {
      testWidgets('the trip page says who it suits and why (${arabic ? 'Arabic' : 'English'})', (tester) async {
        await show(tester, GroupTripDetailScreen(trip: _trip(), store: BookingStore(remote: remote)), arabic: arabic, size: const Size(390, 1800), dark: arabic);
        expect(find.text(arabic ? 'مناسبة للأطفال؟' : 'Is it good for children?'), findsOneWidget);
        expect(find.text(arabic ? 'الأطفال من عمر 10 سنين' : 'Children from 10 years'), findsOneWidget);
        expect(find.text(arabic ? 'حواف عالية' : 'High edges'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('the guide must decide, and gets a suggestion from what the trip is like', (tester) async {
      await show(tester, CreateGroupTripScreen(store: BookingStore(remote: remote), meetingPoint: 'Gate'), size: const Size(390, 1300));
      await tester.enterText(find.byType(TextField).at(0), 'Morning on the cliffs');
      await tester.enterText(find.byType(TextField).at(1), 'Dana');
      await tester.pump();
      Future<void> next() async {
        await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
        await tester.pumpAndSettle();
      }

      await next();
      await tester.tap(find.text('Choose a date'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await next();
      await next();
      expect(find.text('What is the trip like?'), findsOneWidget);
      expect(find.text('Choose who can come to continue.'), findsOneWidget);
      expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue')).onPressed, isNull);
      await tester.tap(find.text('High edges'));
      await tester.pumpAndSettle();
      expect(find.text('Our suggestion: from 10 years'), findsOneWidget);
      await tester.tap(find.text('Children from an age'));
      await tester.pumpAndSettle();
      expect(find.text('From 10 years'), findsOneWidget);
      await next();
      await next();
      expect(find.text('Children from 10 years'), findsOneWidget);
    });
  });

  group('Bookings do not disappear', () {
    test('without internet the list stays and says it can be old', () async {
      remote.mine = [_booking('a'), _booking('b'), _booking('c', status: BookingStatus.cancelled)];
      final store = BookingStore(remote: remote);
      await store.ensureLoaded();
      expect(store.bookings.length, 3);
      remote.mineError = const BookingBackendUnavailable('offline');
      await store.reload();
      expect((store.bookings.length, store.loadFailed), (3, true));
      remote.mineError = null;
      await store.reload();
      expect(store.loadFailed, isFalse);
    });

    test('bookings show when the settings cannot be read', () async {
      remote
        ..configError = StateError('no settings')
        ..mine = [_booking('a')];
      final store = BookingStore(remote: remote);
      await store.ensureLoaded();
      expect(store.bookings.length, 1);
    });

    test('a slow older answer does not remove a new booking', () async {
      final store = BookingStore(remote: remote);
      await store.ensureLoaded();
      remote.slow = Completer();
      final reading = store.reload();
      await store.bookGroupTrip(trip: _trip(), seats: 1, services: const []);
      remote.slow!.complete([]);
      await reading;
      expect(store.bookings.map((b) => b.id), ['new']);
    });

    test('another account never sees them', () async {
      remote.mine = [_booking('a')];
      final store = BookingStore(remote: remote);
      await store.ensureLoaded();
      user = 'u2';
      remote.mineError = const BookingBackendUnavailable('offline');
      await store.reload();
      expect(store.bookings, isEmpty);
    });

    test('a deleted plan is kept and comes back; plans of a guest move to the account', () async {
      user = null;
      final a = await plans.createPlan(title: 'Aqaba');
      await plans.createPlan(title: 'Petra');
      await plans.delete(a.id);
      plans.debugReset();
      user = 'u1';
      await plans.ensureLoaded();
      expect(plans.plans.map((p) => p.title), ['Petra']);
      expect(plans.deletedPlans.map((p) => p.title), ['Aqaba']);
      await plans.restore(a.id);
      expect((plans.plans.length, plans.deletedPlans.length), (2, 0));
      // Moved, not copied: the next guest on this phone starts empty.
      user = null;
      await plans.ensureLoaded();
      expect(plans.plans, isEmpty);
    });

    test('an activity that was left is still known, with or without the new server function', () async {
      final server = _Calls()
        ..answers['activity_board'] = <Object?>[]
        ..answers['my_activities'] = [_activity('a1')]
        ..missing.add('my_left_activities');
      ServerCalls.debugSource = server;
      final store = ActivityStore.instance;
      await store.ensureLoaded();
      expect((store.joined.length, store.left.length), (1, 0));
      // The server stops listing it once the user has left.
      final leaving = store.leave('a1');
      await Future<void>.delayed(Duration.zero);
      server.answers['my_activities'] = <Object?>[];
      await leaving;
      await store.ensureLoaded();
      expect((store.joined.length, store.left.map((a) => a.id).toList().join()), (0, 'a1'));
      server.missing.clear();
      server.answers['my_left_activities'] = [_activity('a1'), _activity('a2')];
      await store.ensureLoaded();
      expect(store.left.length, 2);
    });

    for (final (arabic, size, text) in [(false, const Size(390, 844), 1.0), (true, const Size(390, 844), 1.0), (true, const Size(320, 568), 1.5), (false, const Size(320, 568), 1.5)]) {
      testWidgets('Cancelled shows everything that was called off (${arabic ? 'ar' : 'en'}, ${size.width}, text $text)', (tester) async {
        remote.mine = [_booking('a'), _booking('b'), _booking('c', status: BookingStatus.cancelled), _booking('d', status: BookingStatus.declined)];
        BookingStore.instance = BookingStore(remote: remote);
        ServerCalls.debugSource = _Calls()
          ..answers['activity_board'] = <Object?>[]
          ..answers['my_activities'] = <Object?>[]
          ..answers['my_left_activities'] = [_activity('a1')];
        final p = await plans.createPlan(title: 'Aqaba');
        await plans.createPlan(title: 'Petra');
        await plans.delete(p.id);
        await show(tester, const MyTripsScreen(), arabic: arabic, dark: arabic, size: size, text: text);
        final tab = find.text(arabic ? 'الملغاة · 4' : 'Cancelled · 4');
        expect(find.text(arabic ? 'القادمة · 2' : 'Upcoming · 2'), findsOneWidget);
        expect(find.text(arabic ? 'الخطط · 1' : 'Plans · 1'), findsOneWidget);
        await tester.ensureVisible(tab);
        await tester.tap(tab);
        await tester.pumpAndSettle();
        final back = find.text(arabic ? 'رجّعها' : 'Bring it back');
        await tester.scrollUntilVisible(back, 200, scrollable: find.descendant(of: find.byType(RefreshIndicator), matching: find.byType(Scrollable)).first);
        await tester.pumpAndSettle();
        await tester.tap(back);
        await tester.pumpAndSettle();
        expect(plans.plans.length, 2);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
