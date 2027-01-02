import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jordan_side/core/data/backend.dart';
import 'package:jordan_side/core/demo/demo_mode.dart';
import 'package:jordan_side/core/theme/app_theme.dart';
import 'package:jordan_side/core/widgets/server_messages.dart';
import 'package:jordan_side/core/widgets/js_components.dart';
import 'package:jordan_side/core/widgets/v5_kit.dart';
import 'package:jordan_side/features/authentication/code_boxes.dart';
import 'package:jordan_side/features/bookings/booking_config.dart';
import 'package:jordan_side/features/bookings/data/booking_remote.dart';
import 'package:jordan_side/features/bookings/data/booking_store.dart';
import 'package:jordan_side/features/bookings/models/booking.dart';
import 'package:jordan_side/features/bookings/models/group_trip.dart';
import 'package:jordan_side/features/bookings/models/money.dart';
import 'package:jordan_side/features/bookings/models/price_quote.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Regression tests for the problems of the QA round of 2 Jan 2027
// (qa/BUG_REPORT.md). The first group uses the real Supabase client against a
// fake server in memory.

const _me = '11111111-1111-4111-8111-111111111111';

Map<String, Object?> _tripRow(String id, DateTime start) => {
      'id': id, 'guide_id': _me, 'guide_name': 'Guide', 'title_en': id, 'title_ar': id,
      'starts_at': start.toUtc().toIso8601String(), 'ends_at': start.add(const Duration(hours: 5)).toUtc().toIso8601String(),
      'capacity': 3, 'booked_seats': 0, 'price_per_seat_fils': 20000, 'published': true, 'review_status': 'approved',
    };

Map<String, Object?> _session() {
  String part(Object o) => base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  final expires = DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch ~/ 1000;
  return {
    'access_token': '${part({'alg': 'HS256', 'typ': 'JWT'})}.${part({'sub': _me, 'exp': expires})}.c2ln',
    'token_type': 'bearer', 'expires_in': 3600, 'expires_at': expires, 'refresh_token': 'refresh',
    'user': {
      'id': _me, 'aud': 'authenticated', 'role': 'authenticated', 'email': 'traveller@example.com',
      'app_metadata': <String, Object?>{}, 'user_metadata': <String, Object?>{}, 'created_at': '2026-12-01T00:00:00Z',
    },
  };
}

class _SlowRemote implements BookingRemote {
  List<Booking> saved = [];
  String? down;

  /// What the writes answer with.
  String write = 'timeout';
  @override
  Future<BookingConfig> loadConfig() async => const BookingConfig();
  @override
  Future<List<Booking>> myBookings() async => down == null ? [...saved] : throw BookingBackendUnavailable(down!);
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<Never>.error(BookingBackendUnavailable(write));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final tomorrow = DateTime.now().add(const Duration(days: 5));

  group('requests to the server', () {
    final asked = <Uri>[];
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      asked.clear();
      await Supabase.initialize(
        url: 'https://placeholder-test-project.supabase.co',
        publishableKey: 'test-only-placeholder-key',
        httpClient: MockClient((r) async {
          http.Response json(Object body) => http.Response(jsonEncode(body), 200, request: r, headers: {'content-type': 'application/json; charset=utf-8'});
          final table = r.url.path.split('/').last;
          if (r.url.path.startsWith('/auth/')) return json(table == 'token' ? _session() : <String, Object?>{});
          asked.add(r.url);
          final past = DateTime.now().subtract(const Duration(days: 3));
          return json(switch (table) {
            'group_trips_public' || 'group_trips' => [_tripRow('old', past), _tripRow('next', tomorrow)],
            'my_bookings' => [
                {'id': 'b1', 'model': 'private_guide', 'status': 'declined', 'starts_at': tomorrow.toUtc().toIso8601String()},
              ],
            'app_bookings' => r.url.queryParameters.containsKey('trip_id')
                ? [{'trip_id': 'old', 'participants': 2}]
                : [{'id': 'b1', 'decline_reason': 'I am away that week'}],
            _ => <Object>[],
          });
        }),
        authOptions: const FlutterAuthClientOptions(localStorage: EmptyLocalStorage(), detectSessionInUri: false, autoRefreshToken: false),
      );
      await Supabase.instance.client.auth.signInWithPassword(email: 'traveller@example.com', password: 'test-only');
    });
    tearDown(() => Supabase.instance.dispose());

    test('bookings come nearest first, with the reason of a declined request', () async {
      final list = await const SupabaseBookingRemote().myBookings();
      expect(list.single.declineReason, 'I am away that week');
      expect(asked.firstWhere((u) => u.path.endsWith('my_bookings')).queryParameters['order'], startsWith('starts_at.asc'));
    });

    test('a guide still sees who came on a finished trip', () async {
      final list = await const SupabaseBookingRemote().myTrips();
      expect({for (final t in list) t.id: t.bookedSeats}, {'old': 2, 'next': 0});
      expect(asked.first.queryParameters['order'], startsWith('starts_at.asc'));
    });

    test('no list of the app is asked for backwards by accident', () async {
      await const SupabaseBookingRemote().publishedTrips();
      for (final u in asked.where((u) => u.queryParameters.containsKey('order'))) {
        expect(u.queryParameters['order'], isNot(startsWith('starts_at.desc')), reason: '$u');
      }
    });
  });

  group('the server does not answer', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));
    final trip = GroupTrip.fromJson(_tripRow('t', tomorrow));
    Booking mine() => Booking.fromJson({
          'id': 'b9', 'model': 'group_trip', 'status': 'confirmed', 'trip_id': 't', 'participants': 2,
          'starts_at': tomorrow.toUtc().toIso8601String(), 'created_at': DateTime.now().toUtc().toIso8601String(),
        });

    test('a booking that did arrive is found and shown', () async {
      final store = BookingStore(remote: _SlowRemote()..saved = [mine()]);
      expect((await store.bookGroupTrip(trip: trip, seats: 2, services: const [])).id, 'b9');
    });

    test('a booking nobody can confirm says so', () async {
      final store = BookingStore(remote: _SlowRemote());
      await expectLater(store.bookGroupTrip(trip: trip, seats: 2, services: const []),
          throwsA(isA<BookingRejected>().having((e) => e.code, 'code', 'no_answer')));
    });

    test('a request to a guide is not kept as "not sent"', () async {
      final store = BookingStore(remote: _SlowRemote());
      await expectLater(
          store.requestPrivateGuide(
            guideKey: 'g', guideName: 'Guide', destinationEn: 'Petra', destinationAr: 'البتراء', start: tomorrow,
            participants: 2, services: const [], quote: PriceQuote(lines: const [], total: Jod.fils(0), isComplete: true),
          ),
          throwsA(isA<BackendFailure>().having((e) => e.message, 'message', noAnswerText)));
      expect(store.bookings, isEmpty);
      expect(serverMessageAr(noAnswerText), isNotNull);
    });
  });

  group('opened again without internet', () {
    String? user;
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      user = 'nora';
      DemoMode.realUserId = () => user;
    });
    final real = DemoMode.realUserId;
    tearDown(() => DemoMode.realUserId = real);
    Booking mine() => Booking.fromJson({
          'id': 'b9', 'model': 'group_trip', 'status': 'confirmed', 'trip_id': 't', 'participants': 2, 'title_en': 'Wadi Rum',
          'amount_fils': 55000, 'starts_at': tomorrow.toUtc().toIso8601String(), 'created_at': DateTime.now().toUtc().toIso8601String(),
        });

    for (final reason in ['offline', 'timeout']) {
      test('the bookings of the last time show, and the list says it can be old ($reason)', () async {
        await BookingStore(remote: _SlowRemote()..saved = [mine()]).ensureLoaded();
        await pumpEventQueue();
        final again = BookingStore(remote: _SlowRemote()..down = reason);
        await again.ensureLoaded();
        expect(again.bookings.single.titleEn, 'Wadi Rum');
        expect(again.bookings.single.source, BookingSource.server);
        expect(again.bookings.single.amount.fils, 55000);
        expect(again.loadFailed, isTrue);
      });
    }

    test('another account on the same phone never sees them, and nothing stays after it or after Log out', () async {
      final remote = _SlowRemote()..saved = [mine()];
      final store = BookingStore(remote: remote);
      await store.ensureLoaded();
      await pumpEventQueue();
      remote.down = 'offline';
      user = 'salma';
      await store.reload();
      expect(store.bookings, isEmpty);
      user = 'nora';
      await store.reload();
      expect(store.bookings, isEmpty, reason: 'the copy left the phone when another person signed in');
      remote.down = null;
      await store.reload();
      await pumpEventQueue();
      final prefs = await SharedPreferences.getInstance();
      bool kept() => prefs.getKeys().any((k) => k.startsWith('bookings_server_copy_'));
      expect(kept(), isTrue);
      await BookingStore.forgetCopies();
      expect(kept(), isFalse);
    });
  });

  group('the connection breaks after the request was sent', () {
    final trip = GroupTrip.fromJson(_tripRow('t', tomorrow));
    Map<String, Object?> row(String model, {String status = 'confirmed'}) => {
          'id': 'b9', 'model': model, 'status': status, 'trip_id': model == 'group_trip' ? 't' : null, 'guide_key': 'g', 'participants': 2,
          'starts_at': tomorrow.toUtc().toIso8601String(), 'created_at': DateTime.now().toUtc().toIso8601String(),
        };
    Future<Object?> refusal(Future<Object?> f) => f.then<Object?>((_) => null, onError: (Object e) => e);
    Future<Booking> ask(BookingStore s) => s.requestPrivateGuide(
          guideKey: 'g', guideName: 'G', destinationEn: 'Petra', destinationAr: 'البتراء', start: tomorrow, participants: 2, services: const [],
          quote: PriceQuote.groupTrip(pricePerSeat: const Jod.fils(1), seats: 1, selected: const []),
        );
    late _SlowRemote remote;
    late BookingStore store;
    final real = DemoMode.realUserId;
    tearDown(() => DemoMode.realUserId = real);
    setUp(() async {
      DemoMode.realUserId = () => 'nora';
      SharedPreferences.setMockInitialValues({});
      remote = _SlowRemote()..write = 'offline';
      store = BookingStore(remote: remote);
      await store.ensureLoaded();
    });

    test('a booking that was saved is shown, never called "nothing was booked"', () async {
      remote.saved = [Booking.fromJson(row('group_trip'))];
      expect((await store.bookGroupTrip(trip: trip, seats: 2, services: const [])).id, 'b9');
    });

    test('not saved and the list can be read: nothing was booked', () async {
      final e = await refusal(store.bookGroupTrip(trip: trip, seats: 2, services: const []));
      expect((e! as BookingRejected).code, 'server_unavailable');
    });

    test('nobody can know: it says so', () async {
      remote.down = 'offline';
      final e = await refusal(store.bookGroupTrip(trip: trip, seats: 2, services: const []));
      expect((e! as BookingRejected).code, 'no_answer');
      expect(await refusal(ask(store)), isA<BackendFailure>());
      expect(store.bookings, isEmpty, reason: 'no copy that says "not sent"');
    });

    test('a request the guide has is not called "not sent"', () async {
      remote.saved = [Booking.fromJson(row('private_guide', status: 'awaiting_guide'))];
      expect((await ask(store)).source, BookingSource.server);
    });

    test('a cancellation that was saved counts', () async {
      final b = Booking.fromJson(row('group_trip'));
      remote.saved = [b];
      await store.refreshFromServer();
      final mine = store.bookings.single;
      expect(await refusal(store.requestCancellation(mine)), isA<BookingBackendUnavailable>());
      remote.saved = [Booking.fromJson(row('group_trip', status: 'cancelled'))];
      expect((await store.requestCancellation(mine)).status, BookingStatus.cancelled);
    });
  });

  test('a code from the email: another number before it, and a paste over typed digits', () {
    expect(CodeBoxes.digitsOf('Valid for 10 minutes: 271 828'), '271828');
    expect(CodeBoxes.digitsOf('27'), '27');
    expect(CodeBoxes.next('27', '27314159'), '314159');
    expect(CodeBoxes.next('2718', '27182'), '27182');
  });

  testWidgets('a message knows how high the fixed bar of its page is', (tester) async {
    late BuildContext page;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: Builder(builder: (context) {
        page = context;
        return const Scaffold(bottomNavigationBar: JsCtaBar(children: [SizedBox(height: 120)]));
      }),
    ));
    expect((jsMessage(page, 'x').margin! as EdgeInsets).bottom, greaterThan(tester.getSize(find.byType(JsCtaBar)).height));
  });

  test('sentences of the server are in Arabic, with the name as it was written', () {
    for (final s in const [
      'Petra by night was accepted by the guide.', 'Petra by night was not accepted. ', 'Petra by night was cancelled.',
      'Petra by night was cancelled by the traveller (2 seat(s)).', 'Petra by night needs your answer.', '2 seat(s) booked on Petra by night.',
      'About Petra by night.', 'Your complaint about Petra by night was upheld. You get a 50 percent refund.',
    ]) {
      final ar = notificationBodyAr(s);
      expect(ar, contains('Petra by night'));
      expect(RegExp('[A-Za-z]{3,}').allMatches(ar.replaceAll('Petra by night', '')), isEmpty, reason: ar);
    }
  });

  test('the review reminder is in Arabic too', () {
    expect(notificationBodyAr('Rate your guide, destination, transport and food for Petra by night.'), contains('Petra by night'));
    expect(notificationBodyAr('Rate your guide, destination, transport and food for Petra by night.'), isNot(contains('Rate')));
    expect(notificationBodyAr('something a person wrote'), 'something a person wrote');
  });

  testWidgets('the code is one field: paste, Arabic digits, typing again over a full code', (tester) async {
    final code = TextEditingController(), focus = FocusNode();
    await tester.pumpWidget(MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: CodeBoxes(
            controller: code, focusNode: focus, label: 'Code', height: 56, gap: 8, style: const TextStyle(fontSize: 19),
            fill: Colors.white, line: Colors.grey, activeLine: Colors.black,
          ),
        ),
      ),
    ));
    await tester.enterText(find.byType(TextField), 'Your code is 271 828.');
    await tester.pump();
    expect(code.text, '271828');
    final x = [for (final e in find.byType(Text).evaluate()) tester.getCenter(find.byWidget(e.widget)).dx];
    expect(x, [...x]..sort(), reason: 'left to right, also in Arabic');
    expect(tester.getSize(find.byType(TextField)).height, 56, reason: 'the whole box can be pressed');
    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(code.selection, const TextSelection(baseOffset: 0, extentOffset: 6));
    await tester.enterText(find.byType(TextField), '٤٢١');
    expect(code.text, '421');
  });

  testWidgets('a message does not lie on the main button', (tester) async {
    var presses = 0;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: Builder(
        builder: (context) => Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              height: 72,
              child: Center(
                child: FilledButton(
                  onPressed: () {
                    if (presses++ == 0) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(margin: jsAboveButton, content: Text('Code sent')));
                  },
                  child: const Text('Verify'),
                ),
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Verify'));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(FilledButton)).overlaps(tester.getRect(find.text('Code sent')).inflate(12)), isFalse);
    await tester.tap(find.text('Verify'));
    expect(find.text('Code sent'), findsOneWidget);
    expect(presses, 2, reason: 'the button works while the message shows');
  });
}
