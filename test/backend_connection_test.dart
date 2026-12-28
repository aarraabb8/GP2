import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/core/data/backend.dart';
import 'package:jordan_side/features/bookings/data/booking_support.dart';
import 'package:jordan_side/features/bookings/models/booking.dart';
import 'package:jordan_side/features/bookings/models/group_trip.dart';
import 'package:jordan_side/features/bookings/screens/booking_support_screens.dart';
import 'package:jordan_side/features/bookings/widgets/booking_widgets.dart' show seatsShort;
import 'package:jordan_side/features/guides_providers/data/guide_directory.dart';
import 'package:jordan_side/features/guides_providers/models/guide_profile.dart';
import 'package:jordan_side/features/guides_providers/screens/live_guides_view.dart';
import 'package:jordan_side/features/notifications/data/notification_store.dart';
import 'package:jordan_side/features/notifications/screens/notification_list.dart';
import 'package:jordan_side/features/passport/data/supabase_passport_repository.dart';
import 'package:jordan_side/features/passport/models/passport_models.dart';

// Fakes that answer with rows shaped like the live server's.

class _Guides implements GuideSource {
  _Guides(this.list, {this.error});
  final List<GuideProfile> list;
  Object? error;

  @override
  Future<List<GuideProfile>> guides() async => error == null ? list : throw error!;
  @override
  Future<List<GuideReview>> reviews(String guideId) async => const [];
}

class _Inbox implements NotificationSource {
  _Inbox(this.items);
  final List<AppNotification> items;
  final read = <String>[];

  @override
  Future<List<AppNotification>> load() async => items;
  @override
  Future<void> markRead(String id) async => read.add(id);
}

class _Support implements BookingSupport {
  _Support({this.requests = const [], this.error});
  List<GuideRequest> requests;
  Object? error;
  final calls = <String>[];
  Map<TripPart, PartReview>? sent;

  @override
  Future<bool> isReviewed(String bookingId) async => false;
  @override
  Future<void> submitReview(String bookingId, Map<TripPart, PartReview> ratings) async {
    if (error != null) throw error!;
    sent = ratings;
  }

  @override
  Future<void> fileComplaint(String bookingId, TripPart about, String description) async =>
      calls.add('complaint ${about.name} $description');
  @override
  Future<List<GuideRequest>> guideRequests() async => requests;
  @override
  Future<void> respond(String bookingId, {required bool accept, String? reason}) async =>
      calls.add('$bookingId $accept $reason');
}

const _guideRow = <String, Object?>{
  'id': 'g-1',
  'first_name': 'Test',
  'last_name': 'Guide',
  'bio': null,
  'languages': ['Arabic', 'English'],
  'regions': ['Petra'],
  'average_rating': 0,
  'review_count': 0,
  'top_guide_status': false,
  'licence_verified': false,
};

Map<String, Object?> _bookingRow({String status = 'completed', String? guideId = 'g-1'}) => {
      'id': 'b-1',
      'user_id': 'u-1',
      'model': 'private_guide',
      'source': 'server',
      'title_en': 'Petra with a guide',
      'title_ar': 'البتراء مع مرشد',
      'starts_at': '2026-12-10T06:00:00Z',
      'participants': 2,
      'status': status,
      'services': <Object?>[],
      'created_at': '2026-12-01T06:00:00Z',
      'guide_id': guideId,
    };

Future<void> _pump(WidgetTester tester, Widget child, {TextDirection dir = TextDirection.ltr}) async {
  tester.view.physicalSize = const Size(390, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(builder: (_, app) => Directionality(textDirection: dir, child: app!), home: child));
  await tester.pumpAndSettle();
}

void main() {
  group('guides', () {
    test('a profile without reviews has no rating', () {
      final g = GuideProfile.fromJson(_guideRow);
      expect(g.name, 'Test Guide');
      expect(g.hasRating, isFalse);
      expect(g.pricePerDayFils, isNull);
    });

    testWidgets('list shows real facts only', (tester) async {
      await _pump(tester, LiveGuidesView(source: _Guides([GuideProfile.fromJson(_guideRow)])));
      expect(find.text('No reviews yet'), findsOneWidget);
      expect(find.text('Licence not verified'), findsOneWidget);
      expect(find.textContaining('★'), findsNothing);
    });

    testWidgets('empty and failed loads say so, and retry works', (tester) async {
      final source = _Guides(const [], error: const BackendFailure(BackendIssue.offline));
      await _pump(tester, LiveGuidesView(source: source));
      expect(find.text('No guides yet'), findsNothing);
      source.error = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('No guides yet'), findsOneWidget);
    });
  });

  group('group trips', () {
    Map<String, Object?> row([Map<String, Object?> extra = const {}]) => {
          'id': 't-1',
          'title_en': 'Trip',
          'title_ar': 'رحلة',
          'starts_at': '2027-01-10T06:00:00Z',
          'ends_at': '2027-01-10T14:00:00Z',
          'capacity': 12,
          'price_per_seat_fils': 35000,
          ...extra,
        };

    test('seat count is unknown when the server did not send one', () {
      expect(GroupTrip.fromJson(row()).seatsKnown, isFalse);
      expect(GroupTrip.fromJson(row({'booked_seats': 0})).seatsKnown, isTrue);
    });

    testWidgets('a guest never sees a number of free seats', (tester) async {
      late BuildContext c;
      await tester.pumpWidget(MaterialApp(home: Builder(builder: (x) {
        c = x;
        return const SizedBox();
      })));
      expect(seatsShort(c, GroupTrip.fromJson(row())), 'Up to 12 people');
      expect(seatsShort(c, GroupTrip.fromJson(row({'booked_seats': 5}))), '7 seats left');
    });

    test('review status and note are read', () {
      final t = GroupTrip.fromJson(row({'review_status': 'rejected', 'review_note': 'Add a meeting point'}));
      expect(t.reviewStatus, TripReview.rejected);
      expect(t.reviewNote, 'Add a meeting point');
    });
  });

  group('passport', () {
    test('only the server answer "collected" gives a stamp', () {
      CheckInResult answer(Map<String, Object?> a) =>
          SupabasePassportRepository.resultFrom(a, 'treasury', CheckInMethod.staffCode);
      expect(answer({'status': 'collected', 'collected_at': '2026-12-10T06:00:00Z'}), isA<CheckInCollected>());
      expect(answer({'status': 'already_collected'}), isA<CheckInAlreadyCollected>());
      expect((answer({'status': 'rejected', 'reason': 'too_far'}) as CheckInRejected).reason, 'too_far');
      expect(answer({'status': 'something new'}), isA<CheckInUnavailable>());
    });

    test('stamps this version does not know are skipped', () {
      final list = SupabasePassportRepository.stampsFromRows([
        {'stamp_id': 'treasury', 'collected_at': '2026-12-10T06:00:00Z', 'memory': null, 'passport_check_ins': {'method': 'location'}},
        {'stamp_id': 'not-in-app', 'collected_at': '2026-12-10T06:00:00Z', 'memory': null, 'passport_check_ins': null},
      ]);
      expect(list.single.stampId, 'treasury');
      expect(list.single.method, CheckInMethod.location);
    });
  });

  testWidgets('opening a notification marks it read on the server', (tester) async {
    final inbox = _Inbox([
      AppNotification(id: 'n-1', type: 'admin_message', title: 'A message from the team', body: '', createdAt: DateTime(2026, 12, 10)),
    ]);
    await _pump(tester, Scaffold(body: NotificationList(source: inbox)));
    expect(find.text('New'), findsOneWidget);
    await tester.tap(find.textContaining('A message from the team'));
    await tester.pumpAndSettle();
    expect(inbox.read, ['n-1']);
    expect(find.text('New'), findsNothing);
  });

  group('after a trip', () {
    test('a private request without a guide account is recognised', () {
      expect(Booking.fromJson(_bookingRow(guideId: null)).guideNotLinked, isTrue);
      expect(Booking.fromJson(_bookingRow()).guideNotLinked, isFalse);
    });

    testWidgets('review sends only the parts that were rated', (tester) async {
      final support = _Support();
      await _pump(tester, ReviewTripScreen(booking: Booking.fromJson(_bookingRow()), support: support));
      // Transport and food were not booked, so they can't be rated.
      expect(find.text('Transport'), findsNothing);
      await tester.tap(find.byTooltip('4 of 5 stars').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send review'));
      await tester.pumpAndSettle();
      expect(support.sent, {TripPart.guide: (stars: 4, comment: null)});
    });

    testWidgets('a refused review keeps the form open', (tester) async {
      final support = _Support(error: const BackendFailure(BackendIssue.offline));
      await _pump(tester, ReviewTripScreen(booking: Booking.fromJson(_bookingRow()), support: support));
      await tester.tap(find.byTooltip('5 of 5 stars').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send review'));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('Send review'), findsOneWidget);
    });

    testWidgets('no actions before the trip starts', (tester) async {
      final b = Booking.fromJson(_bookingRow(status: 'confirmed'));
      await _pump(tester, Scaffold(body: BookingAftercare(booking: b, support: _Support(), now: DateTime(2026, 12, 1))));
      expect(find.text('Report a problem'), findsNothing);
    });

    testWidgets('complaint needs 10 characters', (tester) async {
      final support = _Support();
      await _pump(tester, ComplaintScreen(booking: Booking.fromJson(_bookingRow()), support: support));
      await tester.enterText(find.byType(TextField), 'late');
      await tester.pump();
      await tester.tap(find.text('Send complaint'));
      expect(support.calls, isEmpty);
      await tester.enterText(find.byType(TextField), 'Two hours late');
      await tester.pump();
      await tester.tap(find.text('Send complaint'));
      await tester.pumpAndSettle();
      expect(support.calls, ['complaint guide Two hours late']);
    });
  });

  testWidgets('guide accepts, and declines only with a reason (Arabic)', (tester) async {
    final support = _Support(requests: [GuideRequest.fromJson(_bookingRow(status: 'awaiting_guide'))]);
    await _pump(tester, Scaffold(body: GuideRequestList(support: support)), dir: TextDirection.rtl);
    await tester.tap(find.text('قبول'));
    await tester.pumpAndSettle();
    expect(support.calls, ['b-1 true null']);

    await tester.tap(find.text('رفض'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'مشغول');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'رفض'));
    await tester.pumpAndSettle();
    expect(support.calls.last, 'b-1 false مشغول');
  });
}
