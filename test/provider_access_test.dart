import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/core/demo/demo_mode.dart';
import 'package:jordan_side/features/bookings/data/booking_remote.dart';
import 'package:jordan_side/features/bookings/data/booking_store.dart';
import 'package:jordan_side/features/bookings/data/booking_support.dart';
import 'package:jordan_side/features/bookings/booking_config.dart';
import 'package:jordan_side/features/bookings/data/sample_trips.dart';
import 'package:jordan_side/features/bookings/models/booking.dart';
import 'package:jordan_side/features/bookings/models/group_trip.dart';
import 'package:jordan_side/features/bookings/screens/guide_trips_screen.dart';
import 'package:jordan_side/features/provider/provider_access.dart';
import 'package:jordan_side/features/provider/provider_workspace_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Who gets the guide tools, and what the guide's own list says about a trip.

class _Access implements ProviderAccessSource {
  const _Access(this.value);
  final ProviderAccess value;
  @override
  Future<ProviderAccess> load() async => value;
}

/// A server that answers, with no bookings and the given trips.
class _Server implements BookingRemote {
  _Server(this.trips);
  final List<GroupTrip> trips;
  int bookingReads = 0;
  @override
  Future<BookingConfig> loadConfig() async => BookingConfig.current;
  @override
  Future<List<Booking>> myBookings() async {
    bookingReads++;
    return const [];
  }

  @override
  Future<List<GroupTrip>> myTrips() async => trips;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Desk implements BookingSupport {
  const _Desk(this.requests);
  final List<GuideRequest> requests;
  @override
  Future<List<GuideRequest>> guideRequests() async => requests;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

GuideRequest request(String title, String status, {bool cancelled = false, int inDays = 1}) => GuideRequest.fromJson({
      'id': title, 'model': 'private_guide', 'status': status, 'title_en': title, 'participants': 2,
      'starts_at': DateTime.now().add(Duration(days: inDays)).toUtc().toIso8601String(),
      if (cancelled) 'cancellation': {'requested_at': DateTime.now().toUtc().toIso8601String(), 'status': 'requested'},
    });

void main() {
  setUpAll(() => DemoMode.realUserId = () => null);
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() {
    ProviderAccessDesk.debugSource = null;
    BookingHelpDesk.debugSupport = null;
  });

  Future<void> open(WidgetTester tester, ProviderAccess access, [List<GroupTrip> trips = const []]) async {
    ProviderAccessDesk.debugSource = _Access(access);
    await tester.pumpWidget(MaterialApp(home: ProviderWorkspaceScreen(store: BookingStore(remote: _Server(trips)))));
    await tester.pumpAndSettle();
  }

  for (final (access, title) in [
    (ProviderAccess.none, 'Provider mode is for approved providers'),
    (ProviderAccess.guidePending, 'Your guide application is under review'),
    (ProviderAccess.guideRejected, 'Your guide application was not approved'),
    (ProviderAccess.partnerPending, 'Your application is under review'),
    (ProviderAccess.partnerRejected, 'Your application was not approved'),
    (ProviderAccess.partnerSuspended, 'Your provider account is suspended'),
    // Approved, but this build has no server functions to work with.
    (ProviderAccess.foodApproved, 'Your tools are not open yet'),
    (ProviderAccess.transportApproved, 'Your tools are not open yet'),
  ]) {
    testWidgets('$access: a notice instead of the guide tools', (tester) async {
      await open(tester, access);
      expect(find.text(title), findsOneWidget);
      expect(find.text('Listings'), findsNothing);
    });
  }

  testWidgets('approved and suspended guides keep the tools', (tester) async {
    await open(tester, ProviderAccess.guideApproved);
    expect(find.text('Listings'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await open(tester, ProviderAccess.guideSuspended);
    expect(find.text('Listings'), findsOneWidget);
    expect(find.textContaining('suspended'), findsOneWidget);
  });

  testWidgets('a trip that waits for an admin says so in Listings', (tester) async {
    final base = sampleGroupTrips(DateTime.now()).first;
    final trip = GroupTrip.fromJson({...base.toJson(), 'id': 'server-trip', 'review_status': 'pending'});
    await open(tester, ProviderAccess.guideApproved, [trip]);
    await tester.tap(find.text('Listings'));
    await tester.pumpAndSettle();
    expect(find.text('Waiting for approval'), findsWidgets);
  });

  testWidgets('accepted private trips are in Today and Calendar, cancelled ones are not', (tester) async {
    BookingHelpDesk.debugSupport = _Desk([
      request('Private Petra day', 'confirmed'),
      request('Private Jerash day', 'confirmed', cancelled: true),
      request('Private Ajloun day', 'awaiting_guide'),
    ]);
    await open(tester, ProviderAccess.guideApproved);
    expect(find.text('1 waiting for your answer'), findsOneWidget);
    expect(find.text('Private Petra day'), findsOneWidget);
    expect(find.text('Private Jerash day'), findsNothing);
    await tester.tap(find.text('Calendar'));
    await tester.pumpAndSettle();
    expect(find.text('Private Petra day'), findsOneWidget);
    expect(find.text('Private Jerash day'), findsNothing);
    expect(find.text('Private Ajloun day'), findsNothing);
  });

  test('a cancelled server booking with nothing paid is final, not pending', () {
    final b = Booking.fromJson({
      'id': 'b', 'model': 'group_trip', 'source': 'server', 'status': 'confirmed',
      'starts_at': DateTime.now().add(const Duration(days: 3)).toUtc().toIso8601String(),
      'cancellation': {'requested_at': DateTime.now().toUtc().toIso8601String(), 'status': 'requested'},
    });
    expect(b.cancelledForGood, isTrue);
  });

  testWidgets('the meeting point chosen before the form is already in it', (tester) async {
    tester.view.physicalSize = const Size(1200, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
        home: CreateGroupTripScreen(store: BookingStore(remote: _Server(const [])), meetingPoint: 'Ajloun Castle gate')));
    await tester.pumpAndSettle();
    final state = tester.state(find.byType(CreateGroupTripScreen)) as dynamic;
    expect((state.meeting as TextEditingController).text, 'Ajloun Castle gate');
  });

  test('reload reads the server again once loaded', () async {
    final server = _Server(const []);
    final store = BookingStore(remote: server);
    await store.ensureLoaded();
    await store.ensureLoaded();
    expect(server.bookingReads, 1);
    await store.reload();
    expect(server.bookingReads, 2);
  });
}
