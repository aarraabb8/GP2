import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/core/data/backend.dart';
import 'package:jordan_side/core/data/live_service.dart';
import 'package:jordan_side/core/theme/app_theme.dart';
import 'package:jordan_side/features/bookings/data/attendance_store.dart';
import 'package:jordan_side/features/bookings/models/booking.dart';
import 'package:jordan_side/features/bookings/models/money.dart';
import 'package:jordan_side/features/bookings/screens/check_in_screen.dart';
import 'package:jordan_side/features/bookings/widgets/check_in_code_card.dart';
import 'package:jordan_side/features/emergency/trip_safety.dart';
import 'package:jordan_side/features/impact/data/impact_store.dart';
import 'package:jordan_side/features/impact/screens/impact_screen.dart';
import 'package:jordan_side/features/missions/services/geo.dart';
import 'package:jordan_side/features/missions/services/location_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Answers like the server functions of 28 Dec 2026.
class _Server implements ServerCalls {
  @override
  String? userId = 'me';
  @override
  bool get signedIn => userId != null;
  final calls = <(String, Map<String, Object?>)>[];
  final answers = <String, Object?>{};
  BackendFailure? down;

  @override
  Future<Object?> call(String function, [Map<String, Object?> params = const {}]) async {
    calls.add((function, params));
    if (down != null) throw down!;
    return answers[function];
  }
}

class _Location implements LocationService {
  _Location(this.state);
  LocationAvailability state;
  int reads = 0;
  @override
  Future<LocationAvailability> availability() async => state;
  @override
  Future<LocationAvailability> requestPermission() async => state;
  @override
  Future<LocationFix> currentFix() async {
    reads++;
    return LocationFix(latitude: 30.3285, longitude: 35.4444, accuracyMeters: 10, timestamp: DateTime(2027));
  }

  @override
  Future<void> openAppSettings() async {}
  @override
  Future<void> openLocationSettings() async {}
}

void main() {
  late _Server server;
  final now = DateTime.now();
  String at(Duration d) => now.add(d).toUtc().toIso8601String();

  Map<String, Object?> code({Duration opens = const Duration(hours: -1), Duration closes = const Duration(hours: 20), String? status}) => {
        'code': 'ABC234',
        'opens_at': at(opens),
        'closes_at': at(closes),
        'status': status,
        'marked_at': status == null ? null : at(Duration.zero),
      };
  Map<String, Object?> guest(String id, {String? status, Duration start = const Duration(hours: -1), String trip = 't1'}) => {
        'booking': id, 'trip': trip, 'title_en': 'Dana walk', 'title_ar': 'مشي ضانا', 'start': at(start), 'opens_at': at(start), //
        'closes_at': at(const Duration(hours: 20)), 'name': 'Guest $id', 'people': 2, 'status': status, 'marked_at': null,
      };
  final booking = Booking(
    id: 'b1',
    model: BookingModel.groupTrip,
    source: BookingSource.server,
    status: BookingStatus.confirmed,
    titleEn: 'Dana walk',
    titleAr: 'مشي ضانا',
    guideName: 'Guide',
    start: now,
    participants: 2,
    amount: const Jod.dinars(20),
    amountComplete: true,
    createdAt: now,
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ServerCalls.debugSource = server = _Server();
    AttendanceStore.instance.clear();
    ImpactStore.instance.clear();
  });
  tearDown(() => ServerCalls.debugSource = null);

  Future<void> show(WidgetTester tester, Widget page, {bool arabic = false, bool dark = false, bool bare = false, double text = 1, Size size = const Size(390, 844)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      key: UniqueKey(),
      theme: dark ? AppTheme.dark : AppTheme.light,
      locale: Locale(arabic ? 'ar' : 'en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(text)), child: child!),
      home: bare ? page : Scaffold(body: ListView(children: [page])),
    ));
    await tester.pumpAndSettle();
  }

  test('a code is read from a QR text and from typing', () {
    expect(codeOf('jordanside:trip:ABC234'), 'ABC234');
    expect(codeOf(' abc 234 '), 'ABC234');
    expect(codeOf('AB12'), isNull);
  });

  group('the traveller', () {
    testWidgets('sees the code around the trip', (tester) async {
      server.answers['my_booking_code'] = code();
      await show(tester, CheckInCodeCard(booking: booking));
      expect(find.text('ABC 234'), findsOneWidget);
      expect(find.byType(JsQr), findsOneWidget);
      expect(server.calls.single.$2, {'p_booking': 'b1'});
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('sees by itself that the guide took it', (tester) async {
      server.answers['my_booking_code'] = code();
      await show(tester, CheckInCodeCard(booking: booking));
      server.answers['my_booking_code'] = code(status: 'present');
      await tester.pump(const Duration(seconds: 9));
      await tester.pumpAndSettle();
      expect(find.text('You are checked in'), findsOneWidget);
      expect(find.text('ABC 234'), findsNothing);
    });

    testWidgets('does not see the code days before', (tester) async {
      server.answers['my_booking_code'] = code(opens: const Duration(days: 3), closes: const Duration(days: 4));
      await show(tester, CheckInCodeCard(booking: booking));
      expect(find.text('ABC 234'), findsNothing);
      expect(find.textContaining('opens here one day before'), findsOneWidget);
    });

    testWidgets('can answer a wrong "did not come" with the code', (tester) async {
      server.answers['my_booking_code'] = code(status: 'absent');
      await show(tester, CheckInCodeCard(booking: booking));
      expect(find.text('Your guide marked that you did not come'), findsOneWidget);
      expect(find.text('ABC 234'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('has the code without internet, but only their own', (tester) async {
      server.answers['my_booking_code'] = code();
      await show(tester, CheckInCodeCard(booking: booking));
      server.down = const BackendFailure(BackendIssue.offline);
      await show(tester, CheckInCodeCard(booking: booking));
      expect(find.text('ABC 234'), findsOneWidget);
      server.userId = 'someone-else';
      await show(tester, CheckInCodeCard(booking: booking));
      expect(find.text('ABC 234'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('sees nothing while the server does not have it', (tester) async {
      server.down = const BackendFailure(BackendIssue.missing);
      await show(tester, const Column(children: [CheckInEntry()]));
      expect(find.text('Check in your guests'), findsNothing);
      await show(tester, CheckInCodeCard(booking: booking));
      expect(find.byType(JsQr), findsNothing);
    });
  });

  group('the guide', () {
    testWidgets('types a code and sees who it is', (tester) async {
      server.answers['guide_attendance'] = [guest('1'), guest('2', status: 'present')];
      server.answers['check_in_booking'] = {'result': 'ok', 'name': 'Guest 1', 'people': 2};
      await show(tester, const CheckInScreen(), bare: true);
      final button = find.widgetWithText(FilledButton, 'Check in');
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      await tester.enterText(find.byType(TextField), 'abc 234');
      await tester.pump();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(server.calls.firstWhere((c) => c.$1 == 'check_in_booking').$2, {'p_code': 'ABC234'});
      expect(find.text('Checked in'), findsOneWidget);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
    });

    for (final (result, title) in [('unknown', 'This code is not for one of your trips'), ('early', 'Too early'), ('late', 'Check-in for this trip is closed'), ('wait', 'Too many wrong codes'), ('already', 'Already checked in')]) {
      testWidgets('reads the answer "$result"', (tester) async {
        server.answers['guide_attendance'] = [guest('1')];
        server.answers['check_in_booking'] = {'result': result, 'name': 'G', 'people': 1, 'opens_at': at(const Duration(hours: 3))};
        await show(tester, const CheckInScreen(), bare: true);
        await tester.enterText(find.byType(TextField), 'ABC234');
        await tester.pump();
        await tester.tap(find.widgetWithText(FilledButton, 'Check in'));
        await tester.pumpAndSettle();
        expect(find.text(title), findsOneWidget);
      });
    }

    testWidgets('can mark "did not come" only after the start, and take it back', (tester) async {
      server.answers['guide_attendance'] = [guest('1'), guest('2', status: 'absent'), guest('3', start: const Duration(hours: 3), trip: 't2')];
      await show(tester, const CheckInScreen(), bare: true);
      expect(find.widgetWithText(TextButton, 'Did not come'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Did not come'));
      await tester.pumpAndSettle();
      expect(server.calls.lastWhere((c) => c.$1 == 'mark_booking_absent').$2, {'p_booking': '1', 'p_absent': true});
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(server.calls.lastWhere((c) => c.$1 == 'mark_booking_absent').$2, {'p_booking': '2', 'p_absent': false});
    });

    testWidgets('finds the check-in of one trip', (tester) async {
      server.answers['guide_attendance'] = [guest('1', status: 'present'), guest('2'), guest('3', trip: 't2')];
      await show(tester, const CheckInEntry(tripId: 't1'));
      expect(find.text('1 of 2 bookings checked in'), findsOneWidget);
      await show(tester, const CheckInEntry(tripId: 'other'));
      expect(find.text('Check in your guests'), findsNothing);
    });
  });

  group('local impact', () {
    Map<String, Object?> item(String kind, String local, int fils, {bool exact = true}) =>
        {'kind': kind, 'ref': '$kind$local$fils', 'local': local, 'who': 'Local $local', 'title_en': 'Thing', 'title_ar': 'إشي', 'at': at(const Duration(days: -2)), 'amount_fils': fils, 'exact': exact};

    testWidgets('adds up per person and says what the numbers are', (tester) async {
      server.answers['my_impact'] = [item('trip', 'a', 30000), item('food', 'b', 8500), item('trip', 'a', 10000)];
      await show(tester, const ImpactScreen(), bare: true);
      expect(find.text('JOD 48.50'), findsOneWidget);
      expect(find.text('2 local people and groups'), findsOneWidget);
      expect(find.text('JOD 40'), findsOneWidget);
      expect(find.textContaining('does not know what was really paid'), findsOneWidget);
    });

    testWidgets('says "from" when a price was open', (tester) async {
      server.answers['my_impact'] = [item('trip', 'a', 30000, exact: false), item('activity', 'c', 0)];
      await show(tester, const ImpactScreen(), bare: true);
      expect(find.text('from JOD 30'), findsNWidgets(2));
      expect(find.text('Free'), findsOneWidget);
    });

    testWidgets('is empty before the first finished trip', (tester) async {
      server.answers['my_impact'] = <Object?>[];
      await show(tester, const ImpactScreen(), bare: true);
      expect(find.text('Nothing here yet'), findsOneWidget);
    });
  });

  group('safety', () {
    const trip = TripToShare(title: 'Dana walk', when: '3 Jan', withWhom: 'Guide', place: 'Visitor centre');

    testWidgets('writes the message and adds the location only when asked', (tester) async {
      final loc = _Location(LocationAvailability.ready);
      await show(tester, TripSafetyButton(trip: trip, location: loc));
      await tester.tap(find.byType(TripSafetyButton));
      await tester.pumpAndSettle();
      expect(find.textContaining('Call 911'), findsOneWidget);
      expect(find.textContaining('117777'), findsOneWidget);
      expect(find.textContaining('Meeting point: Visitor centre'), findsOneWidget);
      expect(loc.reads, 0);
      expect(find.textContaining('30.3285'), findsNothing);
      await tester.ensureVisible(find.byType(Switch));
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(find.textContaining('30.3285'), findsOneWidget);
    });

    testWidgets('still works when the location is refused', (tester) async {
      await show(tester, TripSafetyButton(trip: trip, location: _Location(LocationAvailability.deniedForever)));
      await tester.tap(find.byType(TripSafetyButton));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(Switch));
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(find.textContaining('without it'), findsOneWidget);
    });

    test('links carry the message', () {
      expect(ShareLinks.whatsapp('a b&c\nد').queryParameters['text'], 'a b&c\nد');
      expect(ShareLinks.sms('a b&c').toString(), 'sms:?body=a%20b%26c');
    });
  });

  // Small phone, large text, both languages, both themes.
  for (final arabic in [false, true]) {
    testWidgets('fits a small phone, ${arabic ? 'Arabic dark' : 'English light'}', (tester) async {
      server.answers['my_booking_code'] = code(status: 'absent');
      server.answers['guide_attendance'] = [guest('1'), guest('2', status: 'absent'), guest('3', status: 'present'), guest('4', start: const Duration(hours: 3), trip: 't2')];
      server.answers['my_impact'] = [
        {'kind': 'trip', 'ref': 'r', 'local': 'l', 'who': 'A long name of a local guide in Jordan', 'title_en': 'A long title', 'title_ar': 'عنوان طويل', 'at': at(Duration.zero), 'amount_fils': 123450, 'exact': false},
      ];
      for (final page in <Widget>[
        Scaffold(body: ListView(children: [CheckInCodeCard(booking: booking)])),
        const CheckInScreen(),
        const ImpactScreen(),
      ]) {
        await show(tester, page, bare: true, arabic: arabic, dark: arabic, text: 1.5, size: const Size(320, 568));
        expect(tester.takeException(), isNull, reason: '$page');
      }
      await show(tester, TripSafetyButton(trip: const TripToShare(title: 't', when: 'w', withWhom: 'g'), location: _Location(LocationAvailability.ready)), arabic: arabic, dark: arabic, text: 1.5, size: const Size(320, 568));
      await tester.tap(find.byType(TripSafetyButton));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
